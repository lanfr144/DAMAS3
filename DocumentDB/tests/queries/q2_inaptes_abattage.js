// Requete de reference (cas 2) : quels animaux ne peuvent pas aller a l'abattoir, de quelle ferme,
// definitivement ou jusqu'a une date donnee ?   La constante AT (une Date) est definie par le lanceur.
// Pour l'executer a la main, ajoutez en premiere ligne :  const AT = new Date('2026-12-18T12:00:00Z');
const rows = db.farms.aggregate([
  { $unwind: '$animals' },
  { $unwind: '$animals.medical.medical_events' },
  { $lookup: { from: 'health_catalog', localField: 'animals.medical.medical_events.code', foreignField: '_id', as: 'c' } },
  { $unwind: '$c' },
  { $project: {
      _id: 0, farm: '$_id', tagId: '$animals.tagId', species: '$animals.species',
      life: '$c.unfitForLife',
      until: { $cond: ['$c.unfitForLife', null, { $dateAdd: {
        startDate: '$animals.medical.medical_events.date', unit: 'millisecond',
        amount: { $toLong: { $round: [{ $multiply: [{ $ifNull: ['$c.unfitYears', 0] }, 365.25 * 86400000] }, 0] } }
      } }] }
  } },
  { $match: { $or: [{ life: true }, { until: { $gt: AT } }] } },
  { $group: { _id: { farm: '$farm', tagId: '$tagId', species: '$species' },
              definitive: { $max: '$life' }, until: { $max: '$until' } } }
]).toArray().map(r => ({
  farm: r._id.farm, tagId: r._id.tagId, species: r._id.species,
  definitive: r.definitive === true,
  until: r.definitive === true || !r.until ? null : r.until.toISOString().slice(0, 10)
}));
print('RESULT:' + JSON.stringify(rows));
