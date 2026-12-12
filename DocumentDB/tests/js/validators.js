// Verifie que les validateurs INSTALLES refusent les documents invalides.
// Les essais se font dans des collections temporaires (zz_*) qui reprennent le validateur
// des vraies collections : rien n'est ecrit dans farms, health_catalog, feed_catalog, weight_curves.
const res = {};

function scratch(src) {
  const name = 'zz_' + src;
  const v = db.getCollectionInfos({ name: src })[0].options.validator;
  db[name].drop();
  db.createCollection(name, { validator: v });
  return db[name];
}
function attempt(coll, doc) {
  try { coll.insertOne(doc); coll.deleteMany({}); return 'ACCEPTED'; }
  catch (e) { return e.code === 121 ? 'REJECTED' : 'ERROR:' + e.code + ':' + String(e.message).slice(0, 120); }
}

// ---- farms : on part d'un animal complet (regime, vaccination, traitement)
const src = db.farms.find().toArray();
let FID = null, TAG = null;
for (const f of src) {
  for (const a of f.animals) {
    if (!FID && a.diet.length && a.medical.vaccinations.length && a.medical.medical_events.length) { FID = f._id; TAG = a.tagId; }
  }
}
if (!FID) throw new Error('aucun animal complet trouve');
function fresh() {
  const d = db.farms.findOne({ _id: FID });
  d._id = 'farm99';
  d.animals = d.animals.filter(a => a.tagId === TAG);
  return d;
}
const farmCases = {
  control: d => d,
  species_inconnue: d => { d.animals[0].species = 'poulet'; return d; },
  champ_en_trop_animal: d => { d.animals[0].extra = 1; return d; },
  champ_en_trop_ferme: d => { d.extra = 1; return d; },
  tagId_invalide: d => { d.animals[0].tagId = 'AN-1'; return d; },
  birthDate_format_francais: d => { d.animals[0].birthDate = '12/04/2024'; return d; },
  poids_negatif: d => { d.animals[0].weightKg = -1; return d; },
  poids_en_texte: d => { d.animals[0].weightKg = '500'; return d; },
  diet_absent: d => { delete d.animals[0].diet; return d; },
  diet_code_invalide: d => { d.animals[0].diet[0].code = 'XYZ001'; return d; },
  medical_absent: d => { delete d.animals[0].medical; return d; },
  date_vaccination_en_texte: d => { d.animals[0].medical.vaccinations[0].date = '2026-03-05T09:30:00Z'; return d; },
  date_evenement_en_texte: d => { d.animals[0].medical.medical_events[0].date = '2026-03-05'; return d; },
  vet_pas_un_email: d => { d.animals[0].medical.vaccinations[0].vet = 'dr.lambert'; return d; },
  code_traitement_commence_par_VAC: d => { d.animals[0].medical.medical_events[0].code = 'VAC001'; return d; },
  code_vaccin_commence_par_MED: d => { d.animals[0].medical.vaccinations[0].code = 'MED001'; return d; },
  product_vide: d => { d.animals[0].medical.vaccinations[0].product = []; return d; },
  region_minuscule: d => { d.location.region = 'alpes'; return d; },
  pays_sur_trois_lettres: d => { d.location.country = 'FRA'; return d; },
  id_ferme_invalide: d => { d._id = 'ferme1'; return d; },
  nom_trop_court: d => { d.name = 'ab'; return d; },
  animaux_vide: d => { d.animals = []; return d; }
};
const farms = scratch('farms');
for (const [k, mut] of Object.entries(farmCases)) res['farms:' + k] = attempt(farms, mut(fresh()));
db.zz_farms.drop();

// ---- catalogues
const hc = scratch('health_catalog');
const mkHc = () => { const d = db.health_catalog.findOne({ _id: 'VAC001' }); d._id = 'VAC999'; return d; };
res['health_catalog:control'] = attempt(hc, mkHc());
res['health_catalog:code_invalide'] = attempt(hc, (() => { const d = mkHc(); d._id = 'XXX001'; return d; })());
res['health_catalog:type_inconnu'] = attempt(hc, (() => { const d = mkHc(); d.type = 'autre'; return d; })());
res['health_catalog:espece_inconnue'] = attempt(hc, (() => { const d = mkHc(); d.species = 'chat'; return d; })());
db.zz_health_catalog.drop();

const fc = scratch('feed_catalog');
const mkFc = () => { const d = db.feed_catalog.findOne({ _id: 'ALI001' }); d._id = 'ALI999'; return d; };
res['feed_catalog:control'] = attempt(fc, mkFc());
res['feed_catalog:espece_inconnue'] = attempt(fc, (() => { const d = mkFc(); d.species = 'poulet'; return d; })());
res['feed_catalog:code_invalide'] = attempt(fc, (() => { const d = mkFc(); d._id = 'ALI9'; return d; })());
db.zz_feed_catalog.drop();

const wc = scratch('weight_curves');
const mkWc = () => db.weight_curves.findOne({ _id: 'bovins' });
res['weight_curves:control'] = attempt(wc, (() => { const d = mkWc(); d._id = 'bovins'; return d; })());
res['weight_curves:espece_inconnue'] = attempt(wc, (() => { const d = mkWc(); d._id = 'chat'; return d; })());
res['weight_curves:un_seul_point'] = attempt(wc, (() => { const d = mkWc(); d.points = [d.points[0]]; return d; })());
db.zz_weight_curves.drop();

print('RESULT:' + JSON.stringify(res));
