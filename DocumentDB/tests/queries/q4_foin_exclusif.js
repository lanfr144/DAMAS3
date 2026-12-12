// Requete de reference (cas 4) : animaux nourris exclusivement au foin.
//  laitEtFoin   : lait maternel et foin, rien d'autre (au moins un foin)
//  foinSansLait : foin seulement, sans tenir compte du lait maternel
//  bovins       : les bovins de laitEtFoin
const milk = db.feed_catalog.find({ label: /^Lait maternel/ }).toArray().map(x => x._id);
const hay = db.feed_catalog.find({ label: /^Foin/ }).toArray().map(x => x._id);
const animals = match => db.farms.aggregate([
  { $unwind: '$animals' },
  { $match: match },
  { $project: { _id: 0, tag: '$animals.tagId', species: '$animals.species' } }
]).toArray();

const a = animals({
  'animals.diet.code': { $in: hay },
  'animals.diet': { $not: { $elemMatch: { code: { $nin: milk.concat(hay) } } } }
});
const b = animals({ $expr: { $let: {
  vars: { rest: { $filter: { input: '$animals.diet', as: 'd', cond: { $not: [{ $in: ['$$d.code', milk] }] } } } },
  in: { $and: [
    { $gt: [{ $size: '$$rest' }, 0] },
    { $eq: [{ $size: { $filter: { input: '$$rest', as: 'd', cond: { $not: [{ $in: ['$$d.code', hay] }] } } } }, 0] }
  ] }
} } });
print('RESULT:' + JSON.stringify({
  laitEtFoin: a.map(x => x.tag).sort(),
  foinSansLait: b.map(x => x.tag).sort(),
  bovins: a.filter(x => x.species === 'bovins').map(x => x.tag).sort()
}));
