// Questions de l'énoncé : requêtes exécutables dans mongosh (base `farms`).
// Lancer (depuis DocumentDB/, le conteneur doit tourner) :
//   docker exec -i farms-mongo sh -c 'mongosh --quiet -u "$MONGO_INITDB_ROOT_USERNAME" -p "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin "$MONGO_INITDB_DATABASE"' < queries/questions_prof.js
// Les réponses attendues sont dans docs/questions_requetes.md ; tests/run_tests.py (test QP) les compare à ce script.
const fnum = id => parseInt(String(id).slice(4), 10);
const byId = (a, b) => fnum(a._id !== undefined ? a._id : a) - fnum(b._id !== undefined ? b._id : b);
const NORM = {
  ids: r => r.map(d => d._id).sort((a, b) => fnum(a) - fnum(b)),
  docs: r => r.sort(byId).map(d => {
    if (Object.keys(d).sort().join() !== '_id,location,name') throw new Error('projection inattendue : ' + Object.keys(d));
    return [d._id, d.name, d.location.country, d.location.region];
  }),
  count: r => Object.fromEntries(r.sort(byId).map(d => [d._id, d.nbAnimals])),
  countanimals: r => Object.fromEntries(r.sort(byId).map(d => [d._id, d.animals.length])),
  first: r => Object.fromEntries(r.sort(byId).map(d => {
    if (d.animals.length !== 1) throw new Error(d._id + ' : ' + d.animals.length + ' animaux renvoyés au lieu de 1');
    return [d._id, d.animals[0].tagId];
  }))
};
const Q = [];
// Q01 : List all farms, showing only the identifier, the name and the location.
Q.push({ id: 'Q01', norm: 'docs', run: () => db.farms.find({}, {name: 1, location: 1}).toArray() });
// Q02 : Find the farms located in France.
Q.push({ id: 'Q02', norm: 'ids', run: () => db.farms.find({"location.country": "FR"}, {name: 1, location: 1}).toArray() });
// Q03 : Find the farms whose region starts with A or B (regex).
Q.push({ id: 'Q03', norm: 'ids', run: () => db.farms.find({"location.region": {$regex: "^[AB]"}}, {name: 1, location: 1}).toArray() });
// Q04 : Find the farms that have at least one pig.
//   Adaptation : `pig` devient `porcins` (valeurs françaises du schéma).
Q.push({ id: 'Q04', norm: 'ids', run: () => db.farms.find({"animals.species": "porcins"}, {name: 1}).toArray() });
// Q05 : Find the farms that have both sheep AND goats (`$all`).
//   Adaptation : `sheep` → `ovins`, `goat` → `caprins`.
Q.push({ id: 'Q05', norm: 'ids', run: () => db.farms.find({"animals.species": {$all: ["ovins", "caprins"]}}, {name: 1}).toArray() });
// Q06 : Find the farms that have no chicken at all (`$ne` on an array means "no element matches").
//   Adaptation : La valeur `chicken` n'existe pas dans notre schéma (volailles exclues) : aucune ferme n'en a, donc toutes répondent.
Q.push({ id: 'Q06', norm: 'ids', run: () => db.farms.find({"animals.species": {$ne: "chicken"}}, {name: 1}).toArray() });
// Q07 : Find the farms that have exactly 6 animals (`$size`).
//   Adaptation : Nos fermes ont de 54 à 133 animaux : la réponse est vide. La variante `Q07b` utilise 54, le nombre d'animaux de `farm10`.
Q.push({ id: 'Q07', norm: 'ids', run: () => db.farms.find({animals: {$size: 6}}, {name: 1}).toArray() });
// Q07b : Variante de Q07 avec une taille qui existe dans nos données (54).
Q.push({ id: 'Q07b', norm: 'ids', run: () => db.farms.find({animals: {$size: 54}}, {name: 1}).toArray() });
// Q08 : Return the number of animals of each farm.
Q.push({ id: 'Q08', norm: 'count', run: () => db.farms.aggregate([
  {$project: {name: 1, nbAnimals: {$size: "$animals"}}},
  {$sort: {_id: 1}}
]).toArray() });
// Q09 : "Farms that have a cow weighing less than 10 kg": write the naive query, using two conditions in dot notation. Is the result correct?
//   Adaptation : `cow` → `bovins`. **Non, le résultat est faux** : voir le commentaire sous la réponse.
Q.push({ id: 'Q09', norm: 'ids', run: () => db.farms.find({"animals.species": "bovins", "animals.weightKg": {$lt: 10}}, {name: 1}).toArray() });
// Q10 : Fix Q09 so that both conditions apply to the same animal.
Q.push({ id: 'Q10', norm: 'ids', run: () => db.farms.find({animals: {$elemMatch: {species: "bovins", weightKg: {$lt: 10}}}}, {name: 1}).toArray() });
// Q11 : Find the farms that have a cow heavier than 700 kg, and return only the first matching animal (positional projection `$`).
//   Adaptation : `cow` → `bovins`. Le filtre `$elemMatch` est nécessaire : l'opérateur `$` renvoie le premier élément qui satisfait la condition de la requête.
Q.push({ id: 'Q11', norm: 'first', run: () => db.farms.find({animals: {$elemMatch: {species: "bovins", weightKg: {$gt: 700}}}}, {name: 1, "animals.$": 1}).toArray() });
// Q12 : Find an animal by its ear tag (`tagId`), for example AN-016. This uses the index `ux_animal_tag`.
//   Adaptation : L'index unique sur `animals.tagId` est nommé `ux_animal_tag` (voir `init/01-schema.js`).
Q.push({ id: 'Q12', norm: 'first', run: () => db.farms.find({"animals.tagId": "AN-016"}, {name: 1, "animals.$": 1}).toArray() });
// Q13 : Find the farms where the vet c.morel@vetalpes.example recorded a medical event.
//   Adaptation : Ce vétérinaire n'existe pas ; on utilise `dr.petit@veto-alpes.example` (ferme `farm1`).
Q.push({ id: 'Q13', norm: 'ids', run: () => db.farms.find({"animals.medical.medical_events.vet": "dr.petit@veto-alpes.example"}, {name: 1}).toArray() });
// Q14 : Find the farms where a vaccine containing "Clostridium tetani" was used.
//   Adaptation : Nos produits sont des maladies, pas des bactéries : le tétanos est `"Tétanos"` (vaccins de la variété `chevaline`).
Q.push({ id: 'Q14', norm: 'ids', run: () => db.farms.find({"animals.medical.vaccinations.product": "Tétanos"}, {name: 1}).toArray() });
// Q15 : Find the farms where a vet from the domain vetwallonie.example gave a vaccination (regex on the e-mail).
//   Adaptation : Le domaine `vetwallonie.example` n'existe pas ; on utilise `veto-ardennes.example` (ferme belge `farm3`). Chaque ferme a ses propres vétérinaires.
Q.push({ id: 'Q15', norm: 'ids', run: () => db.farms.find({"animals.medical.vaccinations.vet": {$regex: "@veto-ardennes\\.example$"}}, {name: 1}).toArray() });
// Q16 : Find the farms that have at least one animal that was never vaccinated (empty array).
//   Adaptation : `$elemMatch` impose que la condition porte sur un même animal. Les œufs d'autruche et les tout jeunes animaux n'ont aucune vaccination.
Q.push({ id: 'Q16', norm: 'ids', run: () => db.farms.find({animals: {$elemMatch: {"medical.vaccinations": {$size: 0}}}}, {name: 1}).toArray() });
// Q17 : For each farm, keep only the small ruminants (sheep and goats) (`$filter`).
//   Adaptation : Le résultat complet est volumineux ; la réponse ci-dessous donne le nombre d'animaux conservés par ferme.
Q.push({ id: 'Q17', norm: 'countanimals', run: () => db.farms.aggregate([
  {$project: {name: 1, animals: {$filter: {input: "$animals", as: "a", cond: {$in: ["$$a.species", ["ovins", "caprins"]]}}}}},
  {$sort: {_id: 1}}
]).toArray() });
// Q18 : Find the farms that have a sheep lighter than 60 kg, and return only the first matching animal.
//   Adaptation : `sheep` → `ovins`.
Q.push({ id: 'Q18', norm: 'first', run: () => db.farms.find({animals: {$elemMatch: {species: "ovins", weightKg: {$lt: 60}}}}, {name: 1, "animals.$": 1}).toArray() });
// Q19 : Find the farms where a pig had a respiratory medical event (code RESP01). Make sure the species and the event belong to the same animal.
//   Adaptation : Il n'y a pas de code respiratoire pour les porcins ; le seul traitement porcin est `MED005` (antibiotique, amoxicilline). `$elemMatch` garantit que l'espèce et l'événement concernent le même animal.
Q.push({ id: 'Q19', norm: 'ids', run: () => db.farms.find({animals: {$elemMatch: {species: "porcins", "medical.medical_events.code": "MED005"}}}, {name: 1}).toArray() });
// Q20 : Find the farms where a goat was vaccinated against Q fever (vaccine code FIEVQ1).
//   Adaptation : `goat` → `caprins` ; le vaccin contre la fièvre Q est `VAC030` (« Chlamydiose / Fièvre Q (avant lutte) »).
Q.push({ id: 'Q20', norm: 'ids', run: () => db.farms.find({animals: {$elemMatch: {species: "caprins", "medical.vaccinations.code": "VAC030"}}}, {name: 1}).toArray() });
// Q21 : Find the farms that have a chicken with at least one medical event.
//   Adaptation : Pas de volaille dans notre base (l'espèce `chicken` est refusée par le validateur) : le résultat est vide.
Q.push({ id: 'Q21', norm: 'ids', run: () => db.farms.find({animals: {$elemMatch: {species: "chicken", "medical.medical_events.0": {$exists: true}}}}, {name: 1}).toArray() });

const out = {};
for (const q of Q) {
  out[q.id] = NORM[q.norm](q.run());
  print(q.id + ' : ' + JSON.stringify(out[q.id]));
}
// Q12 : l'index nommé ux_animal_tag est-il utilisé ?
const plan = JSON.stringify(db.farms.find({ 'animals.tagId': 'AN-016' }).explain('queryPlanner').queryPlanner.winningPlan);
const stages = [...plan.matchAll(/"stage":"([A-Z_]+)"/g)].map(m => m[1]);   // MongoDB 8 : IXSCAN ou EXPRESS_IXSCAN selon le cas
out.Q12_plan = { stages: stages, collscan: stages.includes('COLLSCAN'), index: (plan.match(/"indexName":"([^"]+)"/) || [])[1] || null };
print('Q12 plan : ' + JSON.stringify(out.Q12_plan));
print('RESULT:' + JSON.stringify(out));
