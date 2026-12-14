"""Valeurs attendues des tests, calculees en Python pur a partir de data/*.json.

Rien ici ne passe par MongoDB : ce module sert d'oracle. Il n'importe pas generate_seed.py,
pour que les tests ne valident pas le generateur avec son propre code.
"""
import json
import re
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

REF = date(2026, 12, 18)                                   # "date du jour" du projet
NOW = datetime(2026, 12, 18, 12, 0, tzinfo=timezone.utc)
DPY = 365.25
BREEDER_START_OVERRIDE = {"bovins": 3.0}                   # regle metier : taureau de 3 a 7 ans
NAMES = ("farms", "weight_curves", "health_catalog", "feed_catalog")
EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")


def parse_iso(s):
    """'2026-03-05T09:30:00Z' ou '...:00.000Z' -> datetime UTC."""
    return datetime.strptime(s[:19], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc)


def norm_dates(o):
    """JSON etendu {"$date": "..Z"} -> '..:00.000Z' (la forme que donne JSON.stringify dans mongosh)."""
    if isinstance(o, dict):
        if set(o) == {"$date"}:
            return o["$date"][:19] + ".000Z"
        return {k: norm_dates(v) for k, v in o.items()}
    if isinstance(o, list):
        return [norm_dates(v) for v in o]
    return o


def load_raw(root):
    return {n: json.loads((Path(root) / "data" / f"{n}.json").read_text(encoding="utf-8")) for n in NAMES}


def with_datetimes(o):
    """Variante ou les dates sont des datetime (pour les calculs).
    Accepte le JSON etendu {"$date": ...} (data/*.json) et les chaines ISO 'AAAA-MM-JJTHH:MM:SS.000Z'
    que donne JSON.stringify dans mongosh pour les champs date des evenements et vaccinations."""
    if isinstance(o, dict):
        if set(o) == {"$date"}:
            return parse_iso(o["$date"])
        return {k: (parse_iso(v) if k == "date" and isinstance(v, str) else with_datetimes(v)) for k, v in o.items()}
    if isinstance(o, list):
        return [with_datetimes(v) for v in o]
    return o


def age_years(a):
    return (REF - date.fromisoformat(a["birthDate"])).days / DPY


def weight_at(points, age):
    pts = sorted((p["ageYears"], p["weightKg"]) for p in points)
    if age < 0:
        return pts[0][1]
    for (a0, w0), (a1, w1) in zip(pts, pts[1:]):
        if a0 <= age <= a1 and a1 > a0:
            return w0 + (age - a0) / (a1 - a0) * (w1 - w0)
    raise ValueError(f"age {age} hors courbe")


# ----------------------------------------------------------------------------- cas de requetes
def q1_vaccins_a_faire(data):
    """{(ferme, tagId, code vaccin, echeance 'YYYY-MM-DD')} : vaccins du catalogue sans vaccination enregistree."""
    cat = [h for h in data["health_catalog"] if h["type"] == "vaccine"]
    rows = set()
    for f in data["farms"]:
        for a in f["animals"]:
            done = {v["code"] for v in a["medical"]["vaccinations"]}
            birth = date.fromisoformat(a["birthDate"])
            for h in cat:
                if h["species"] == a["species"] and h["_id"] not in done:
                    due = birth + timedelta(days=round(h["ageYears"] * DPY))
                    rows.add((f["_id"], a["tagId"], h["_id"], due.isoformat()))
    return rows


def q2_inaptes_abattage(data, at):
    """{(ferme, tagId, espece): (a_vie, jusqu_au 'YYYY-MM-DD' ou None)} pour les animaux inaptes a la date `at`."""
    cat = {h["_id"]: h for h in data["health_catalog"]}
    res = {}
    for f in data["farms"]:
        for a in f["animals"]:
            life, until = False, None
            for e in a["medical"]["medical_events"]:
                c = cat[e["code"]]
                if c["unfitForLife"]:
                    life = True
                elif (c["unfitYears"] or 0) > 0:
                    u = e["date"] + timedelta(milliseconds=round(c["unfitYears"] * DPY * 86400000))
                    if u > at:
                        until = u if until is None else max(until, u)
            if life or until is not None:
                res[(f["_id"], a["tagId"], a["species"])] = (life, None if life else until.date().isoformat())
    return res


def cheptels(data):
    """{(ferme, espece): [animaux]}"""
    out = {}
    for f in data["farms"]:
        for a in f["animals"]:
            out.setdefault((f["_id"], a["species"]), []).append(a)
    return out


def q3_cheptel_jamais_mange(data):
    """{code aliment: [cheptels 'fermeN|espece' dont aucun animal n'a jamais mange cet aliment]}"""
    ch = cheptels(data)
    eaten = {k: {d["code"] for a in lst for d in a["diet"]} for k, lst in ch.items()}
    return {fd["_id"]: sorted(f"{fm}|{sp}" for (fm, sp), e in eaten.items()
                              if sp == fd["species"] and fd["_id"] not in e)
            for fd in data["feed_catalog"]}


def q4_foin_exclusif(data):
    milk = {x["_id"] for x in data["feed_catalog"] if x["label"].startswith("Lait maternel")}
    hay = {x["_id"] for x in data["feed_catalog"] if x["label"].startswith("Foin")}
    lait_foin, foin_seul, bovins = [], [], []
    for f in data["farms"]:
        for a in f["animals"]:
            codes = {d["code"] for d in a["diet"]}
            if codes & hay and codes <= (milk | hay):
                lait_foin.append(a["tagId"])
                if a["species"] == "bovins":
                    bovins.append(a["tagId"])
            rest = codes - milk
            if rest and rest <= hay:
                foin_seul.append(a["tagId"])
    return {"laitEtFoin": sorted(lait_foin), "foinSansLait": sorted(foin_seul), "bovins": sorted(bovins)}


# ----------------------------------------------------------------------------- invariants sur la base vivante
def invariants(dump):
    """Controle les regles metier sur le CONTENU de la base (lu dans MongoDB) ; {nom: [problemes]}."""
    farms = with_datetimes(dump["farms"])
    wc = {c["_id"]: c["points"] for c in dump["weight_curves"]}
    hc = {h["_id"]: h for h in dump["health_catalog"]}
    fc = {x["_id"]: x for x in dump["feed_catalog"]}
    milk = {k for k, x in fc.items() if x["label"].startswith("Lait maternel")}
    hay = {k for k, x in fc.items() if x["label"].startswith("Foin")}
    P = {n: [] for n in ("N01", "N02", "N03", "N04", "N05", "N06", "N07", "N08", "N09")}

    animals = [(f, a) for f in farms for a in f["animals"]]
    # N01
    ids = sorted(f["_id"] for f in farms)
    if ids != sorted(f"farm{i}" for i in range(1, 11)):
        P["N01"].append(f"fermes: {ids}")
    tags = sorted(a["tagId"] for _, a in animals)
    if tags != [f"AN-{i:03d}" for i in range(1, 951)]:
        P["N01"].append(f"tagId: {len(tags)} animaux, {len(set(tags))} uniques, de {tags[0]} a {tags[-1]}")
    # N02
    ch = cheptels({"farms": farms})
    nvar = {}
    for (fm, sp), lst in ch.items():
        nvar[fm] = nvar.get(fm, 0) + 1
        if not 5 <= len(lst) <= 25:
            P["N02"].append(f"{fm}|{sp}: {len(lst)} animaux (attendu 5 a 25)")
        if sp not in wc:
            P["N02"].append(f"{fm}|{sp}: variete absente de weight_curves")
    for fm, n in nvar.items():
        if not 3 <= n <= 7:
            P["N02"].append(f"{fm}: {n} varietes (attendu 3 a 7)")
    if sum(nvar.values()) != 50:
        P["N02"].append(f"total ferme x variete = {sum(nvar.values())} (attendu 50, moyenne 5)")
    # N03 / N04 / N05
    for (fm, sp), lst in ch.items():
        pts = sorted((p["ageYears"], p["weightKg"]) for p in wc.get(sp, []))
        if not pts:
            continue
        start = BREEDER_START_OVERRIDE.get(sp, pts[-2][0])
        old = 0
        for a in lst:
            age = age_years(a)
            try:
                if abs(weight_at(wc[sp], age) - a["weightKg"]) > 0.051:
                    P["N03"].append(f"{a['tagId']} {sp}: poids {a['weightKg']} != {weight_at(wc[sp], age):.2f}")
            except ValueError as e:
                P["N03"].append(f"{a['tagId']}: {e}")
            if age > start:
                old += 1
                if age > pts[-1][0] + 1e-9:
                    P["N04"].append(f"{a['tagId']}: age {age:.2f} > dernier point {pts[-1][0]}")
            if age < 0 and (sp != "autruche" or a["diet"]):
                P["N05"].append(f"{a['tagId']}: age negatif ({sp}) ou oeuf avec un regime")
        if old != 1:
            P["N04"].append(f"{fm}|{sp}: {old} animaux dans le dernier intervalle (attendu exactement 1)")
    # N06 : regime
    regimes = {}
    for fm_f, a in animals:
        sp, age = a["species"], age_years(a)
        codes = [d["code"] for d in a["diet"]]
        has_milk = bool(set(codes) & milk)
        if has_milk != (sp != "autruche" and age >= 0):
            P["N06"].append(f"{a['tagId']} {sp}: lait maternel {'present' if has_milk else 'absent'}")
        if len(codes) != len(set(codes)):
            P["N06"].append(f"{a['tagId']}: aliment en double")
        full = {k for k, x in fc.items() if x["species"] == sp and x["fromAgeYears"] <= age} if age >= 0 else set()
        hay_set = {k for k in full if k in milk or k in hay}
        if set(codes) not in (full, hay_set):
            P["N06"].append(f"{a['tagId']} {sp}: regime ni complet ni lait+foin")
        elif full != hay_set:
            regimes.setdefault((fm_f["_id"], sp), set()).add("foin" if set(codes) == hay_set else "complet")
    for k, r in regimes.items():
        if len(r) != 1:
            P["N06"].append(f"{k[0]}|{k[1]}: regimes melanges {sorted(r)}")
    hay_herds = [k for k, r in regimes.items() if r == {"foin"}]
    if len(hay_herds) < 6 or sum(sp == "bovins" for _, sp in hay_herds) < 2:
        P["N06"].append(f"cheptels au foin: {len(hay_herds)} (attendu >= 6 dont >= 2 de bovins)")
    # N07 / N08 : sante
    n_life = n_temp = 0
    for f, a in animals:
        sp, birth = a["species"], date.fromisoformat(a["birthDate"])
        seen = set()
        for kind, prefix, typ in (("vaccinations", "VAC", "vaccine"), ("medical_events", "MED", "treatment")):
            P_ = P["N07" if kind == "vaccinations" else "N08"]
            for e in a["medical"][kind]:
                c = hc.get(e["code"])
                if not c or c["type"] != typ or c["species"] != sp or not e["code"].startswith(prefix):
                    P_.append(f"{a['tagId']}: code {e['code']} invalide pour {sp}")
                    continue
                if (kind, e["code"]) in seen:
                    P_.append(f"{a['tagId']}: {e['code']} en double")
                seen.add((kind, e["code"]))
                due = birth + timedelta(days=round(c["ageYears"] * DPY))
                if e["date"].date() < due or e["date"] > NOW:
                    P_.append(f"{a['tagId']}: {e['code']} date {e['date']:%Y-%m-%d} hors bornes ({due} .. 2026-12-18)")
                if not EMAIL.fullmatch(e["vet"]):
                    P["N09"].append(f"{a['tagId']}: vet {e['vet']}")
        life, until = False, None
        for e in a["medical"]["medical_events"]:
            c = hc.get(e["code"])
            if c and c["unfitForLife"]:
                life = True
            elif c and (c["unfitYears"] or 0) > 0 and e["date"] + timedelta(days=c["unfitYears"] * DPY) > NOW:
                until = True
        n_life += life
        n_temp += (not life and bool(until))
    if n_life < 8 or n_temp < 8:
        P["N08"].append(f"inaptes a l'abattage aujourd'hui: {n_life} a vie, {n_temp} temporaires (attendu >= 8 chacun)")
    for f in farms:
        vets = {e["vet"] for a in f["animals"] for k in ("vaccinations", "medical_events") for e in a["medical"][k]}
        if len(vets) > 2:
            P["N09"].append(f"{f['_id']}: {len(vets)} veterinaires (attendu <= 2)")
    return P


# ----------------------------------------------------------------------------- questions de l'enonce (docs/questions_requetes.md)
def _fnum(fid):
    return int(fid[4:])


def questions_prof(data):
    """Reponses attendues des 21 questions, sous la forme normalisee que produit queries/questions_prof.js :
    liste triee d'identifiants de fermes, ou {ferme: valeur}."""
    farms = data["farms"]
    S = lambda pred: sorted((f["_id"] for f in farms if pred(f)), key=_fnum)
    has = lambda f, fn: any(fn(a) for a in f["animals"])
    first = lambda f, fn: next((a for a in f["animals"] if fn(a)), None)
    out = {}
    out["Q01"] = [[f["_id"], f["name"], f["location"]["country"], f["location"]["region"]] for f in farms]
    out["Q02"] = S(lambda f: f["location"]["country"] == "FR")
    out["Q03"] = S(lambda f: f["location"]["region"][0] in "AB")
    out["Q04"] = S(lambda f: has(f, lambda a: a["species"] == "porcins"))
    out["Q05"] = S(lambda f: {"ovins", "caprins"} <= {a["species"] for a in f["animals"]})
    out["Q06"] = S(lambda f: not has(f, lambda a: a["species"] == "chicken"))
    out["Q07"] = S(lambda f: len(f["animals"]) == 6)
    out["Q07b"] = S(lambda f: len(f["animals"]) == len(farms[-1]["animals"]))   # variante : autant d'animaux que la derniere ferme
    out["Q08"] = {f["_id"]: len(f["animals"]) for f in farms}
    out["Q09"] = S(lambda f: has(f, lambda a: a["species"] == "bovins") and has(f, lambda a: a["weightKg"] < 10))
    out["Q10"] = S(lambda f: has(f, lambda a: a["species"] == "bovins" and a["weightKg"] < 10))
    out["Q11"] = {f["_id"]: first(f, lambda a: a["species"] == "bovins" and a["weightKg"] > 700)["tagId"]
                  for f in farms if has(f, lambda a: a["species"] == "bovins" and a["weightKg"] > 700)}
    out["Q12"] = {f["_id"]: "AN-016" for f in farms if has(f, lambda a: a["tagId"] == "AN-016")}
    out["Q13"] = S(lambda f: has(f, lambda a: any(e["vet"] == "dr.petit@veto-alpes.example" for e in a["medical"]["medical_events"])))
    out["Q14"] = S(lambda f: has(f, lambda a: any("Tétanos" in v["product"] for v in a["medical"]["vaccinations"])))
    out["Q15"] = S(lambda f: has(f, lambda a: any(v["vet"].endswith("@veto-ardennes.example") for v in a["medical"]["vaccinations"])))
    out["Q16"] = S(lambda f: has(f, lambda a: not a["medical"]["vaccinations"]))
    out["Q17"] = {f["_id"]: sum(a["species"] in ("ovins", "caprins") for a in f["animals"]) for f in farms}
    out["Q18"] = {f["_id"]: first(f, lambda a: a["species"] == "ovins" and a["weightKg"] < 60)["tagId"]
                  for f in farms if has(f, lambda a: a["species"] == "ovins" and a["weightKg"] < 60)}
    out["Q19"] = S(lambda f: has(f, lambda a: a["species"] == "porcins" and any(e["code"] == "MED005" for e in a["medical"]["medical_events"])))
    out["Q20"] = S(lambda f: has(f, lambda a: a["species"] == "caprins" and any(v["code"] == "VAC030" for v in a["medical"]["vaccinations"])))
    out["Q21"] = S(lambda f: has(f, lambda a: a["species"] == "chicken" and a["medical"]["medical_events"]))
    return out
