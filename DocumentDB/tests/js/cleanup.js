// Supprime d'eventuels restes de tests (collections zz_*).
db.getCollectionNames().filter(n => n.startsWith('zz_')).forEach(n => db[n].drop());
print('RESULT:' + JSON.stringify({ collections: db.getCollectionNames().sort() }));
