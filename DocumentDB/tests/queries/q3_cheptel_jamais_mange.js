// Requete de reference (cas 3) : trouver un cheptel (une variete dans une ferme) qui n'a jamais mange un aliment.
// Resultat : { code aliment : [ 'fermeN|espece', ... ] } pour chaque aliment du catalogue.
const rows = db.farms.aggregate([
  { $unwind: '$animals' },
  { $group: { _id: { farm: '$_id', species: '$animals.species' }, eaten: { $push: '$animals.diet.code' } } },
  { $set: { eaten: { $reduce: { input: '$eaten', initialValue: [], in: { $setUnion: ['$$value', '$$this'] } } } } },
  { $lookup: { from: 'feed_catalog', localField: '_id.species', foreignField: 'species', as: 'menu' } },
  { $unwind: '$menu' },
  { $match: { $expr: { $not: [{ $in: ['$menu._id', '$eaten'] }] } } },
  { $project: { _id: 0, code: '$menu._id', cheptel: { $concat: ['$_id.farm', '|', '$_id.species'] } } }
]).toArray();
const out = {};
db.feed_catalog.find().forEach(f => { out[f._id] = []; });
rows.forEach(r => out[r.code].push(r.cheptel));
Object.keys(out).forEach(k => out[k].sort());
print('RESULT:' + JSON.stringify(out));
