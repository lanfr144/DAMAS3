#!/usr/bin/env python3
"""Tests d'integration : verifient que le conteneur MongoDB donne les resultats attendus.

  python3 tests/run_tests.py                 tests de base (conteneur deja demarre avec start.sh / start.ps1)
  python3 tests/run_tests.py --persistence   + arret/redemarrage du conteneur (les donnees doivent survivre)
  python3 tests/run_tests.py --ports         + controle du port (port deja pris, port libre suivant) sur une copie
  python3 tests/run_tests.py --all           tout
  python3 tests/run_tests.py --only Q1,N04   seulement ces identifiants (prefixes acceptes : Q, V:farms ...)
  python3 tests/run_tests.py --queries-dir MES_REQUETES   utilise VOS requetes q1_*.js ... a la place de celles de reference

Les valeurs attendues sont calculees en Python a partir de data/*.json (tests/expected.py), jamais par MongoDB.
Le mot de passe n'est jamais lu : mongosh s'execute DANS le conteneur avec ses propres variables d'environnement.
Python 3.9+, bibliotheque standard seulement. Rapport ecrit aussi dans tests/last_report.txt.
"""
import argparse
import json
import platform
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import traceback
from datetime import datetime, timezone
from pathlib import Path

import expected as E

TESTS_DIR = Path(__file__).resolve().parent
ROOT = TESTS_DIR.parent
MONGOSH = ('cat > /tmp/t_$$.js && mongosh --quiet -u "$MONGO_INITDB_ROOT_USERNAME" '
           '-p "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin '
           '"$MONGO_INITDB_DATABASE" /tmp/t_$$.js; rc=$?; rm -f /tmp/t_$$.js; exit $rc')


class MongoError(Exception):
    pass


def sh(cmd, input=None, timeout=180, cwd=None):
    return subprocess.run(cmd, input=input, capture_output=True, text=True, timeout=timeout, cwd=cwd)


def read_env(path):
    env = {}
    for line in Path(path).read_text(encoding="utf-8").splitlines():
        if re.match(r"^\s*[^#\s][^=]*=", line):
            k, v = line.split("=", 1)
            env[k.strip()] = v.strip().strip("\r")
    return env


class Ctx:
    def __init__(self, args, env):
        self.args, self.env = args, env
        self.container = env.get("CONTAINER_NAME", "farms-mongo")
        self.port = env.get("MONGO_PORT", "27017")
        self.data = E.load_raw(ROOT)
        self.cache = {}

    def mongo(self, js, timeout=240):
        p = sh(["docker", "exec", "-i", self.container, "sh", "-c", MONGOSH], input=js, timeout=timeout)
        lines = [l for l in p.stdout.splitlines() if l.startswith("RESULT:")]
        if p.returncode != 0 or not lines:
            raise MongoError(f"mongosh a echoue (code {p.returncode}) :\n{(p.stdout + p.stderr).strip()[-1800:]}")
        return json.loads(lines[-1][7:])

    def script(self, name, prefix=""):
        return prefix + (TESTS_DIR / name).read_text(encoding="utf-8")

    def query(self, name, prefix=""):
        d = Path(self.args.queries_dir) if self.args.queries_dir else TESTS_DIR / "queries"
        files = sorted(d.glob(f"{name}*.js"))
        if not files:
            raise MongoError(f"aucun fichier {name}*.js dans {d}")
        return self.mongo(prefix + files[0].read_text(encoding="utf-8"))

    def cached(self, key, fn):
        if key not in self.cache:
            self.cache[key] = fn()
        return self.cache[key]

    def info(self):
        return self.cached("info", lambda: self.mongo(self.script("js/info.js")))

    def dump(self):
        return self.cached("dump", lambda: self.mongo(self.script("js/dump.js")))


REGISTRY = []


def test(tid, desc, group="base", needs_mongo=True):
    def deco(fn):
        REGISTRY.append((tid, desc, group, needs_mongo, fn))
        return fn
    return deco


def add(tid, desc, fn, group="base", needs_mongo=True):
    REGISTRY.append((tid, desc, group, needs_mongo, fn))


def show(items, n=8):
    items = list(items)
    s = "\n".join("      " + str(x) for x in items[:n])
    return s + (f"\n      ... (+{len(items) - n})" if len(items) > n else "")


def diff_sets(exp, got, what):
    exp, got = set(exp), set(got)
    if exp == got:
        return True, f"{len(exp)} {what}"
    miss, extra = sorted(exp - got), sorted(got - exp)
    d = f"{len(exp)} {what} attendus, {len(got)} obtenus"
    if miss:
        d += f"\n    manquants ({len(miss)}) :\n{show(miss)}"
    if extra:
        d += f"\n    en trop ({len(extra)}) :\n{show(extra)}"
    return False, d


# =============================================================================== infrastructure
@test("I01", "Conteneur demarre et sain (health check = healthy)", needs_mongo=False)
def i01(c):
    p = sh(["docker", "inspect", "-f", "{{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{end}}", c.container])
    if p.returncode != 0:
        return False, f"conteneur '{c.container}' introuvable : {p.stderr.strip()}"
    out = p.stdout.strip()
    return out == "running healthy", f"etat : {out!r} (attendu 'running healthy')"


@test("I02", "Port publie = MONGO_PORT du .env, uniquement sur 127.0.0.1", needs_mongo=False)
def i02(c):
    p = sh(["docker", "port", c.container, "27017/tcp"])
    lines = [l.strip() for l in p.stdout.splitlines() if l.strip()]
    ok = bool(lines) and all(l == f"127.0.0.1:{c.port}" for l in lines)
    return ok, f"docker port : {lines} ; .env : MONGO_PORT={c.port}"


@test("I03", "Donnees dans des volumes nommes Docker (/data/db)", needs_mongo=False)
def i03(c):
    p = sh(["docker", "inspect", "-f", "{{json .Mounts}}", c.container])
    mounts = json.loads(p.stdout or "[]")
    m = {x["Destination"]: x for x in mounts}
    want = f"{c.container}_data"
    ok = "/data/db" in m and m["/data/db"]["Type"] == "volume" and m["/data/db"].get("Name") == want
    return ok, f"/data/db -> {m.get('/data/db', {}).get('Type')} {m.get('/data/db', {}).get('Name')} (attendu volume {want})"


@test("I04", "Journal du 1er demarrage : message 'Seed OK : 10 fermes, 950 animaux'", needs_mongo=False)
def i04(c):
    p = sh(["docker", "logs", c.container])
    txt = p.stdout + p.stderr
    m = re.search(r"Seed OK : (\d+) fermes, (\d+) animaux", txt)
    if not m:
        return "SKIP", "message absent (conteneur recree apres un 'down' ou journal tronque) - non bloquant"
    return (m.group(1), m.group(2)) == ("10", "950"), m.group(0)


@test("I05", "Acces sans identifiants refuse (authentification obligatoire)", needs_mongo=False)
def i05(c):
    js = "try { db.getSiblingDB('farms').farms.countDocuments({}); print('ACCES_LIBRE'); } catch (e) { print('REFUSE:' + e.codeName); }"
    p = sh(["docker", "exec", c.container, "mongosh", "--quiet", "--eval", js])
    out = (p.stdout + p.stderr).strip()
    return "REFUSE" in out and "ACCES_LIBRE" not in out, out[-300:]


# =============================================================================== contenu
@test("D01", "Effectifs : 10 fermes, 950 animaux, catalogues complets")
def d01(c):
    got = c.info()["counts"]
    d = c.data
    exp = {"farms": len(d["farms"]), "animals": sum(len(f["animals"]) for f in d["farms"]),
           "weight_curves": len(d["weight_curves"]), "health_catalog": len(d["health_catalog"]),
           "vaccines": sum(h["type"] == "vaccine" for h in d["health_catalog"]),
           "treatments": sum(h["type"] == "treatment" for h in d["health_catalog"]),
           "feed_catalog": len(d["feed_catalog"])}
    bad = {k: (exp[k], got.get(k)) for k in exp if exp[k] != got.get(k)}
    return not bad, f"{got}" if not bad else f"ecarts (attendu, obtenu) : {bad}"


@test("D02", "Collections et validateurs $jsonSchema installes (niveau strict, action error)")
def d02(c):
    cols = {x["name"]: x for x in c.info()["collections"]}
    probs = []
    for n in ("farms", "weight_curves", "health_catalog", "feed_catalog"):
        x = cols.get(n)
        if not x:
            probs.append(f"{n}: collection absente")
        elif not x["validator"] or x["level"] != "strict" or x["action"] != "error":
            probs.append(f"{n}: validateur {x}")
    return not probs, "; ".join(probs) or "4 collections validees"


@test("D03", "Index : tagId unique, espece, codes de sante, catalogues")
def d03(c):
    idx = c.info()["indexes"]

    def has(coll, key, unique=None):
        for i in idx[coll]:
            if i["key"] == key and (unique is None or bool(i.get("unique")) == unique):
                return True
        return False
    checks = [("farms", {"animals.tagId": 1}, True), ("farms", {"animals.species": 1}, None),
              ("farms", {"animals.medical.medical_events.code": 1}, None),
              ("farms", {"animals.medical.vaccinations.code": 1}, None),
              ("health_catalog", {"species": 1, "ageYears": 1}, None),
              ("feed_catalog", {"species": 1, "fromAgeYears": 1}, None)]
    miss = [f"{co} {k}{' unique' if u else ''}" for co, k, u in checks if not has(co, k, u)]
    return not miss, "index manquants : " + "; ".join(miss) if miss else "6 index presents"


@test("D04", "Contenu de la base identique a data/*.json (4 collections, tous les documents)")
def d04(c):
    dump = c.dump()
    probs = []
    for n in E.NAMES:
        exp = sorted(E.norm_dates(c.data[n]), key=lambda x: x["_id"])
        got = sorted(dump[n], key=lambda x: x["_id"])
        if exp != got:
            gi = {x["_id"]: x for x in got}
            ei = {x["_id"]: x for x in exp}
            bad = [k for k in ei if ei[k] != gi.get(k)]
            probs.append(f"{n}: {len(bad)} document(s) different(s) ou absent(s), p. ex. {bad[:3]}, "
                         f"{len(set(gi) - set(ei))} en trop")
    return not probs, "; ".join(probs) or "4 collections identiques"


def inv_test(key, desc):
    def run(c):
        probs = E.invariants(c.dump())[key]
        return not probs, (f"{len(probs)} probleme(s) :\n{show(probs)}" if probs else "ok")
    add(key, desc, run)


inv_test("N01", "Regles : 10 fermes farm1..farm10, 950 animaux, tagId AN-001..AN-950 uniques et continus")
inv_test("N02", "Regles : 3 a 7 varietes par ferme (50 au total), 5 a 25 animaux par cheptel")
inv_test("N03", "Regles : poids = regle de trois sur weight_curves (a 0,05 kg pres)")
inv_test("N04", "Regles : un seul male reproducteur par cheptel (dernier intervalle d'age)")
inv_test("N05", "Regles : seuls des oeufs d'autruche ont un age negatif, sans regime")
inv_test("N06", "Regles : regime complet ou lait+foin ; lait maternel sauf autruche ; >= 6 cheptels au foin")
inv_test("N07", "Regles : vaccinations valides (code VAC, espece, pas de doublon, dates dans les bornes)")
inv_test("N08", "Regles : traitements valides (code MED) ; >= 8 inaptes a l'abattage temporaires et >= 8 a vie")
inv_test("N09", "Regles : veterinaires = emails valides, 2 au plus par ferme")


# =============================================================================== validateurs
VALID_EXPECT = {"control": "ACCEPTED"}


def validator_cases():
    names = (TESTS_DIR / "js" / "validators.js").read_text(encoding="utf-8")
    out = []
    for m in re.finditer(r"^  (\w+): d => ", names, re.M):
        out.append("farms:" + m.group(1))
    out += ["health_catalog:control", "health_catalog:code_invalide", "health_catalog:type_inconnu",
            "health_catalog:espece_inconnue", "feed_catalog:control", "feed_catalog:espece_inconnue",
            "feed_catalog:code_invalide", "weight_curves:control", "weight_curves:espece_inconnue",
            "weight_curves:un_seul_point"]
    return out


def make_validator_test(case):
    def run(c):
        res = c.cached("validators", lambda: c.mongo(c.script("js/validators.js")))
        got = res.get(case, "ABSENT")
        want = "ACCEPTED" if case.endswith(":control") else "REJECTED"
        return got == want, f"{got} (attendu {want})"
    return run


for _case in validator_cases():
    kind = "document valide accepte" if _case.endswith(":control") else "document invalide refuse"
    add(f"V:{_case}", f"Validateur {_case.replace(':', ' / ')} : {kind}", make_validator_test(_case))


# =============================================================================== cas d'usage (requetes)
@test("Q1", "Cas 1 - vaccins encore a faire : (ferme, animal, vaccin, date d'echeance)")
def q1(c):
    rows = c.query("q1")
    got = {(r["farm"], r["tagId"], r["code"], r["due"]) for r in rows}
    if len(got) != len(rows):
        return False, f"{len(rows) - len(got)} doublon(s) dans le resultat"
    exp = E.q1_vaccins_a_faire(c.data)
    ok, d = diff_sets(exp, got, "echeances")
    ref = E.REF.isoformat()
    late = sum(1 for r in got if r[3] <= ref)
    late_animals = len({r[:2] for r in got if r[3] <= ref})
    return ok, d + f" | en retard : {late} vaccins sur {late_animals} animaux ; a venir : {len(got) - late}"


def make_q2(at_iso):
    def run(c):
        rows = c.query("q2", prefix=f"const AT = new Date('{at_iso}');\n")
        got = {(r["farm"], r["tagId"], r["species"]): (r["definitive"], r["until"]) for r in rows}
        if len(got) != len(rows):
            return False, f"{len(rows) - len(got)} doublon(s)"
        at = E.parse_iso(at_iso)
        exp = E.q2_inaptes_abattage(c.with_dates(), at)
        ok, d = diff_sets(exp.keys(), got.keys(), "animaux inaptes")
        if ok:
            bad = [(k, exp[k], got[k]) for k in exp if exp[k] != got[k]]
            if bad:
                return False, f"{len(bad)} animal(aux) avec une echeance differente (attendu, obtenu) :\n{show(bad)}"
        life = sum(1 for v in exp.values() if v[0])
        return ok, d + f" dont {life} a vie, {len(exp) - life} jusqu'a une date"
    return run


Ctx.with_dates = lambda self: self.cached("dates", lambda: E.with_datetimes(self.data))
add("Q2a", "Cas 2 - inaptes a l'abattage au 2026-12-18 (jour du projet)", make_q2("2026-12-18T12:00:00Z"))
add("Q2b", "Cas 2 - inaptes a l'abattage au 2026-12-26 (une partie des interdictions courtes est levee)", make_q2("2026-12-26T00:00:00Z"))
add("Q2c", "Cas 2 - inaptes a l'abattage au 2027-01-05 (il ne reste que les interdits a vie)", make_q2("2027-01-05T00:00:00Z"))


@test("Q3", "Cas 3 - cheptel (ferme x variete) qui n'a jamais mange un aliment donne (47 aliments)")
def q3(c):
    got = c.query("q3")
    exp = E.q3_cheptel_jamais_mange(c.data)
    if got == exp:
        n = sum(1 for v in exp.values() if v)
        return True, f"{len(exp)} aliments, dont {n} jamais manges par au moins un cheptel"
    bad = sorted(k for k in exp if got.get(k) != exp[k]) + sorted(k for k in got if k not in exp)
    return False, f"{len(bad)} aliment(s) different(s), p. ex. :\n" + show(
        f"{k}: attendu {exp.get(k)} obtenu {got.get(k)}" for k in bad)


def make_q4(key, what):
    def run(c):
        got = c.cached("q4", lambda: c.query("q4"))
        exp = E.q4_foin_exclusif(c.data)
        ok, d = diff_sets(exp[key], got.get(key, []), what)
        return ok, d
    return run


add("Q4a", "Cas 4 - nourris exclusivement de lait maternel et de foin", make_q4("laitEtFoin", "animaux"))
add("Q4b", "Cas 4 - nourris exclusivement de foin, lait maternel ignore", make_q4("foinSansLait", "animaux"))
add("Q4c", "Cas 4 - bovins nourris exclusivement de foin", make_q4("bovins", "bovins"))


@test("QP", "Questions de l enonce : 21 requetes + 1 variante (queries/questions_prof.js, docs/questions_requetes.md) et index ux_animal_tag")
def qp(c):
    got = c.mongo((ROOT / "queries" / "questions_prof.js").read_text(encoding="utf-8"))
    exp = E.questions_prof(c.data)
    bad = [k for k in exp if got.get(k) != exp[k]]
    if bad:
        return False, f"{len(bad)} question(s) differente(s) :\n" + show(
            f"{k}: attendu {str(exp[k])[:90]} / obtenu {str(got.get(k))[:90]}" for k in bad)
    plan = got.get("Q12_plan", {})
    if plan.get("collscan") or plan.get("index") != "ux_animal_tag":
        return False, (f"Q12 : plan {plan} (attendu : aucun COLLSCAN, index ux_animal_tag). Base creee avant le renommage ? "
                       "voir docs/questions_requetes.md, section Index.")
    return True, f"{len(exp)} reponses conformes ; Q12 : index {plan['index']}, etapes {plan.get('stages')}"


@test("Z01", "Aucun reste de test dans la base (seulement les 4 collections attendues)")
def z01(c):
    got = c.mongo(c.script("js/cleanup.js"))["collections"]
    want = sorted(E.NAMES)
    return got == want, f"collections : {got}"


# =============================================================================== persistance (--persistence)
def compose(c, *a, timeout=300):
    return sh(["docker", "compose", "--project-directory", str(ROOT), "-f", str(ROOT / "docker-compose.yml"), *a],
              timeout=timeout)


def wait_healthy(c, seconds=240):
    t = time.time()
    while time.time() - t < seconds:
        p = sh(["docker", "inspect", "-f", "{{if .State.Health}}{{.State.Health.Status}}{{end}}", c.container])
        if p.stdout.strip() == "healthy":
            return True
        time.sleep(3)
    return False


@test("P01", "Persistance : 'compose down' puis 'up' (conteneur recree) -> donnees intactes, pas de re-seed", group="persistence")
def p01(c):
    before_id = sh(["docker", "inspect", "-f", "{{.Id}}", c.container]).stdout.strip()
    c.mongo(c.script("js/sentinel_write.js"))
    p = compose(c, "down")
    if p.returncode != 0:
        return False, "compose down : " + p.stderr[-400:]
    p = compose(c, "up", "-d", "--wait")
    if p.returncode != 0:
        return False, "compose up : " + (p.stdout + p.stderr)[-600:]
    if not wait_healthy(c):
        return False, "le conteneur n'est pas redevenu healthy"
    c.cache.clear()
    after_id = sh(["docker", "inspect", "-f", "{{.Id}}", c.container]).stdout.strip()
    s = c.mongo(c.script("js/sentinel_check.js"))
    counts = c.info()["counts"]
    ok = (before_id != after_id and s["found"] and counts["farms"] == 10 and counts["animals"] == 950)
    return ok, (f"conteneur recree : {before_id != after_id} ; sentinelle retrouvee : {s['found']} ; "
                f"fermes {counts['farms']}, animaux {counts['animals']} (attendu 10 / 950)")


# =============================================================================== ports (--ports)
class PortProbe:
    """Occupe un port local pendant un test."""
    def __init__(self):
        self.s = socket.socket()
        self.s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.s.bind(("127.0.0.1", 0))
        self.s.listen(1)
        self.port = self.s.getsockname()[1]

    def close(self):
        self.s.close()


def project_name(d):
    """Nom de projet Compose qu'utiliserait ce dossier (cle 'name' de 'docker compose config')."""
    p = sh(["docker", "compose", "--project-directory", str(d), "-f", str(Path(d) / "docker-compose.yml"),
            "config", "--format", "json"])
    try:
        return json.loads(p.stdout)["name"]
    except Exception:
        raise MongoError("docker compose config illisible :\n" + (p.stdout + p.stderr)[-600:])


def portcase(c, strict, port_getter, expect):
    tmp = Path(tempfile.mkdtemp(prefix="farms-porttest-"))
    proj = tmp / "p"
    shutil.copytree(ROOT, proj, ignore=shutil.ignore_patterns(".git", "tests", "data", "__pycache__", "*.xlsx", "sources", ".env"))
    name = "farms-mongo-porttest"
    probe = PortProbe()
    try:
        env = dict(c.env)
        env.update(CONTAINER_NAME=name, MONGO_PORT=str(port_getter(probe)))
        (proj / ".env").write_text("".join(f"{k}={v}\n" for k, v in env.items()), encoding="utf-8")
        (proj / ".env").chmod(0o600)
        # Garde-fou : la copie jetable ne doit JAMAIS partager le projet Compose du vrai conteneur,
        # sinon 'up' le remplacerait et 'down -v' le supprimerait.
        if project_name(proj) == project_name(ROOT):
            raise MongoError("garde-fou : la copie de test a le meme nom de projet Compose que le vrai conteneur ; "
                             "test annule pour ne pas le supprimer (verifiez la cle 'name' de docker-compose.yml).")
        cmd = ["bash", "start.sh"] + (["--strict"] if strict else [])
        p = sh(cmd, cwd=proj, timeout=420)
        return expect(c, proj, name, probe, p, env)
    finally:
        probe.close()
        sh(["docker", "compose", "--project-directory", str(proj), "-f", str(proj / "docker-compose.yml"), "down", "-v"], timeout=180)
        shutil.rmtree(tmp, ignore_errors=True)


def port_in_env(proj):
    return int(read_env(proj / ".env")["MONGO_PORT"])


@test("R01", "Ports : port deja occupe + --strict -> echec explicite, aucun conteneur cree", group="ports", needs_mongo=False)
def r01(c):
    def expect(c, proj, name, probe, p, env):
        made = sh(["docker", "ps", "-a", "--filter", f"name=^/{name}$", "-q"]).stdout.strip()
        ok = p.returncode != 0 and "deja attribue" in p.stderr and not made
        return ok, f"code {p.returncode}, message : {p.stderr.strip()[-120:]!r}, conteneur cree : {bool(made)}"
    return portcase(c, True, lambda pr: pr.port, expect)


@test("R02", "Ports : port occupe sans --strict -> prend un port libre, met .env a jour, conteneur healthy", group="ports", needs_mongo=False)
def r02(c):
    def expect(c, proj, name, probe, p, env):
        new = port_in_env(proj)
        pub = sh(["docker", "port", name, "27017/tcp"]).stdout.strip()
        health = sh(["docker", "inspect", "-f", "{{.State.Health.Status}}", name]).stdout.strip()
        try:
            socket.create_connection(("127.0.0.1", new), timeout=5).close()
            conn = True
        except OSError:
            conn = False
        ok = (p.returncode == 0 and new != probe.port and pub == f"127.0.0.1:{new}"
              and health == "healthy" and conn)
        d = f"occupe : {probe.port}, choisi : {new}, publie : {pub!r}, sante : {health}, connexion TCP : {conn}"
        if p.returncode != 0:
            d += "\n" + (p.stdout + p.stderr)[-500:]
        # 2e lancement : son propre conteneur n'est pas un conflit, le port ne change pas
        p2 = sh(["bash", "start.sh"], cwd=proj, timeout=300)
        again = port_in_env(proj)
        ok = ok and p2.returncode == 0 and again == new
        return ok, d + f" ; 2e lancement : code {p2.returncode}, port {again}"
    return portcase(c, False, lambda pr: pr.port, expect)


@test("R03", "Ports : port du vrai conteneur (Docker) demande par un autre projet + --strict -> echec", group="ports", needs_mongo=False)
def r03(c):
    def expect(c, proj, name, probe, p, env):
        return p.returncode != 0 and "deja attribue" in p.stderr, f"code {p.returncode}, message : {p.stderr.strip()[-120:]!r}"
    return portcase(c, True, lambda pr: int(c.port), expect)


# =============================================================================== execution
def environment(c):
    lines = [f"Date           : {datetime.now(timezone.utc):%Y-%m-%d %H:%M:%S} UTC",
             f"Systeme        : {platform.platform()}",
             f"Python         : {platform.python_version()}"]
    try:
        if "microsoft" in Path("/proc/version").read_text().lower():
            lines.append("WSL            : oui")
    except OSError:
        pass
    for label, cmd in (("Docker", ["docker", "--version"]), ("Compose", ["docker", "compose", "version"])):
        try:
            lines.append(f"{label:<14} : {sh(cmd).stdout.strip()}")
        except Exception as e:
            lines.append(f"{label:<14} : indisponible ({e})")
    lines.append(f"Conteneur      : {c.container} (port {c.port})")
    return lines


def selected(tid, only):
    if not only:
        return True
    return any(tid == o or tid.startswith(o) for o in only)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--persistence", action="store_true")
    ap.add_argument("--ports", action="store_true")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--only", help="identifiants separes par des virgules (prefixes acceptes)")
    ap.add_argument("--queries-dir", help="dossier contenant vos requetes q1*.js, q2*.js, q3*.js, q4*.js")
    ap.add_argument("--env", default=str(ROOT / ".env"))
    args = ap.parse_args()
    if not Path(args.env).exists():
        sys.exit(f"{args.env} introuvable : copiez .env.example vers .env et lancez start.sh d'abord.")
    only = [x.strip() for x in args.only.split(",")] if args.only else None
    groups = {"base"} | ({"persistence"} if args.persistence or args.all else set()) | ({"ports"} if args.ports or args.all else set())
    c = Ctx(args, read_env(args.env))

    out = []

    def say(s=""):
        print(s, flush=True)
        out.append(s)
    say("=" * 78)
    for l in environment(c):
        say(l)
    say("=" * 78)

    results, mongo_ok = [], True
    # ordre : base (sans Z01), persistance, Z01 (nettoyage), ports
    sel = [t for t in REGISTRY if t[2] in groups]
    order = ([t for t in sel if t[2] == "base" and t[0] != "Z01"] + [t for t in sel if t[2] == "persistence"]
             + [t for t in sel if t[0] == "Z01"] + [t for t in sel if t[2] == "ports"])
    for tid, desc, group, needs_mongo, fn in order:
        if not selected(tid, only):
            continue
        if needs_mongo and not mongo_ok:
            results.append((tid, "SKIP", "conteneur indisponible (voir I01)"))
            say(f"[SKIP] {tid:<22} {desc}")
            continue
        t0 = time.time()
        try:
            r = fn(c)
            status, detail = ("PASS" if r[0] is True else "SKIP" if r[0] == "SKIP" else "FAIL"), r[1]
        except MongoError as e:
            status, detail = "ERREUR", str(e)
        except Exception:
            status, detail = "ERREUR", traceback.format_exc(limit=4)
        if tid == "I01" and status != "PASS":
            mongo_ok = False
        results.append((tid, status, detail))
        say(f"[{status}] {tid:<22} {desc}   ({time.time() - t0:.1f}s)")
        if status != "PASS" or (args.only and only):
            say("         " + str(detail).replace("\n", "\n         "))
        else:
            say("         " + str(detail).split("\n")[0][:200])
    n = {k: sum(1 for r in results if r[1] == k) for k in ("PASS", "FAIL", "ERREUR", "SKIP")}
    say("=" * 78)
    say(f"RESULTAT : {n['PASS']} reussis, {n['FAIL']} echecs, {n['ERREUR']} erreurs, {n['SKIP']} ignores sur {len(results)}")
    try:
        info = c.cache.get("info")
        if info:
            say(f"Serveur MongoDB {info['version']}")
    except Exception:
        pass
    say("=" * 78)
    (TESTS_DIR / "last_report.txt").write_text("\n".join(out) + "\n", encoding="utf-8")
    sys.exit(0 if n["FAIL"] == 0 and n["ERREUR"] == 0 else 1)


if __name__ == "__main__":
    main()
