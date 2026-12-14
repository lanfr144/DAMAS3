# DocumentDB : fermes, animaux, santé et alimentation dans MongoDB

> Projet du dépôt [DAMAS3](../README.md), dossier `DocumentDB/`.

Base de données **MongoDB** (document) lancée dans **Docker**, avec des données fictives mais réalistes :
10 fermes, 950 animaux répartis en 8 variétés, leur poids selon l'âge, leur régime alimentaire, leurs
vaccinations et leurs traitements. Projet d'exercice (cours DAMAS3) pour écrire des requêtes sur des
documents imbriqués, des jointures (`$lookup`) et des dates.

Exemples de questions auxquelles la base doit permettre de répondre :

- Quels animaux doivent encore être vaccinés, dans quelle ferme, et à quelle date ?
- Quels animaux ne peuvent pas aller à l'abattoir, de quelle ferme, définitivement ou jusqu'à une date donnée ?
- Quel cheptel n'a jamais mangé tel aliment ? Quels bovins ont été nourris exclusivement de foin ?

Vocabulaire : un **cheptel** est une variété d'animaux dans une ferme (par exemple les bovins de la ferme 3).

## Démarrage rapide

Prérequis : [Docker](https://docs.docker.com/get-docker/) avec Compose v2 (`docker compose`).

```bash
cp .env.example .env        # puis éditer .env : définir MONGO_ROOT_PASSWORD (et MONGO_PORT si besoin)
./start.sh                  # Linux, macOS, WSL, Git Bash
.\start.ps1                 # PowerShell (Windows ; non testé, Docker est utilisé ici via WSL)
```

- `start.sh` doit être exécutable : `git update-index --chmod=+x start.sh` (une fois, depuis Windows), ou `chmod +x start.sh`.
- Si PowerShell refuse le script (« l'exécution de scripts est désactivée ») :
  `powershell -ExecutionPolicy Bypass -File .\start.ps1`

Le script vérifie que le port est libre (sinon il prend le suivant et met `.env` à jour ; `--strict` /
`-Strict` le fait échouer à la place), démarre le conteneur et attend qu'il soit `healthy`. Il affiche l'URI de connexion.

```bash
docker exec -it farms-mongo mongosh -u admin --authenticationDatabase admin farms
```

| Fichier | Rôle |
|---|---|
| `.env.example` | Modèle de configuration (port, nom du conteneur, base, identifiants). **Copiez-le en `.env`.** |
| `docker-compose.yml` | Service MongoDB, health check, volumes persistants, scripts d'initialisation |
| `start.sh`, `start.ps1` | Démarrage avec contrôle du port (bash / PowerShell) |

### Persistance

Les données sont dans deux volumes nommés Docker (`<CONTAINER_NAME>_data` et `_config`) : elles survivent à
`docker compose stop`, `down` et aux redémarrages. Le schéma et le jeu de données ne sont chargés qu'au **premier**
démarrage (volume vide). Pour tout réinitialiser : `docker compose down -v`, puis relancer `start`.

### Health check

Le conteneur est `healthy` quand le serveur répond, que l'authentification fonctionne **et** que la collection
`farms` contient des documents (un simple `ping` répondrait déjà pendant l'initialisation).

## Modèle de données

| Collection | Contenu | Source |
|---|---|---|
| `farms` | 10 fermes, avec leurs animaux imbriqués | généré |
| `weight_curves` | poids selon l'âge, par variété | `sources/poids_age.csv` |
| `health_catalog` | vaccins (`VAC001`…) et traitements (`MED001`…), âge prévu, délai avant abattage | `sources/vaccins.csv` |
| `feed_catalog` | aliments (`ALI001`…) par tranche d'âge | `sources/nourriture.csv` |

Les tableaux Excel sont chargés **comme documents**, pas comme fichiers binaires : on peut ainsi les joindre
aux fermes avec `$lookup` via les codes à 6 caractères.

```jsonc
{
  "_id": "farm4",
  "name": "Hof Eifelblick",
  "location": { "country": "DE", "region": "Eifel" },
  "animals": [{
    "tagId": "AN-320",                       // unique sur toute la base (3 chiffres : 999 animaux max)
    "species": "bovins",
    "birthDate": "2023-04-15",               // chaîne YYYY-MM-DD
    "weightKg": 939.2,
    "diet": [                                // tout ce que l'animal a déjà mangé, même une seule fois
      { "code": "ALI001", "description": "Lait maternel (colostrum puis lait)" },
      { "code": "ALI002", "description": "Aliment démarreur veau (granulés)" }
      // ...
    ],
    "medical": {
      "medical_events": [                    // traitements : code MED###, délai d'abattage dans health_catalog
        { "code": "MED001", "description": "Antibiotique tétracycline (traitement curatif)",
          "date": ISODate("2026-10-15T14:15:00Z"), "vet": "dr.roche@veto-eifel.example" }
      ],
      "vaccinations": [                      // vaccins effectués : code VAC###
        { "code": "VAC001", "product": ["Rota", "Corona", "E.coli"],
          "description": "Vaccin diarrhées néonatales (Rota/Corona/E.coli)",
          "date": ISODate("2023-05-09T12:40:00Z"), "vet": "dr.schmit@veto-eifel.example" }
        // ...
      ]
    }
  }]
}
```

Le schéma de validation (`$jsonSchema`, `additionalProperties: false`) est dans `init/01-schema.js`. Une vaccination
« à faire » n'est **pas** stockée : elle se déduit du catalogue (âge prévu + `birthDate`) moins les vaccinations déjà faites.
Les adresses des vétérinaires sont fictives (domaine réservé `.example`).

## Règles de génération des données

`generate_seed.py` lit les trois CSV de `sources/` et produit un jeu de données reproductible (graine `2026`).
La **date du jour est fixée au 18 décembre 2026**.

- 10 fermes ; 3 à 7 variétés par ferme (5 en moyenne) ; 5 à 25 animaux par variété ; **950 animaux au total**
  (`AN-001` à `AN-950`).
- Variétés : bovins, ovins, caprins, porcins, cervidés, bisons, autruche, chevaline.
- **Poids** : règle de trois entre les deux valeurs de `poids_age.csv` qui encadrent l'âge (365,25 jours par an).
- **Mâle reproducteur** : par ferme et par variété, un seul animal a un âge situé dans le dernier intervalle de
  poids (bovins : 3 à 7 ans) ; tous les autres sont plus jeunes (les animaux sont envoyés à l'abattoir avant).
- **Autruche** : un âge négatif est un œuf, de poids constant ; `birthDate` est la date d'éclosion prévue.
- **Vaccins** : un vaccin dont l'échéance (`birthDate` + âge du catalogue) est passée est enregistré dans 92 % des cas ;
  les autres sont « en retard ».
- **Traitements** (lignes `*` de `vaccins.csv`) : appliqués à 30 % des animaux ayant atteint l'âge, avec un minimum
  garanti d'animaux actuellement inaptes à l'abattage (temporairement ou à vie).
- **Alimentation** : tous les aliments dont l'âge de début est atteint, sauf pour les cheptels « au foin ».
  Environ 30 % des cheptels de bovins, ovins, caprins, cervidés, bisons et chevaline
  sont nourris **au foin seulement** : leur régime se réduit au **lait maternel** puis au foin. Les autres reçoivent
  tout le catalogue. Le lait maternel figure dans le régime de tous les animaux sauf l'autruche (contrôlé à la
  génération). Le régime d'un cheptel n'est pas un champ : il se déduit du contenu de `diet`.

### Sources : Excel → CSV → données

Les **CSV de `sources/` sont la référence versionnée** (lisibles dans un `diff` git, contrairement aux `.xlsx`, qui sont
ignorés par `.gitignore`). Pour modifier un tableau : éditez le `.xlsx` dans Excel, enregistrez, puis :

```bash
pip install openpyxl               # une seule fois, uniquement pour cette étape
python tools/xlsx_to_csv.py        # xlsx -> sources/*.csv (valeurs affichées par Excel)
```

Vous pouvez aussi éditer directement les CSV (UTF-8, séparateur `,`, point décimal ; l'export « CSV » français d'Excel
avec `;` et virgule décimale est accepté).

### Régénérer

Python 3.9+, aucune dépendance :

```bash
python generate_seed.py            # réécrit data/*.json et init/02-seed.js
python generate_seed.py --seed 7   # autre tirage
docker compose down -v && ./start.sh   # recharger la base avec le nouveau jeu de données
```

Le script contrôle avant d'écrire : schéma, effectifs, poids recalculés, unicité des `tagId`, un seul reproducteur par
variété et par ferme, cohérence des codes, minimums d'animaux inaptes.

## Dates

Les dates des événements et vaccinations sont des **dates BSON** (UTC) ; `birthDate` reste une chaîne `YYYY-MM-DD`.
Pour convertir dans les deux sens (Excel, CSV, requêtes `mongosh`), voir **[docs/DATES.md](docs/DATES.md)**
et le script `tools/convert_dates.py`.

## Arborescence

```
.
├── docker-compose.yml        ├── data/                 jeu de données en JSON étendu (lisible, importable)
├── start.sh / start.ps1      ├── init/01-schema.js     collections, validateurs, index
├── .env.example              ├── init/02-seed.js       insertion (généré)
├── generate_seed.py          ├── tools/convert_dates.py, tools/xlsx_to_csv.py
├── sources/*.csv             ├── docs/DATES.md, docs/questions_requetes.md   questions de l'énoncé : requêtes et réponses
│                             ├── queries/questions_prof.js                   les mêmes requêtes, exécutables
│                             ├── tests/   tests d'intégration (run_tests.py, queries/, js/)
│   poids_age, vaccins,       ├── schemas.txt, what_will_be_needed.txt   énoncé
│   nourriture                └── *.xlsx   copies de travail Excel (non versionnées)
```

## Questions de l'énoncé

[docs/questions_requetes.md](docs/questions_requetes.md) donne, pour chacune des 21 questions, la requête `mongosh` et sa réponse sur
les données de ce dépôt ; [queries/questions_prof.js](queries/questions_prof.js) les exécute toutes d'un coup.

## Tests

Les tests vérifient **le conteneur réel** : état, port, volumes, authentification, contenu, validateurs, règles
métier et les quatre cas d'usage. Python 3.9+ (bibliothèque standard), Docker, conteneur déjà démarré avec `start.sh`.

```bash
python3 tests/run_tests.py                 # base : infrastructure, contenu, validateurs, requêtes (≈ 60 contrôles)
python3 tests/run_tests.py --persistence   # + docker compose down puis up : les données doivent survivre
python3 tests/run_tests.py --ports         # + port occupé / port libre suivant (sur une copie jetable du projet)
python3 tests/run_tests.py --all           # tout
python3 tests/run_tests.py --only Q1,N04   # seulement certains identifiants (préfixes acceptés)
```

| Groupe | Contrôles |
|---|---|
| `I01–I05` | conteneur `healthy` ; port publié = `MONGO_PORT` et lié à `127.0.0.1` ; volumes nommés sur `/data/db` ; message `Seed OK` ; accès sans mot de passe refusé |
| `D01–D04` | effectifs ; validateurs `$jsonSchema` installés ; index (dont `tagId` unique) ; contenu de la base identique à `data/*.json` |
| `N01–N09` | règles métier relues dans la base (tags, 3–7 variétés, 5–25 animaux, poids, un reproducteur par cheptel, œufs, lait maternel, foin, vaccins, traitements, vétérinaires) |
| `V:*` | 32 documents valides/invalides soumis aux validateurs (dans des collections temporaires `zz_*`) |
| `Q1–Q4` | vaccins à faire, inaptes à l'abattage (3 dates), cheptel n'ayant jamais mangé un aliment, élevage exclusivement au foin |
| `QP` | les 21 questions de l'énoncé (`queries/questions_prof.js`) et l'index `ux_animal_tag` |
| `P01`, `R01–R03` | persistance après `down`/`up` ; port déjà attribué (`--strict`), port libre suivant |

Les valeurs attendues sont calculées **en Python** (`tests/expected.py`) à partir de `data/*.json`, jamais par MongoDB.
Le mot de passe n'est jamais lu : `mongosh` s'exécute dans le conteneur avec ses propres variables d'environnement.
Le rapport est aussi écrit dans `tests/last_report.txt` (non versionné). Code de sortie ≠ 0 si un test échoue.

`tests/queries/` contient des requêtes de référence pour les cas d'usage (**solutions de l'exercice**).
Pour tester les vôtres, mettez `q1*.js` … `q4*.js` dans un dossier et lancez `--queries-dir MON_DOSSIER` ;
chaque script doit afficher `print('RESULT:' + JSON.stringify(...))` au format des références ; `q2` reçoit une constante `AT` (Date).

## Sécurité

- `.env` est dans `.gitignore` : **ne le commitez jamais**. Seul `.env.example` (sans secret) est versionné.
- Le port est publié uniquement sur `127.0.0.1`.
- Si le dossier est synchronisé (OneDrive, Dropbox…), `.env` l'est aussi : `.gitignore` n'empêche pas cela.
- `.gitattributes` impose des fins de ligne LF (jamais CRLF), nécessaires aux scripts `.sh` et aux fichiers montés dans le conteneur.

## Limites

Données entièrement fictives. Le choix « un seul animal par variété et par ferme dans le dernier intervalle d'âge »
fait que les femelles adultes n'existent pas dans le jeu de données (hors mâle reproducteur). Les éléments `product`
des vaccins sont déduits automatiquement des libellés de `vaccins.csv`.

## Licence

[MIT](../LICENSE) : réutilisation libre, y compris commerciale, à condition de conserver la mention de copyright.
Projet d'étude, fourni sans garantie. Toutes les données sont fictives.

L'énoncé de l'exercice (`schemas.txt`, `what_will_be_needed.txt`) et les classeurs Excel d'origine proviennent du cours :
vérifiez que vous avez le droit de les publier avant de les ajouter au dépôt public.
