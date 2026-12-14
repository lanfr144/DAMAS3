# Questions de l'énoncé : requêtes et réponses

Les 21 questions portent sur la collection `farms`. Elles ont été écrites pour un jeu d'exemple différent du nôtre
(`cow`, `chicken`, vétérinaires `c.morel@vetalpes.example`…). Chaque requête ci-dessous est **adaptée aux valeurs réelles de
la base** (variétés en français : `bovins`, `ovins`, `caprins`, `porcins`…, codes `VAC###` et `MED###`) ; l'énoncé original
est cité, et l'adaptation est signalée quand il y en a une.

- Les mêmes requêtes sont dans [`../queries/questions_prof.js`](../queries/questions_prof.js), exécutables d'un coup.
- Les réponses sont calculées sur `data/*.json` (950 animaux, 10 fermes) et recoupées par la suite de tests (test `QP`).
- `find()` sans projection renvoie le document entier (une ferme contient plus de 50 animaux) : toutes les requêtes ci-dessous
  limitent les champs avec une projection.

## Exécution

```bash
cd ~/DocumentDB      # le conteneur doit tourner (bash start.sh)
docker exec -i farms-mongo sh -c 'mongosh --quiet -u "$MONGO_INITDB_ROOT_USERNAME" -p "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin "$MONGO_INITDB_DATABASE"' < queries/questions_prof.js
```

Pour une requête isolée, ouvrez `mongosh` dans le conteneur et collez-la (`db` est la base `farms`).

## Index `ux_animal_tag`

L'index unique sur `animals.tagId` s'appelle désormais `ux_animal_tag` (`init/01-schema.js`). Sur une base **déjà créée**, le script d'initialisation
ne rejoue pas : renommez l'index à la main (la base reste en ligne, les données ne bougent pas) :

```js
db.farms.dropIndex("animals.tagId_1")
db.farms.createIndex({ "animals.tagId": 1 }, { unique: true, name: "ux_animal_tag" })
```

## Questions

### Q01

> List all farms, showing only the identifier, the name and the location.

```js
db.farms.find({}, {name: 1, location: 1})
```

**Réponse**

| _id | name | location |
|---|---|---|
| `farm1` | Prairie Home | `{ country: "FR", region: "Alpes" }` |
| `farm2` | Ferme du Moulin | `{ country: "LU", region: "Gutland" }` |
| `farm3` | Domaine des Ardennes | `{ country: "BE", region: "Ardennes" }` |
| `farm4` | Hof Eifelblick | `{ country: "DE", region: "Eifel" }` |
| `farm5` | La Ferme des Collines | `{ country: "FR", region: "Auvergne" }` |
| `farm6` | Clos Saint-Martin | `{ country: "FR", region: "Bourgogne" }` |
| `farm7` | Ferme de la Moselle | `{ country: "LU", region: "Moselle" }` |
| `farm8` | Les Prés Verts | `{ country: "FR", region: "Normandie" }` |
| `farm9` | Ferme du Haut Pays | `{ country: "FR", region: "Alsace" }` |
| `farm10` | Mas des Garrigues | `{ country: "FR", region: "Occitanie" }` |

### Q02

> Find the farms located in France.

```js
db.farms.find({"location.country": "FR"}, {name: 1, location: 1})
```

**Réponse**

**6 ferme(s)** : `farm1` (Prairie Home), `farm5` (La Ferme des Collines), `farm6` (Clos Saint-Martin), `farm8` (Les Prés Verts), `farm9` (Ferme du Haut Pays), `farm10` (Mas des Garrigues).

### Q03

> Find the farms whose region starts with A or B (regex).

```js
db.farms.find({"location.region": {$regex: "^[AB]"}}, {name: 1, location: 1})
```

**Réponse**

**5 ferme(s)** : `farm1` (Prairie Home), `farm3` (Domaine des Ardennes), `farm5` (La Ferme des Collines), `farm6` (Clos Saint-Martin), `farm9` (Ferme du Haut Pays).

### Q04

> Find the farms that have at least one pig.

*Adaptation : `pig` devient `porcins` (valeurs françaises du schéma).*

```js
db.farms.find({"animals.species": "porcins"}, {name: 1})
```

**Réponse**

**9 ferme(s)** : `farm1` (Prairie Home), `farm2` (Ferme du Moulin), `farm3` (Domaine des Ardennes), `farm4` (Hof Eifelblick), `farm5` (La Ferme des Collines), `farm6` (Clos Saint-Martin), `farm7` (Ferme de la Moselle), `farm8` (Les Prés Verts), `farm9` (Ferme du Haut Pays).

### Q05

> Find the farms that have both sheep AND goats (`$all`).

*Adaptation : `sheep` → `ovins`, `goat` → `caprins`.*

```js
db.farms.find({"animals.species": {$all: ["ovins", "caprins"]}}, {name: 1})
```

**Réponse**

**5 ferme(s)** : `farm1` (Prairie Home), `farm3` (Domaine des Ardennes), `farm6` (Clos Saint-Martin), `farm8` (Les Prés Verts), `farm10` (Mas des Garrigues).

### Q06

> Find the farms that have no chicken at all (`$ne` on an array means "no element matches").

*Adaptation : La valeur `chicken` n'existe pas dans notre schéma (volailles exclues) : aucune ferme n'en a, donc toutes répondent.*

```js
db.farms.find({"animals.species": {$ne: "chicken"}}, {name: 1})
```

**Réponse**

**10 ferme(s)** : `farm1` (Prairie Home), `farm2` (Ferme du Moulin), `farm3` (Domaine des Ardennes), `farm4` (Hof Eifelblick), `farm5` (La Ferme des Collines), `farm6` (Clos Saint-Martin), `farm7` (Ferme de la Moselle), `farm8` (Les Prés Verts), `farm9` (Ferme du Haut Pays), `farm10` (Mas des Garrigues).

### Q07

> Find the farms that have exactly 6 animals (`$size`).

*Adaptation : Nos fermes ont de 54 à 133 animaux : la réponse est vide. La variante `Q07b` utilise 54, le nombre d'animaux de `farm10`.*

```js
db.farms.find({animals: {$size: 6}}, {name: 1})
```

**Réponse**

**Aucun résultat** (liste vide).

### Q07b

> Variante de Q07 avec une taille qui existe dans nos données (54).

```js
db.farms.find({animals: {$size: 54}}, {name: 1})
```

**Réponse**

**1 ferme(s)** : `farm10` (Mas des Garrigues).

### Q08

> Return the number of animals of each farm.

```js
db.farms.aggregate([
  {$project: {name: 1, nbAnimals: {$size: "$animals"}}},
  {$sort: {_id: 1}}
])
```

**Réponse**

| ferme | nom | Animaux |
|---|---|---:|
| `farm1` | Prairie Home | 105 |
| `farm2` | Ferme du Moulin | 81 |
| `farm3` | Domaine des Ardennes | 133 |
| `farm4` | Hof Eifelblick | 98 |
| `farm5` | La Ferme des Collines | 57 |
| `farm6` | Clos Saint-Martin | 108 |
| `farm7` | Ferme de la Moselle | 95 |
| `farm8` | Les Prés Verts | 118 |
| `farm9` | Ferme du Haut Pays | 101 |
| `farm10` | Mas des Garrigues | 54 |

Total : 950.

### Q09

> "Farms that have a cow weighing less than 10 kg": write the naive query, using two conditions in dot notation. Is the result correct?

*Adaptation : `cow` → `bovins`. **Non, le résultat est faux** : voir le commentaire sous la réponse.*

```js
db.farms.find({"animals.species": "bovins", "animals.weightKg": {$lt: 10}}, {name: 1})
```

**Réponse**

**7 ferme(s)** : `farm1` (Prairie Home), `farm2` (Ferme du Moulin), `farm3` (Domaine des Ardennes), `farm5` (La Ferme des Collines), `farm7` (Ferme de la Moselle), `farm8` (Les Prés Verts), `farm9` (Ferme du Haut Pays).

**Le résultat est faux.** Avec la notation pointée, chaque condition est évaluée séparément sur le tableau : il suffit qu'*un* animal soit un bovin et que *un autre* pèse moins de 10 kg. Les 7 fermes renvoyées ne contiennent aucun bovin de moins de 10 kg (voir Q10). Exemples : `farm1` : un animal de 7.1 kg est de la variété « caprins » (`AN-059`) ; `farm2` : un animal de 6.8 kg est de la variété « caprins » (`AN-143`) ; `farm3` : un animal de 3.6 kg est de la variété « caprins » (`AN-235`).

### Q10

> Fix Q09 so that both conditions apply to the same animal.

```js
db.farms.find({animals: {$elemMatch: {species: "bovins", weightKg: {$lt: 10}}}}, {name: 1})
```

**Réponse**

**Aucun résultat** (liste vide).

Aucun bovin ne pèse moins de 10 kg (un veau naît à 45 kg selon la courbe de poids) : la bonne réponse est la liste vide, ce que le `$elemMatch` détecte et que la requête naïve masque.

### Q11

> Find the farms that have a cow heavier than 700 kg, and return only the first matching animal (positional projection `$`).

*Adaptation : `cow` → `bovins`. Le filtre `$elemMatch` est nécessaire : l'opérateur `$` renvoie le premier élément qui satisfait la condition de la requête.*

```js
db.farms.find({animals: {$elemMatch: {species: "bovins", weightKg: {$gt: 700}}}}, {name: 1, "animals.$": 1})
```

**Réponse**

| ferme | nom | premier animal trouvé | variété | poids (kg) |
|---|---|---|---|---:|
| `farm1` | Prairie Home | `AN-001` | bovins | 899.5 |
| `farm2` | Ferme du Moulin | `AN-106` | bovins | 1238.2 |
| `farm3` | Domaine des Ardennes | `AN-187` | bovins | 1034.9 |
| `farm4` | Hof Eifelblick | `AN-320` | bovins | 939.2 |
| `farm5` | La Ferme des Collines | `AN-418` | bovins | 1022.9 |
| `farm7` | Ferme de la Moselle | `AN-583` | bovins | 1468.7 |
| `farm8` | Les Prés Verts | `AN-678` | bovins | 1261.3 |
| `farm9` | Ferme du Haut Pays | `AN-796` | bovins | 985.0 |

Les fermes sans bovin de plus de 700 kg (`farm6`, `farm10`) ne sont pas listées. Sans `$elemMatch` dans le filtre, l'opérateur `$` ne saurait pas quel élément renvoyer.

### Q12

> Find an animal by its ear tag (`tagId`), for example AN-016. This uses the index `ux_animal_tag`.

*Adaptation : L'index unique sur `animals.tagId` est nommé `ux_animal_tag` (voir `init/01-schema.js`).*

```js
db.farms.find({"animals.tagId": "AN-016"}, {name: 1, "animals.$": 1})
```

**Réponse**

| ferme | nom | premier animal trouvé | variété | poids (kg) |
|---|---|---|---|---:|
| `farm1` | Prairie Home | `AN-016` | ovins | 114.9 |

Pour vérifier l'index : `db.farms.find({ "animals.tagId": "AN-016" }).explain("queryPlanner")` doit montrer une étape d'index (`IXSCAN`, ou `EXPRESS_IXSCAN` sur MongoDB 8) et pas de `COLLSCAN`, avec `indexName: "ux_animal_tag"` (le script le contrôle aussi).

### Q13

> Find the farms where the vet c.morel@vetalpes.example recorded a medical event.

*Adaptation : Ce vétérinaire n'existe pas ; on utilise `dr.petit@veto-alpes.example` (ferme `farm1`).*

```js
db.farms.find({"animals.medical.medical_events.vet": "dr.petit@veto-alpes.example"}, {name: 1})
```

**Réponse**

**1 ferme(s)** : `farm1` (Prairie Home).

### Q14

> Find the farms where a vaccine containing "Clostridium tetani" was used.

*Adaptation : Nos produits sont des maladies, pas des bactéries : le tétanos est `"Tétanos"` (vaccins de la variété `chevaline`).*

```js
db.farms.find({"animals.medical.vaccinations.product": "Tétanos"}, {name: 1})
```

**Réponse**

**8 ferme(s)** : `farm1` (Prairie Home), `farm2` (Ferme du Moulin), `farm3` (Domaine des Ardennes), `farm4` (Hof Eifelblick), `farm6` (Clos Saint-Martin), `farm7` (Ferme de la Moselle), `farm8` (Les Prés Verts), `farm10` (Mas des Garrigues).

### Q15

> Find the farms where a vet from the domain vetwallonie.example gave a vaccination (regex on the e-mail).

*Adaptation : Le domaine `vetwallonie.example` n'existe pas ; on utilise `veto-ardennes.example` (ferme belge `farm3`). Chaque ferme a ses propres vétérinaires.*

```js
db.farms.find({"animals.medical.vaccinations.vet": {$regex: "@veto-ardennes\\.example$"}}, {name: 1})
```

**Réponse**

**1 ferme(s)** : `farm3` (Domaine des Ardennes).

### Q16

> Find the farms that have at least one animal that was never vaccinated (empty array).

*Adaptation : `$elemMatch` impose que la condition porte sur un même animal. Les œufs d'autruche et les tout jeunes animaux n'ont aucune vaccination.*

```js
db.farms.find({animals: {$elemMatch: {"medical.vaccinations": {$size: 0}}}}, {name: 1})
```

**Réponse**

**10 ferme(s)** : `farm1` (Prairie Home), `farm2` (Ferme du Moulin), `farm3` (Domaine des Ardennes), `farm4` (Hof Eifelblick), `farm5` (La Ferme des Collines), `farm6` (Clos Saint-Martin), `farm7` (Ferme de la Moselle), `farm8` (Les Prés Verts), `farm9` (Ferme du Haut Pays), `farm10` (Mas des Garrigues).

Toutes les fermes ont au moins un animal sans aucune vaccination : œufs d'autruche, animaux nés récemment (premier vaccin pas encore dû) ou vaccins non encore enregistrés.

### Q17

> For each farm, keep only the small ruminants (sheep and goats) (`$filter`).

*Adaptation : Le résultat complet est volumineux ; la réponse ci-dessous donne le nombre d'animaux conservés par ferme.*

```js
db.farms.aggregate([
  {$project: {name: 1, animals: {$filter: {input: "$animals", as: "a", cond: {$in: ["$$a.species", ["ovins", "caprins"]]}}}}},
  {$sort: {_id: 1}}
])
```

**Réponse**

| ferme | nom | Ovins + caprins conservés |
|---|---|---:|
| `farm1` | Prairie Home | 45 |
| `farm2` | Ferme du Moulin | 17 |
| `farm3` | Domaine des Ardennes | 31 |
| `farm4` | Hof Eifelblick | 22 |
| `farm5` | La Ferme des Collines | 15 |
| `farm6` | Clos Saint-Martin | 45 |
| `farm7` | Ferme de la Moselle | 17 |
| `farm8` | Les Prés Verts | 37 |
| `farm9` | Ferme du Haut Pays | 14 |
| `farm10` | Mas des Garrigues | 37 |

Total : 280.

### Q18

> Find the farms that have a sheep lighter than 60 kg, and return only the first matching animal.

*Adaptation : `sheep` → `ovins`.*

```js
db.farms.find({animals: {$elemMatch: {species: "ovins", weightKg: {$lt: 60}}}}, {name: 1, "animals.$": 1})
```

**Réponse**

| ferme | nom | premier animal trouvé | variété | poids (kg) |
|---|---|---|---|---:|
| `farm1` | Prairie Home | `AN-017` | ovins | 52.1 |
| `farm3` | Domaine des Ardennes | `AN-206` | ovins | 59.7 |
| `farm4` | Hof Eifelblick | `AN-336` | ovins | 58.7 |
| `farm6` | Clos Saint-Martin | `AN-476` | ovins | 57.8 |
| `farm8` | Les Prés Verts | `AN-697` | ovins | 54.8 |
| `farm9` | Ferme du Haut Pays | `AN-810` | ovins | 59.9 |
| `farm10` | Mas des Garrigues | `AN-898` | ovins | 59.2 |

### Q19

> Find the farms where a pig had a respiratory medical event (code RESP01). Make sure the species and the event belong to the same animal.

*Adaptation : Il n'y a pas de code respiratoire pour les porcins ; le seul traitement porcin est `MED005` (antibiotique, amoxicilline). `$elemMatch` garantit que l'espèce et l'événement concernent le même animal.*

```js
db.farms.find({animals: {$elemMatch: {species: "porcins", "medical.medical_events.code": "MED005"}}}, {name: 1})
```

**Réponse**

**6 ferme(s)** : `farm2` (Ferme du Moulin), `farm4` (Hof Eifelblick), `farm5` (La Ferme des Collines), `farm7` (Ferme de la Moselle), `farm8` (Les Prés Verts), `farm9` (Ferme du Haut Pays).

### Q20

> Find the farms where a goat was vaccinated against Q fever (vaccine code FIEVQ1).

*Adaptation : `goat` → `caprins` ; le vaccin contre la fièvre Q est `VAC030` (« Chlamydiose / Fièvre Q (avant lutte) »).*

```js
db.farms.find({animals: {$elemMatch: {species: "caprins", "medical.vaccinations.code": "VAC030"}}}, {name: 1})
```

**Réponse**

**8 ferme(s)** : `farm1` (Prairie Home), `farm2` (Ferme du Moulin), `farm3` (Domaine des Ardennes), `farm5` (La Ferme des Collines), `farm6` (Clos Saint-Martin), `farm7` (Ferme de la Moselle), `farm8` (Les Prés Verts), `farm10` (Mas des Garrigues).

### Q21

> Find the farms that have a chicken with at least one medical event.

*Adaptation : Pas de volaille dans notre base (l'espèce `chicken` est refusée par le validateur) : le résultat est vide.*

```js
db.farms.find({animals: {$elemMatch: {species: "chicken", "medical.medical_events.0": {$exists: true}}}}, {name: 1})
```

**Réponse**

**Aucun résultat** (liste vide).
