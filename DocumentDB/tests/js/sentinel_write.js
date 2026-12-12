db.zz_persist.drop();
db.zz_persist.insertOne({ _id: 'sentinel', v: 42 });
print('RESULT:' + JSON.stringify({ written: db.zz_persist.countDocuments({}) }));
