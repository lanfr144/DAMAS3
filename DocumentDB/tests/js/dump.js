// Lit tout le contenu de la base (pour comparer au jeu de donnees et verifier les regles metier).
const out = {
  farms: db.farms.find().sort({ _id: 1 }).toArray(),
  weight_curves: db.weight_curves.find().sort({ _id: 1 }).toArray(),
  health_catalog: db.health_catalog.find().sort({ _id: 1 }).toArray(),
  feed_catalog: db.feed_catalog.find().sort({ _id: 1 }).toArray()
};
print('RESULT:' + JSON.stringify(out));
