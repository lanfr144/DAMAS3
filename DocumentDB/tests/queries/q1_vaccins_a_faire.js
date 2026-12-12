// Requete de reference (cas 1) : quels animaux doivent encore etre vaccines, dans quelle ferme, a quelle date ?
// Un vaccin est "a faire" quand le catalogue le prevoit pour l'espece de l'animal et qu'aucune vaccination
// portant ce code n'est enregistree. Echeance = date de naissance + age du vaccin (en annees x 365,25 jours).
// Le lanceur de tests compare ce resultat a l'oracle Python ; il classe en retard / a venir selon la date du jour.
const rows = db.farms.aggregate([
  { $unwind: '$animals' },
  { $project: {
      farm: '$_id',
      tagId: '$animals.tagId',
      species: '$animals.species',
      birth: { $dateFromString: { dateString: '$animals.birthDate', format: '%Y-%m-%d' } },
      done: '$animals.medical.vaccinations.code'
  } },
  { $lookup: { from: 'health_catalog', localField: 'species', foreignField: 'species', as: 'c' } },
  { $unwind: '$c' },
  { $match: { 'c.type': 'vaccine' } },
  { $match: { $expr: { $not: [{ $in: ['$c._id', '$done'] }] } } },
  { $project: {
      _id: 0, farm: 1, tagId: 1, code: '$c._id',
      due: { $dateToString: { format: '%Y-%m-%d', date: { $dateAdd: {
        startDate: '$birth', unit: 'day',
        amount: { $toLong: { $round: [{ $multiply: ['$c.ageYears', 365.25] }, 0] } }
      } } } }
  } }
]).toArray();
print('RESULT:' + JSON.stringify(rows));
