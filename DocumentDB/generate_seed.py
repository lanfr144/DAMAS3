#!/usr/bin/env python3
"""Genere le jeu de donnees MongoDB a partir de sources/poids_age.csv, vaccins.csv, nourriture.csv.
(Python 3.9+, bibliotheque standard seulement. Les CSV viennent des xlsx : python tools/xlsx_to_csv.py)

Sorties (a cote de ce script) :
  data/farms.json, data/weight_curves.json, data/health_catalog.json, data/feed_catalog.json
      (JSON etendu : les dates sont {"$date": "..."}, importables avec mongoimport)
  init/02-seed.js   script d'insertion execute au 1er demarrage du conteneur

Regles (voir README.md) :
  * 10 fermes, 3 a 7 varietes par ferme (moyenne 5), 5 a 25 animaux par variete,
    950 animaux au total (tagId AN-001 .. AN-950, uniques sur toute la base).
  * Poids = interpolation lineaire (regle de trois) entre les deux valeurs non vides de la feuille.
  * Par ferme et par variete : exactement 1 animal (le male reproducteur) dans le dernier
    intervalle d'age ; tous les autres sont plus jeunes que l'avant-derniere valeur.
  * diet = tous les aliments que l'animal a deja manges (age de debut <= age actuel), lait maternel inclus
    (sauf autruche). ~30 % des cheptels (ferme, variete) sont nourris au foin seulement : lait maternel + foin.
  * vaccinations = vaccins du catalogue dont l'echeance (naissance + age) est passee, a ~92 %.
  * medical_events = traitements '*' du catalogue, appliques a ~30 % des animaux ayant atteint l'age
    (+ minimums garantis d'animaux actuellement inaptes a l'abattage).
  * Oeuf (age < 0, autruche) : poids constant ; birthDate = date d'eclosion prevue (future).

Usage : python generate_seed.py [--seed 2026]
"""
import argparse
import csv
import json
import math
import random
import re
import sys
from datetime import date, datetime, timedelta, timezone
from pathlib import Path


REF_DATE = date(2026, 12, 18)                       # "date du jour" imposee
NOW = datetime(2026, 12, 18, 12, 0, tzinfo=timezone.utc)
DAYS_PER_YEAR = 365.25
N_FARMS = 10
TOTAL_ANIMALS = 950                                 # tagId sur 3 chiffres -> 1000 max
VARIETIES_PER_FARM = (3, 7)                         # moyenne imposee : 5
MEAN_VARIETIES = 5
ANIMALS_PER_VARIETY = (5, 25)

P_VACCINE_DONE = 0.92        # les ~8 % restants sont "en retard"
P_TREATMENT = 0.30           # part des animaux ayant atteint l'age qui ont recu le traitement '*'
MIN_TEMP_UNFIT = 8           # animaux actuellement inaptes a l'abattage jusqu'a une date
MIN_LIFE_UNFIT = 8           # animaux inaptes a l'abattage a vie
P_HAY_HERD = 0.30            # part des cheptels (ferme, variete) nourris au foin seulement (+ lait maternel)
MIN_HAY_HERDS = 6            # minimum de cheptels au foin, dont au moins MIN_HAY_HERDS_BOVINS de bovins
MIN_HAY_HERDS_BOVINS = 2

VARIETY_WEIGHT = {"bovins": 1.0, "ovins": 1.0, "caprins": 0.9, "porcins": 0.9,
                  "cervidés": 0.5, "bisons": 0.4, "autruche": 0.4, "chevaline": 0.5}
# Debut du dernier intervalle quand il ne correspond pas a l'avant-derniere colonne.
# Bovins : la colonne 6 ans (1331,25) est le resultat de l'exemple (3/4 entre 3 et 7),
# donc l'intervalle du taureau est 3 -> 7 ans.
LAST_INTERVAL_START_OVERRIDE = {"bovins": 3.0}

FARMS = [
    ("Prairie Home", "FR", "Alpes"),
    ("Ferme du Moulin", "LU", "Gutland"),
    ("Domaine des Ardennes", "BE", "Ardennes"),
    ("Hof Eifelblick", "DE", "Eifel"),
    ("La Ferme des Collines", "FR", "Auvergne"),
    ("Clos Saint-Martin", "FR", "Bourgogne"),
    ("Ferme de la Moselle", "LU", "Moselle"),
    ("Les Prés Verts", "FR", "Normandie"),
    ("Ferme du Haut Pays", "FR", "Alsace"),
    ("Mas des Garrigues", "FR", "Occitanie"),
]
VET_SURNAMES = ["lambert", "weber", "schmit", "dupont", "muller", "laurent", "becker", "petit",
                "thill", "moreau", "klein", "leroy", "hansen", "faber", "roche", "simon",
                "marx", "bernard", "fischer", "girard"]


# --------------------------------------------------------------------------- lecture des CSV
def _cell(c, decimal_comma):
    c = c.strip()
    if c == "":
        return None
    try:
        return float(c.replace(",", ".") if decimal_comma else c)
    except ValueError:
        return c


def read_table(path):
    """CSV UTF-8 -> lignes ; cellule vide -> None, nombre -> float, sinon texte.
    Tolere aussi un export francais d'Excel (separateur ';' et virgule decimale)."""
    if not Path(path).exists():
        sys.exit(f"Fichier introuvable : {path}\n(les CSV sont produits par : python tools/xlsx_to_csv.py)")
    with open(path, newline="", encoding="utf-8-sig") as f:
        head = f.readline(); f.seek(0)
        semi = head.count(";") > head.count(",")
        return [[_cell(c, semi) for c in r] for r in csv.reader(f, delimiter=";" if semi else ",")
                if any(c.strip() for c in r)]


def canon(name):
    return str(name).strip()


def read_curves(path):
    rows = read_table(path)
    hi = next(i for i, r in enumerate(rows) if r[0] and str(r[0]).lower().startswith("vari"))
    header = list(rows[hi][2:])
    curves, names = {}, {}
    for r in rows[hi + 1:]:
        sp = canon(r[0])
        curves[sp] = sorted((float(a), float(w)) for a, w in zip(header, r[2:]) if w is not None)
        names[sp] = [n.strip() for n in str(r[1]).split(",")]
    return curves, names


def parse_unfit(v):
    """-> (annees d'interdiction ou None, a_vie)"""
    if isinstance(v, str):
        if v.strip().lower() == "à vie":
            return None, True
        v = float(v.replace(",", "."))
    return float(v), False


def parse_products(label):
    """Elements (antigenes / valences) d'un vaccin, deduits de son libelle."""
    name = re.sub(r"^\s*Vaccin\s+", "", label)
    name = re.sub(r"\s+-\s+(Primo|Rappel.*)$", "", name)
    m = re.search(r"\(([^)]*/[^)]*)\)", name)          # valences listees entre parentheses
    text = m.group(1) if m else re.sub(r"\s*\([^)]*\)", "", name)
    parts = [p.strip() for p in text.split("/") if p.strip()]
    return parts or [name.strip()]


def read_health(path):
    rows = read_table(path)[1:]
    cat, nv, nt = [], 0, 0
    for sp, age, label, unfit in rows:
        years, life = parse_unfit(unfit)
        if str(label).startswith("*"):
            nt += 1
            cat.append({"_id": f"MED{nt:03d}", "type": "treatment", "species": canon(sp),
                        "ageYears": float(age), "label": str(label).lstrip("*").strip(),
                        "unfitYears": years, "unfitForLife": life})
        else:
            nv += 1
            cat.append({"_id": f"VAC{nv:03d}", "type": "vaccine", "species": canon(sp),
                        "ageYears": float(age), "label": str(label).strip(),
                        "product": parse_products(str(label)),
                        "unfitYears": years, "unfitForLife": life})
    return cat


def read_feeds(path):
    rows = read_table(path)[1:]
    out = []
    for i, (sp, a0, a1, label) in enumerate(rows, 1):
        out.append({"_id": f"ALI{i:03d}", "species": canon(sp), "fromAgeYears": float(a0),
                    "toAgeYears": None if float(a1) >= 99 else float(a1), "label": str(label).strip()})
    return out


# --------------------------------------------------------------------------- poids et ages
def weight_at(pts, age):
    """Regle de trois entre les deux valeurs qui encadrent l'age (en annees)."""
    if age < 0:                       # oeuf : poids constant de la ponte a l'eclosion
        return pts[0][1]
    for (a0, w0), (a1, w1) in zip(pts, pts[1:]):
        if a0 <= age <= a1 and a1 > a0 and a1 >= 0:
            return w0 + (age - a0) / (a1 - a0) * (w1 - w0)
    raise ValueError(f"age {age} hors courbe")


def last_interval_start(variety, pts):
    return LAST_INTERVAL_START_OVERRIDE.get(variety, pts[-2][0])


def make_counts(rng, varieties):
    lo, hi = VARIETIES_PER_FARM
    while True:
        ks = [rng.randint(lo, hi) for _ in range(N_FARMS)]
        if sum(ks) != MEAN_VARIETIES * N_FARMS:
            continue
        farms = []
        for k in ks:
            pool, w, pick = list(varieties), [VARIETY_WEIGHT.get(v, 0.5) for v in varieties], []
            for _ in range(k):
                i = rng.choices(range(len(pool)), weights=w)[0]
                pick.append(pool.pop(i)); w.pop(i)
            farms.append(sorted(pick, key=varieties.index))
        if {v for f in farms for v in f} == set(varieties):
            break
    slots = [(f, v) for f, vs in enumerate(farms) for v in vs]
    lo_n, hi_n = ANIMALS_PER_VARIETY
    n = [min(max(round(rng.gauss(TOTAL_ANIMALS / len(slots), 4)), lo_n), hi_n) for _ in slots]
    while sum(n) != TOTAL_ANIMALS:
        i = rng.randrange(len(n))
        step = 1 if sum(n) < TOTAL_ANIMALS else -1
        if lo_n <= n[i] + step <= hi_n:
            n[i] += step
    return slots, n


def make_animals(rng, variety, pts, n):
    first, last = pts[0][0], pts[-1][0]
    start = last_interval_start(variety, pts)
    d_min = math.ceil(first * DAYS_PER_YEAR)                 # ex. oeuf d'autruche : -42 j
    d_max = math.ceil(start * DAYS_PER_YEAR) - 1             # strictement avant 'start'
    ages = [rng.randint(d_min, d_max) for _ in range(n - 1)]
    ages.append(rng.randint(math.floor(start * DAYS_PER_YEAR) + 1,
                            math.floor(last * DAYS_PER_YEAR)))   # male reproducteur
    ages.sort(reverse=True)                                  # plus age en premier
    return [{"species": variety, "d": d, "birth": REF_DATE - timedelta(days=d),
             "weight": round(weight_at(pts, d / DAYS_PER_YEAR), 1),
             "vacc": [], "events": []} for d in ages]


# --------------------------------------------------------------------------- sante et alimentation
def stamp(rng, birth, due_days, jitter_max, d_now):
    """Horodatage UTC au jour birth+due(+jitter), jamais apres NOW."""
    j = rng.randint(0, max(0, min(jitter_max, d_now - due_days)))
    day = birth + timedelta(days=due_days + j)
    dt = datetime(day.year, day.month, day.day, rng.randint(7, 17), rng.randint(0, 59), tzinfo=timezone.utc)
    return min(dt, NOW - timedelta(hours=1))


def unfit_state(ev, hbc):
    """'life' | datetime (inapte jusqu'a) | None"""
    c = hbc[ev["code"]]
    if c["unfitForLife"]:
        return "life"
    if (c["unfitYears"] or 0) > 0:
        until = ev["date"] + timedelta(days=c["unfitYears"] * DAYS_PER_YEAR)
        return until if until > NOW else None
    return None


def animal_unfit(a, hbc):
    life, until = False, None
    for ev in a["events"]:
        s = unfit_state(ev, hbc)
        if s == "life":
            life = True
        elif s is not None and (until is None or s > until):
            until = s
    return life, until


def add_health(rng, animals_by_farm, health, vets):
    by_sp = {}
    for h in health:
        by_sp.setdefault(h["species"], []).append(h)
    for f, animals in enumerate(animals_by_farm):
        for a in animals:
            age = a["d"] / DAYS_PER_YEAR
            for h in by_sp.get(a["species"], []):
                if h["ageYears"] > age:
                    continue
                due = round(h["ageYears"] * DAYS_PER_YEAR)
                if h["type"] == "vaccine" and rng.random() < P_VACCINE_DONE:
                    a["vacc"].append({"code": h["_id"], "product": list(h["product"]),
                                      "description": h["label"],
                                      "date": stamp(rng, a["birth"], due, 10, a["d"]),
                                      "vet": rng.choice(vets[f])})
                elif h["type"] == "treatment" and rng.random() < P_TREATMENT:
                    a["events"].append({"code": h["_id"], "description": h["label"],
                                        "date": stamp(rng, a["birth"], due, 30, a["d"]),
                                        "vet": rng.choice(vets[f])})


def ensure_unfit(rng, animals_by_farm, health, vets, hbc, kind, minimum):
    """Garantit au moins `minimum` animaux inaptes a l'abattage ('life' ou 'temp')."""
    def in_kind(a):
        life, until = animal_unfit(a, hbc)
        return life if kind == "life" else (not life and until is not None)

    allx = [(f, a) for f, lst in enumerate(animals_by_farm) for a in lst]
    cands = []
    for f, a in allx:
        for h in health:
            if h["type"] != "treatment" or h["species"] != a["species"]:
                continue
            if kind == "life" and not h["unfitForLife"]:
                continue
            if kind == "temp" and not ((h["unfitYears"] or 0) > 0):
                continue
            if a["d"] / DAYS_PER_YEAR >= h["ageYears"] and all(e["code"] != h["_id"] for e in a["events"]):
                cands.append((f, a, h))
    rng.shuffle(cands)
    have = sum(1 for _, a in allx if in_kind(a))
    for f, a, h in cands:
        if have >= minimum:
            break
        if animal_unfit(a, hbc) != (False, None) and kind == "temp" and animal_unfit(a, hbc)[0]:
            continue
        if in_kind(a):
            continue
        due = round(h["ageYears"] * DAYS_PER_YEAR)
        if kind == "life":
            dt = stamp(rng, a["birth"], due, 30, a["d"])
        else:       # traitement recent : l'interdiction est encore en cours aujourd'hui
            w = math.ceil(h["unfitYears"] * DAYS_PER_YEAR)
            k = rng.randint(0, max(0, min(w - 1, a["d"] - due)))
            day = REF_DATE - timedelta(days=k)
            dt = min(datetime(day.year, day.month, day.day, rng.randint(7, 17), rng.randint(0, 59),
                              tzinfo=timezone.utc), NOW - timedelta(hours=1))
        ev = {"code": h["_id"], "description": h["label"], "date": dt, "vet": rng.choice(vets[f])}
        a["events"].append(ev)
        if kind == "temp" and unfit_state(ev, hbc) is None:      # tres rare : arrondis horaires
            a["events"].remove(ev)
            continue
        have += 1
    return have


# --------------------------------------------------------------------------- alimentation
def is_milk(fd):
    return fd["label"].startswith("Lait maternel")


def is_hay(fd):
    return fd["label"].startswith("Foin")


def hay_species(feeds):
    """Varietes ayant du lait maternel ET un aliment 'Foin' au catalogue (donc pas l'autruche)."""
    by = {}
    for fd in feeds:
        by.setdefault(fd["species"], []).append(fd)
    return {sp for sp, l in by.items() if any(map(is_milk, l)) and any(map(is_hay, l))}


def pick_hay_herds(rng, slots, feeds):
    """Cheptels (ferme, variete) nourris exclusivement au foin : lait maternel puis foin, rien d'autre.
    Les autres cheptels suivent le regime complet du catalogue."""
    ok = hay_species(feeds)
    eligible = [s for s in slots if s[1] in ok]
    chosen = {s for s in eligible if rng.random() < P_HAY_HERD}

    def n_bovins():
        return sum(1 for s in chosen if s[1] == "bovins")
    while len(chosen) < MIN_HAY_HERDS or n_bovins() < MIN_HAY_HERDS_BOVINS:
        pool = [s for s in eligible if s not in chosen and (n_bovins() >= MIN_HAY_HERDS_BOVINS or s[1] == "bovins")]
        chosen.add(rng.choice(pool))
    return chosen


# --------------------------------------------------------------------------- assemblage
def build(curves, names, health, feeds, seed):
    rng = random.Random(seed)
    varieties = list(curves)
    hbc = {h["_id"]: h for h in health}
    feeds_by_sp = {}
    for fd in feeds:
        feeds_by_sp.setdefault(fd["species"], []).append(fd)
    slots, counts = make_counts(rng, varieties)
    # generateur separe : ajouter les regimes ne change pas le reste des donnees
    hay_herds = pick_hay_herds(random.Random(seed + 1), slots, feeds)
    animals_by_farm = [[] for _ in range(N_FARMS)]
    for (f, v), n in zip(slots, counts):
        animals_by_farm[f] += make_animals(rng, v, curves[v], n)
    surn = rng.sample(VET_SURNAMES, 2 * N_FARMS)
    vets = [[f"dr.{surn[2 * i]}@veto-{FARMS[i][2].lower()}.example",
             f"dr.{surn[2 * i + 1]}@veto-{FARMS[i][2].lower()}.example"] for i in range(N_FARMS)]
    add_health(rng, animals_by_farm, health, vets)
    ensure_unfit(rng, animals_by_farm, health, vets, hbc, "life", MIN_LIFE_UNFIT)
    ensure_unfit(rng, animals_by_farm, health, vets, hbc, "temp", MIN_TEMP_UNFIT)

    farms, tag = [], 0
    for i, (nm, c, r) in enumerate(FARMS):
        out = []
        for a in animals_by_farm[i]:
            tag += 1
            age = a["d"] / DAYS_PER_YEAR
            hay_only = (i, a["species"]) in hay_herds
            diet = [{"code": fd["_id"], "description": fd["label"]}
                    for fd in feeds_by_sp.get(a["species"], [])
                    if age >= fd["fromAgeYears"] and (not hay_only or is_milk(fd) or is_hay(fd))]
            out.append({"tagId": f"AN-{tag:03d}", "species": a["species"],
                        "birthDate": a["birth"].isoformat(), "weightKg": a["weight"],
                        "diet": diet,
                        "medical": {"medical_events": sorted(a["events"], key=lambda e: e["date"]),
                                    "vaccinations": sorted(a["vacc"], key=lambda e: e["date"])}})
        farms.append({"_id": f"farm{i + 1}", "name": nm, "location": {"country": c, "region": r},
                      "animals": out})
    return farms


def curve_docs(curves, names):
    return [{"_id": sp, "commonNames": names[sp],
             "points": [{"ageYears": a, "weightKg": w} for a, w in pts]} for sp, pts in curves.items()]


# --------------------------------------------------------------------------- controles
def validate(farms, curves, health, feeds):
    hbc = {h["_id"]: h for h in health}
    fbc = {f["_id"]: f for f in feeds}
    tags, total, nvar = [], 0, 0
    n_temp = n_life = n_late = n_future = n_vacc = n_ev = n_diet = 0
    n_milk_hay = n_milk_only = 0
    regimes = {}
    ok_hay = hay_species(feeds)
    for f in farms:
        assert re.fullmatch(r"farm[0-9]+", f["_id"]) and len(f["name"]) >= 3
        assert re.fullmatch(r"[A-Z]{2}", f["location"]["country"])
        assert re.fullmatch(r"[A-Z][a-z]+", f["location"]["region"]), f["location"]
        by = {}
        for a in f["animals"]:
            assert re.fullmatch(r"AN-[0-9]{3}", a["tagId"])
            assert re.fullmatch(r"\d{4}-\d{2}-\d{2}", a["birthDate"]) and a["weightKg"] >= 0
            by.setdefault(a["species"], []).append(a); tags.append(a["tagId"])
        assert VARIETIES_PER_FARM[0] <= len(by) <= VARIETIES_PER_FARM[1], f["_id"]
        nvar += len(by)
        for sp, lst in by.items():
            pts = curves[sp]; start = last_interval_start(sp, pts)
            assert ANIMALS_PER_VARIETY[0] <= len(lst) <= ANIMALS_PER_VARIETY[1], (f["_id"], sp)
            old = 0
            for a in lst:
                birth = date.fromisoformat(a["birthDate"])
                age = (REF_DATE - birth).days / DAYS_PER_YEAR
                assert pts[0][0] - 1e-9 <= age <= pts[-1][0] + 1e-9
                assert abs(a["weightKg"] - weight_at(pts, age)) <= 0.051
                old += age > start
                # alimentation : historique complet, sans doublon
                codes = [d["code"] for d in a["diet"]]
                assert len(codes) == len(set(codes))
                for c in codes:
                    assert fbc[c]["species"] == sp and fbc[c]["fromAgeYears"] <= age + 1e-9
                # regime = soit tout le catalogue atteint, soit (cheptel "foin") lait maternel + foin seulement
                full = {k for k, fd in fbc.items() if fd["species"] == sp and fd["fromAgeYears"] <= age} if age >= 0 else set()
                hay = {k for k in full if is_milk(fbc[k]) or is_hay(fbc[k])}
                assert set(codes) in (full, hay), f"{a['tagId']} {sp}: regime inattendu"
                if full != hay:
                    regimes.setdefault((f["_id"], sp), set()).add("foin" if set(codes) == hay else "standard")
                kinds = [fbc[c] for c in codes]
                if kinds and all(is_milk(k) or is_hay(k) for k in kinds):
                    n_milk_hay += 1 if any(is_hay(k) for k in kinds) else 0
                    n_milk_only += 0 if any(is_hay(k) for k in kinds) else 1
                # le lait maternel ne peut etre exclu du regime d'aucun animal sauf l'autruche
                has_milk = any(fbc[c]["label"].startswith("Lait maternel") for c in codes)
                assert has_milk == (sp != "autruche" and age >= 0), f"{a['tagId']} {sp}: lait maternel"
                n_diet += len(codes)
                # sante
                done = set()
                for v in a["medical"]["vaccinations"]:
                    h = hbc[v["code"]]
                    assert h["type"] == "vaccine" and h["species"] == sp and v["code"] not in done
                    assert v["date"] <= NOW and v["date"].date() >= birth + timedelta(days=round(h["ageYears"] * DAYS_PER_YEAR))
                    assert re.fullmatch(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}", v["vet"])
                    done.add(v["code"]); n_vacc += 1
                for e in a["medical"]["medical_events"]:
                    h = hbc[e["code"]]
                    assert h["type"] == "treatment" and h["species"] == sp and e["date"] <= NOW
                    assert e["date"].date() >= birth + timedelta(days=round(h["ageYears"] * DAYS_PER_YEAR))
                    n_ev += 1
                late = future = False
                for h in health:
                    if h["type"] == "vaccine" and h["species"] == sp and h["_id"] not in done:
                        if h["ageYears"] <= age: late = True
                        else: future = True
                n_late += late; n_future += future
                life, until = animal_unfit({"events": a["medical"]["medical_events"]}, hbc)
                n_life += life; n_temp += (not life and until is not None)
        assert old == 1, f"{f['_id']}: {old} male(s) reproducteur(s) pour une variete"
        total += len(f["animals"])
    assert nvar == MEAN_VARIETIES * len(farms), nvar
    assert total == TOTAL_ANIMALS and len(set(tags)) == total <= 999
    assert n_life >= MIN_LIFE_UNFIT and n_temp >= MIN_TEMP_UNFIT
    # un cheptel (ferme, variete) suit un seul regime ; le regime "foin" n'existe que pour lait + foin
    assert all(len(r) == 1 for r in regimes.values()), "regime mixte dans un cheptel"
    hay_herds = [k for k, r in regimes.items() if r == {"foin"}]
    assert all(sp in ok_hay for _, sp in hay_herds)
    assert len(hay_herds) >= MIN_HAY_HERDS and sum(sp == "bovins" for _, sp in hay_herds) >= MIN_HAY_HERDS_BOVINS
    return {"animaux": total, "vaccinations": n_vacc, "evenements": n_ev, "aliments": n_diet,
            "en_retard_de_vaccin": n_late, "avec_vaccin_a_venir": n_future,
            "inaptes_abattage_temporaire": n_temp, "inaptes_abattage_a_vie": n_life,
            "cheptels_au_foin": len(hay_herds), "fermes_avec_cheptel_au_foin": len({f for f, _ in hay_herds}),
            "animaux_lait_et_foin_exclusifs": n_milk_hay, "animaux_lait_seul": n_milk_only}


# --------------------------------------------------------------------------- ecriture
def dates_to(o, mode):
    if isinstance(o, datetime):
        iso = o.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        return {"$date": iso} if mode == "ejson" else f"@@{iso}@@"
    if isinstance(o, dict):
        return {k: dates_to(v, mode) for k, v in o.items()}
    if isinstance(o, list):
        return [dates_to(v, mode) for v in o]
    return o


def js_docs(docs):
    body = ",\n".join(json.dumps(dates_to(d, "js"), ensure_ascii=False, separators=(",", ":")) for d in docs)
    return re.sub(r'"@@(.*?)@@"', r'ISODate("\1")', "[\n" + body + "\n]")


def main():
    here = Path(__file__).resolve().parent
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=str(here / "sources"), help="dossier des 3 CSV")
    ap.add_argument("--seed", type=int, default=2026)
    ap.add_argument("--out", default=str(here))
    args = ap.parse_args()
    src, out = Path(args.src), Path(args.out)

    curves, names = read_curves(src / "poids_age.csv")
    health = read_health(src / "vaccins.csv")
    feeds = read_feeds(src / "nourriture.csv")
    unknown = {x["species"] for x in health + feeds} - set(curves)
    if unknown:
        sys.exit(f"Varietes sans courbe de poids dans sources/poids_age.csv : {sorted(unknown)}")

    farms = build(curves, names, health, feeds, args.seed)
    stats = validate(farms, curves, health, feeds)
    wc = curve_docs(curves, names)

    (out / "data").mkdir(exist_ok=True); (out / "init").mkdir(exist_ok=True)
    for name, docs in (("farms", farms), ("weight_curves", wc), ("health_catalog", health),
                       ("feed_catalog", feeds)):
        (out / "data" / f"{name}.json").write_text(
            json.dumps(dates_to(docs, "ejson"), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    js = (f"// Genere par generate_seed.py (seed={args.seed}) - ne pas editer a la main.\n"
          f"db.weight_curves.insertMany({js_docs(wc)});\n"
          f"db.health_catalog.insertMany({js_docs(health)});\n"
          f"db.feed_catalog.insertMany({js_docs(feeds)});\n"
          f"db.farms.insertMany({js_docs(farms)});\n"
          "print('Seed OK : ' + db.farms.countDocuments({}) + ' fermes, ' + "
          "db.farms.aggregate([{ $unwind: '$animals' }, { $count: 'n' }]).toArray()[0].n + ' animaux, ' + "
          "db.health_catalog.countDocuments({}) + ' lignes de sante, ' + "
          "db.feed_catalog.countDocuments({}) + ' lignes d alimentation');\n")
    (out / "init" / "02-seed.js").write_text(js, encoding="utf-8")
    print(f"OK : {len(farms)} fermes (seed={args.seed})")
    for k, v in stats.items():
        print(f"  {k}: {v}")


if __name__ == "__main__":
    main()
