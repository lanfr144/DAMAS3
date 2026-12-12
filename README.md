# DAMAS3 : bases de données avancées

Travaux du semestre 3 (cours **DAMAS3**, Lycée des Arts et Métiers, Luxembourg) de François Lange
([@lanfr144](https://github.com/lanfr144)). Chaque dossier est un projet autonome, prêt à lancer avec Docker.

| Dossier | Sujet | Technologie | Licence |
|---|---|---|---|
| [`graphDB/`](graphDB/) | Les Grands Prix de Formule 1 depuis 1950 en base **graphe** (ancien dépôt `f1-graph`), requêtes Cypher, interface web | Neo4j, Python, Streamlit | GPL-3.0-or-later (code), CC BY-SA 4.0 (docs), CC BY-NC-SA 4.0 (données) : voir [graphDB/README.md](graphDB/README.md#licences) |
| [`DocumentDB/`](DocumentDB/) | 10 fermes, 950 animaux, vaccins, régimes : base **documentaire** avec validateurs et suite de tests | MongoDB 8, Python | MIT |
| [`timesDB/`](timesDB/) | Télémétrie de capteurs en base de **séries temporelles** : 15 exercices SQL, plans d'exécution | TimescaleDB (PostgreSQL 18), pgAdmin | MIT |
| [`gitDB/`](gitDB/) | **Git comme base d'objets** : blobs, arbres, commits, packs, atteignabilité | Git | MIT |

Les quatre projets suivent le même principe : un énoncé, un environnement reproductible, des requêtes ou
commandes versionnées, et la preuve de leur exécution.

## Démarrage

Docker avec Compose v2 et un shell Linux (WSL 2 sous Windows) suffisent. Dans chaque dossier, lisez le
`README.md` du projet ; en résumé :

```bash
git clone https://github.com/lanfr144/DAMAS3.git
cd DAMAS3/DocumentDB      # ou graphDB, timesDB
cp .env.example .env      # puis remplacez les valeurs CHANGE_ME ; ce fichier n'est jamais versionné
bash start.sh             # (graphDB : voir son README)
```

## Conventions du dépôt

- **Aucun secret** : les fichiers `.env` sont ignorés ; seuls les `.env.example` (valeurs `CHANGE_ME`) sont versionnés.
- **Pas de binaires** : les énoncés (PDF) et comptes rendus (DOCX) sont convertis en Markdown, dans `docs/` ou `exercices/`.
  La conversion automatique est fidèle au texte mais pas à la mise en page.
- **Fins de ligne LF** (`.gitattributes`), indispensables aux scripts `.sh` exécutés dans les conteneurs.
- **Données volumineuses non versionnées** : elles se reconstituent par les scripts de chaque projet.
- **Ports configurables** et publiés sur `127.0.0.1` uniquement ; les scripts de démarrage vérifient qu'ils sont libres.

## Historique

`graphDB/` et `timesDB/` reprennent l'historique des dépôts [`f1-graph`](https://github.com/lanfr144/f1-graph)
(renommé) et `TimeSerieDatabase`, importés sans réécriture des commits. `DocumentDB/` et `gitDB/` démarrent ici.

## Licences

Le texte de [LICENSE](LICENSE) (**MIT**) couvre le code et les documents de ce dépôt, **sauf `graphDB/`**, qui garde
ses propres licences, détaillées dans son README :

- le code reste en GPL-3.0-or-later ([graphDB/LICENSE](graphDB/LICENSE)) ;
- ses référentiels s'appuient sur Wikipédia (CC BY-SA 4.0, partage à l'identique) et sur iso-codes (LGPL) ;
- les données dérivées de Jolpica-F1 (CC BY-NC-SA 4.0, usage non commercial) ne sont pas versionnées.

Ces licences d'origine ne peuvent pas être remplacées par la MIT.

Les énoncés des exercices appartiennent au cours (Lycée des Arts et Métiers). Ils figurent ici sous forme de
texte converti, à des fins pédagogiques. Les données et exemples de chaque projet sont fictifs, sauf mention
contraire dans le README du projet (voir `timesDB/`).
