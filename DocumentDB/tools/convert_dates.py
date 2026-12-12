#!/usr/bin/env python3
"""Convertisseur de dates : texte YYYY-MM-DD  <->  date BSON de MongoDB.

Une date BSON est un entier de millisecondes depuis 1970-01-01 00:00:00 UTC (toujours en UTC).
Formats de sortie du sens "bson" :
  z        2026-12-18T00:00:00Z                 (ISO-8601 UTC, pour mongoimport --columnsHaveTypes)
  ejson    {"$date":"2026-12-18T00:00:00Z"}     (JSON etendu, pour mongoimport --type json)
  isodate  ISODate("2026-12-18T00:00:00Z")      (a coller dans mongosh)
  ms       1797552000000                        (millisecondes depuis 1970)

Formats d'entree reconnus : YYYY-MM-DD, YYYY-MM-DDTHH:MM:SS[.mmm][Z|+hh:mm], JJ/MM/AAAA[ HH:MM[:SS]],
JJ.MM.AAAA, {"$date":"..."}, ISODate("..."), entier = millisecondes.

Exemples :
  python convert_dates.py iso2bson 2026-12-18
  python convert_dates.py iso2bson "2026-12-18 14:30" --tz Europe/Luxembourg --format isodate
  python convert_dates.py bson2iso '{"$date":"2026-03-05T23:30:00Z"}' --tz Europe/Luxembourg
  python convert_dates.py csv in.csv out.csv --cols date,birthDate --to bson --typed-header
  python convert_dates.py csv in.csv out.csv --cols date --to iso

Sous Windows, --tz demande le paquet tzdata :  pip install tzdata
"""
import argparse
import csv
import json
import re
import sys
from datetime import datetime, timedelta, timezone

EPOCH = datetime(1970, 1, 1, tzinfo=timezone.utc)
MONGOIMPORT_TYPE = "date_go(2006-01-02T15:04:05Z)"       # a ajouter a l'en-tete CSV


def get_tz(name):
    if not name or name.upper() == "UTC":
        return timezone.utc
    from zoneinfo import ZoneInfo
    return ZoneInfo(name)


def parse_any(value, tz=timezone.utc):
    """Texte quelconque -> datetime UTC (ou None si vide). `tz` s'applique aux dates sans fuseau."""
    v = str(value).strip().strip("﻿")
    if not v:
        return None
    m = re.fullmatch(r'ISODate\(\s*["\'](.+?)["\']\s*\)', v)
    if m:
        v = m.group(1)
    if v.startswith("{"):                                   # JSON etendu
        d = json.loads(v)["$date"]
        v = str(d["$numberLong"]) if isinstance(d, dict) else str(d)
    if re.fullmatch(r"-?\d{9,}", v):                        # millisecondes depuis 1970
        return EPOCH + timedelta(milliseconds=int(v))
    m = re.fullmatch(r"(\d{1,2})[/.](\d{1,2})[/.](\d{4})(?:[ T](\d{1,2}):(\d{2})(?::(\d{2}))?)?", v)
    if m:                                                   # JJ/MM/AAAA (format francais d'Excel)
        dd, mm, yy, hh, mi, ss = m.groups()
        dt = datetime(int(yy), int(mm), int(dd), int(hh or 0), int(mi or 0), int(ss or 0))
    else:
        s = v.replace(" ", "T", 1) if re.match(r"\d{4}-\d{2}-\d{2} \d", v) else v
        s = s[:-1] + "+00:00" if s.endswith(("Z", "z")) else s
        dt = datetime.fromisoformat(s)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=tz)
    return dt.astimezone(timezone.utc)


def fmt_bson(dt, fmt):
    z = dt.strftime("%Y-%m-%dT%H:%M:%SZ")
    if dt.microsecond:
        z = dt.strftime("%Y-%m-%dT%H:%M:%S.") + f"{dt.microsecond // 1000:03d}Z"
    return {"z": z,
            "ejson": '{"$date":"%s"}' % z,
            "isodate": 'ISODate("%s")' % z,
            "ms": str(round((dt - EPOCH).total_seconds() * 1000))}[fmt]


def fmt_iso_day(dt, tz):
    return dt.astimezone(tz).strftime("%Y-%m-%d")


def convert_csv(args):
    tz = get_tz(args.tz)
    cols = [c.strip() for c in args.cols.split(",")]
    with open(args.src, newline="", encoding="utf-8-sig") as f:
        head = f.readline(); f.seek(0)
        delim = args.delimiter or max(",;\t", key=head.count)
        rd = csv.reader(f, delimiter=delim)
        header = next(rd)
        idx = []
        for c in cols:
            if c not in header:
                sys.exit(f"Colonne absente de l'en-tete : {c} (colonnes : {header})")
            idx.append(header.index(c))
        rows = []
        for n, row in enumerate(rd, 2):
            for i in idx:
                try:
                    dt = parse_any(row[i], tz)
                except Exception as e:                      # date illisible : on s'arrete avec la ligne
                    sys.exit(f"Ligne {n}, colonne {header[i]} : valeur illisible {row[i]!r} ({e})")
                row[i] = "" if dt is None else (fmt_bson(dt, args.format) if args.to == "bson"
                                                else fmt_iso_day(dt, tz))
            rows.append(row)
    if args.typed_header:
        if not (args.to == "bson" and args.format == "z"):
            sys.exit("--typed-header n'a de sens qu'avec --to bson --format z")
        for i in idx:
            header[i] = f"{header[i]}.{MONGOIMPORT_TYPE}"
    with open(args.dst, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, delimiter=args.out_delimiter or delim, lineterminator="\n")
        w.writerow(header); w.writerows(rows)
    print(f"{len(rows)} lignes converties -> {args.dst}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("iso2bson", help="texte -> date BSON")
    p.add_argument("value"); p.add_argument("--format", choices=["z", "ejson", "isodate", "ms"], default="z")
    p.add_argument("--tz", help="fuseau des dates sans fuseau (defaut UTC), ex. Europe/Luxembourg")
    p = sub.add_parser("bson2iso", help="date BSON -> YYYY-MM-DD")
    p.add_argument("value")
    p.add_argument("--tz", help="fuseau d'affichage du jour (defaut UTC), ex. Europe/Luxembourg")
    p = sub.add_parser("csv", help="convertit des colonnes d'un fichier CSV")
    p.add_argument("src"); p.add_argument("dst")
    p.add_argument("--cols", required=True, help="colonnes a convertir, separees par des virgules")
    p.add_argument("--to", choices=["bson", "iso"], required=True)
    p.add_argument("--format", choices=["z", "ejson", "isodate", "ms"], default="z")
    p.add_argument("--typed-header", action="store_true",
                   help="ajoute .date_go(2006-01-02T15:04:05Z) aux colonnes pour mongoimport --columnsHaveTypes")
    p.add_argument("--delimiter", help="separateur du fichier lu (defaut : detecte parmi , ; tabulation)")
    p.add_argument("--out-delimiter", help="separateur du fichier ecrit (defaut : le meme) ; mongoimport veut ','")
    p.add_argument("--tz", help="fuseau des dates sans fuseau / du jour affiche (defaut UTC)")
    a = ap.parse_args()
    if a.cmd == "csv":
        return convert_csv(a)
    tz = get_tz(a.tz)
    dt = parse_any(a.value, tz)
    if dt is None:
        sys.exit("Valeur vide")
    print(fmt_bson(dt, a.format) if a.cmd == "iso2bson" else fmt_iso_day(dt, tz))


if __name__ == "__main__":
    main()
