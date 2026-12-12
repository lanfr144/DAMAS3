// Version du serveur, collections, validateurs installes, index, effectifs.
const info = db.getCollectionInfos().map(i => ({
  name: i.name,
  validator: !!(i.options && i.options.validator),
  level: (i.options && i.options.validationLevel) || 'strict',
  action: (i.options && i.options.validationAction) || 'error'
}));
const animals = db.farms.aggregate([{ $unwind: '$animals' }, { $count: 'n' }]).toArray();
print('RESULT:' + JSON.stringify({
  version: db.version(),
  db: db.getName(),
  collections: info,
  indexes: {
    farms: db.farms.getIndexes(),
    health_catalog: db.health_catalog.getIndexes(),
    feed_catalog: db.feed_catalog.getIndexes()
  },
  counts: {
    farms: db.farms.countDocuments({}),
    animals: animals.length ? animals[0].n : 0,
    weight_curves: db.weight_curves.countDocuments({}),
    health_catalog: db.health_catalog.countDocuments({}),
    vaccines: db.health_catalog.countDocuments({ type: 'vaccine' }),
    treatments: db.health_catalog.countDocuments({ type: 'treatment' }),
    feed_catalog: db.feed_catalog.countDocuments({})
  }
}));
