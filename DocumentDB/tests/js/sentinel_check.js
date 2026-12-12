const s = db.zz_persist.findOne({ _id: 'sentinel' });
db.zz_persist.drop();
print('RESULT:' + JSON.stringify({ found: !!s && s.v === 42 }));
