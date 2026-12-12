# Conversion des dates : `YYYY-MM-DD` ↔ date BSON

## Ce qui est stocké où

| Champ | Type dans la base | Exemple |
|---|---|---|
| `animals[].birthDate` | **chaîne** `YYYY-MM-DD` | `"2024-04-12"` |
| `medical_events[].date`, `vaccinations[].date` | **date BSON** (UTC) | `ISODate("2026-03-05T09:30:00Z")` |

Une date BSON est un entier de **millisecondes depuis le 1ᵉʳ janvier 1970 00:00:00 UTC**. Elle n'a pas de fuseau :
tout est en UTC, et c'est à l'affichage qu'on choisit le fuseau (le jour peut changer autour de minuit :
`23:30Z` le 5 mars est déjà le 6 mars à Luxembourg).

Le plus simple pour ne rien casser : **tout est en UTC, au format `YYYY-MM-DDTHH:MM:SSZ`**, dans Excel comme dans les CSV.

---

## 1. Le script `tools/convert_dates.py`

Python 3.9+, sans dépendance. (`--tz` sous Windows demande `pip install tzdata`.)

```bash
# texte -> BSON    (formats : z (défaut), ejson, isodate, ms)
python tools/convert_dates.py iso2bson 2026-12-18                       # 2026-12-18T00:00:00Z
python tools/convert_dates.py iso2bson "2026-12-18 14:30" --tz Europe/Luxembourg --format isodate
python tools/convert_dates.py iso2bson 18/12/2026 --format ms           # 1797552000000

# BSON -> YYYY-MM-DD   (accepte {"$date":"..."}, ISODate("..."), millisecondes, ISO avec Z)
python tools/convert_dates.py bson2iso '{"$date":"2026-03-05T23:30:00Z"}'                      # 2026-03-05
python tools/convert_dates.py bson2iso '{"$date":"2026-03-05T23:30:00Z"}' --tz Europe/Luxembourg  # 2026-03-06

# fichier CSV (séparateur détecté : , ; ou tabulation ; UTF-8 avec ou sans BOM)
python tools/convert_dates.py csv in.csv out.csv --cols date --to bson --typed-header
python tools/convert_dates.py csv in.csv out.csv --cols date --to iso
```

Entrées reconnues : `YYYY-MM-DD`, `YYYY-MM-DDTHH:MM:SS[.mmm][Z|+hh:mm]`, `JJ/MM/AAAA[ HH:MM[:SS]]` (export
français d'Excel), `JJ.MM.AAAA`, `{"$date":"…"}`, `ISODate("…")`, entier (millisecondes). Une valeur illisible
arrête le script en indiquant la ligne. Une cellule vide reste vide.

Les dates sans fuseau (`2026-12-18`, `18/12/2026`) sont lues en UTC, sauf si vous passez `--tz`.

## 2. Excel

Les formules sont données en **anglais** (séparateur `,`) et en **français** (séparateur `;`).
Supposons la cellule `A2` ; copiez la formule vers le bas.

| But | Excel EN | Excel FR |
|---|---|---|
| Date Excel → texte `YYYY-MM-DD` | `=TEXT(A2,"yyyy-mm-dd")` | `=TEXTE(A2;"aaaa-mm-jj")` |
| Texte `YYYY-MM-DD` → date Excel | `=DATE(LEFT(A2,4),MID(A2,6,2),RIGHT(A2,2))` | `=DATE(GAUCHE(A2;4);STXT(A2;6;2);DROITE(A2;2))` |
| Date-heure Excel → texte UTC `…Z` | `=TEXT(A2,"yyyy-mm-dd")&"T"&TEXT(A2,"hh:mm:ss")&"Z"` | `=TEXTE(A2;"aaaa-mm-jj")&"T"&TEXTE(A2;"hh:mm:ss")&"Z"` |
| Texte UTC `…Z` → date-heure Excel | `=DATE(LEFT(A2,4),MID(A2,6,2),MID(A2,9,2))+TIME(MID(A2,12,2),MID(A2,15,2),MID(A2,18,2))` | `=DATE(GAUCHE(A2;4);STXT(A2;6;2);STXT(A2;9;2))+TEMPS(STXT(A2;12;2);STXT(A2;15;2);STXT(A2;18;2))` |
| Date-heure Excel → JSON étendu | `="{""$date"":"""&TEXT(A2,"yyyy-mm-dd")&"T"&TEXT(A2,"hh:mm:ss")&"Z""}"` | `="{""$date"":"""&TEXTE(A2;"aaaa-mm-jj")&"T"&TEXTE(A2;"hh:mm:ss")&"Z""}"` |
| Date-heure Excel → millisecondes BSON | `=ROUND((A2-DATE(1970,1,1))*86400000,0)` | `=ARRONDI((A2-DATE(1970;1;1))*86400000;0)` |
| Millisecondes BSON → date-heure Excel | `=DATE(1970,1,1)+A2/86400000` | `=DATE(1970;1;1)+A2/86400000` |

Après une formule « → date Excel », appliquez à la colonne un format de date (`yyyy-mm-dd hh:mm:ss`).

À savoir :
- Excel ne connaît **pas les fuseaux**. Si vos heures sont locales (Luxembourg), retirez le décalage avant de
  produire un `…Z` : `=A2-TIME(1,0,0)` en hiver, `=A2-TIME(2,0,0)` en été (`TEMPS(1;0;0)` en FR).
- Les millisecondes ont 13 chiffres : formatez la colonne en nombre `0`, sinon Excel affiche `1,7976E+12`.
- Avant d'enregistrer un CSV, **transformez les dates en texte** (lignes 1 et 3 du tableau) : sinon Excel les
  réécrit au format de votre région (`18/12/2026`), que `mongoimport` ne comprend pas. Choisissez
  « CSV UTF-8 » ; en version française le séparateur est `;`.

> Les formules en anglais ont été vérifiées avec LibreOffice ; la version française est la traduction des noms de
> fonctions et des codes de format d'Excel (`aaaa`, `jj`), à essayer sur une cellule avant de l'étendre.

## 3. Import d'un CSV avec `mongoimport`

Colonnes de dates en `YYYY-MM-DDTHH:MM:SSZ` (sortie du script ou des formules ci-dessus) et type déclaré dans
l'en-tête, avec `--columnsHaveTypes` :

```bash
python tools/convert_dates.py csv vaccinations.csv vaccinations_typed.csv --cols date --to bson --typed-header --out-delimiter ","
# en-tête obtenu :  tagId,date.date_go(2006-01-02T15:04:05Z),...

mongoimport --uri "mongodb://admin@localhost:27017/farms?authSource=admin" \
  --collection mon_import --type csv --headerline --columnsHaveTypes \
  --file vaccinations_typed.csv
```

- `date_go(…)` utilise la notation de dates de Go : la date de référence est toujours `2006-01-02 15:04:05`.
  Pour une date seule, `date_go(2006-01-02)`.
- `--uri` sans mot de passe : `mongoimport` le demande. Évitez de l'écrire dans la commande (historique du shell).
- `mongoimport --type csv` n'accepte que la **virgule** (tabulation : `--type tsv`). Pour un CSV français en `;`,
  ajoutez `--out-delimiter ","` au script (le séparateur d'entrée est détecté tout seul).
- `--parseGrace stop|skipRow|skipField|autoCast` règle le comportement quand une valeur n'a pas le bon type.
- En JSON : `--format ejson` produit `{"$date":"…"}`, importable avec `--type json`.

## 4. Dans les requêtes (mongosh)

**Écrire une date**

```javascript
ISODate("2026-12-18")                      // 2026-12-18T00:00:00Z
ISODate("2026-12-18T14:30:00Z")
new Date("2026-12-18T14:30:00Z")           // équivalent
// Piège : new Date(2026, 11, 18) est en heure LOCALE et les mois commencent à 0.
```

**Filtrer sur un champ date BSON** : comparez avec une `Date`, jamais avec une chaîne
(`{ date: { $gte: "2026-01-01" } }` ne renvoie rien : les types ne se comparent pas).

```javascript
{ "animals.medical.vaccinations.date": { $gte: ISODate("2026-01-01"), $lt: ISODate("2027-01-01") } }
```

**Filtrer sur `birthDate`** (chaîne `YYYY-MM-DD`) : le tri alphabétique suit l'ordre des dates, donc on compare
directement à une chaîne, sans conversion :

```javascript
{ "animals.birthDate": { $gte: "2025-01-01", $lt: "2026-01-01" } }
```

**Convertir dans un pipeline d'agrégation**

| Conversion | Expression |
|---|---|
| chaîne → date | `{ $dateFromString: { dateString: "$birthDate", format: "%Y-%m-%d" } }` ou `{ $toDate: "$birthDate" }` |
| date → chaîne `YYYY-MM-DD` (UTC) | `{ $dateToString: { date: "$date", format: "%Y-%m-%d" } }` |
| date → chaîne, jour **à Luxembourg** | `{ $dateToString: { date: "$date", format: "%Y-%m-%d", timezone: "Europe/Luxembourg" } }` |
| date → chaîne ISO UTC | `{ $dateToString: { date: "$date", format: "%Y-%m-%dT%H:%M:%SZ" } }` |
| date → millisecondes | `{ $toLong: "$date" }` |
| millisecondes → date | `{ $toDate: <nombre> }` |
| ajouter / retrancher | `{ $dateAdd: { startDate: <date>, unit: "day", amount: 30 } }` (`$dateSubtract` idem) |
| écart entre deux dates | `{ $dateDiff: { startDate: <date>, endDate: <date>, unit: "day" } }` |
| extraire une partie | `{ $year: <date> }`, `{ $month: <date> }`, `{ $dayOfMonth: <date> }` |

- `amount` de `$dateAdd` doit être un **entier** : arrondissez un calcul fractionnaire (`{ $round: [ <expr>, 0 ] }`).
- `$dateFromString` accepte `onError` et `onNull` pour tolérer une valeur invalide au lieu de faire échouer la requête.
- Dans l'agrégation, `$dateToString` / `$dateFromString` prennent `timezone` ; hors agrégation, seul l'UTC existe.

**Côté JavaScript / Python (résultats de requêtes)**

```javascript
// mongosh / Node : date BSON -> YYYY-MM-DD (UTC)
doc.date.toISOString().slice(0, 10)
// -> millisecondes
doc.date.getTime()
```

```python
# pymongo : les dates reviennent en datetime ; un datetime « naïf » est considéré UTC à l'écriture
from datetime import datetime, timezone
d = datetime(2026, 12, 18, 14, 30, tzinfo=timezone.utc)
d.strftime("%Y-%m-%d")                      # '2026-12-18'
datetime.strptime("2026-12-18", "%Y-%m-%d").replace(tzinfo=timezone.utc)   # texte -> datetime
```
