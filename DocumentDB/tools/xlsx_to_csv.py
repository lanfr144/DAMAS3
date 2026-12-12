#!/usr/bin/env python3
"""Exporte poids_age.xlsx, vaccins.xlsx et nourriture.xlsx en CSV dans sources/ (versionnables avec git).

CSV produits : UTF-8 sans BOM, separateur ',', point decimal, fins de ligne LF, lignes vides supprimees.
Ce sont les valeurs affichees par Excel (resultats des formules) qui sont exportees.

Usage : python tools/xlsx_to_csv.py [--src dossier_des_xlsx] [--out sources]
Necessite : pip install openpyxl
"""
import argparse
import csv
import sys
from pathlib import Path

import openpyxl

NAMES = ["poids_age", "vaccins", "nourriture"]


def fmt(v):
    if v is None:
        return ""
    if isinstance(v, float):
        return str(int(v)) if v.is_integer() else repr(round(v, 10))   # 8.3000000000000004E-2 -> 0.083
    return str(v)


def export(xlsx, dst):
    wf = openpyxl.load_workbook(xlsx).active                    # formules
    wv = openpyxl.load_workbook(xlsx, data_only=True).active    # valeurs en cache
    rows = []
    for rf, rv in zip(wf.iter_rows(), wv.iter_rows()):
        vals = []
        for cf, cv in zip(rf, rv):
            if isinstance(cf.value, str) and cf.value.startswith("=") and cv.value is None:
                sys.exit(f"{xlsx.name} {cf.coordinate} : formule sans valeur en cache. "
                         "Ouvrez le fichier dans Excel, enregistrez-le, puis relancez.")
            vals.append(fmt(cv.value))
        if any(vals):
            rows.append(vals)
    width = max(max((i for i, v in enumerate(r) if v != ""), default=-1) for r in rows) + 1
    with open(dst, "w", newline="", encoding="utf-8") as f:
        csv.writer(f, lineterminator="\n").writerows(r[:width] for r in rows)
    return len(rows)


def main():
    here = Path(__file__).resolve().parent.parent
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--src", default=str(here), help="dossier des fichiers .xlsx")
    ap.add_argument("--out", default=str(here / "sources"), help="dossier de sortie des CSV")
    a = ap.parse_args()
    out = Path(a.out); out.mkdir(parents=True, exist_ok=True)
    for n in NAMES:
        src = Path(a.src) / f"{n}.xlsx"
        if not src.exists():
            sys.exit(f"Fichier introuvable : {src}")
        print(f"{src.name} -> {out / (n + '.csv')} ({export(src, out / (n + '.csv'))} lignes)")


if __name__ == "__main__":
    main()
