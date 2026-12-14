// Execute au 1er demarrage (volume vide) par l'entrypoint de l'image mongo, avant 02-seed.js.
// Schema de schemas.txt, etendu pour what_will_be_needed.txt (diet, medical) et les 8 varietes.

const SPECIES = ['bovins', 'ovins', 'caprins', 'porcins', 'cervidés', 'bisons', 'autruche', 'chevaline'];
const EMAIL = '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$';
const NUM = ['double', 'int', 'long'];

// ---------------------------------------------------------------- farms
db.createCollection('farms', {
  validator: {
    $jsonSchema: {
      bsonType: 'object',
      required: ['_id', 'name', 'location', 'animals'],
      properties: {
        _id: { bsonType: 'string', pattern: '^farm[0-9]+$' },
        name: { bsonType: 'string', minLength: 3 },
        location: {
          bsonType: 'object',
          required: ['country', 'region'],
          properties: {
            country: { bsonType: 'string', pattern: '^[A-Z]{2}$' },
            region: { bsonType: 'string', pattern: '^[A-Z][a-z]+$' }
          }
        },
        animals: {
          bsonType: 'array',
          minItems: 1,
          items: {
            bsonType: 'object',
            required: ['tagId', 'species', 'birthDate', 'weightKg', 'diet', 'medical'],
            properties: {
              tagId: { bsonType: 'string', pattern: '^AN-[0-9]{3}$' },
              species: { bsonType: 'string', enum: SPECIES },
              birthDate: { bsonType: 'string', pattern: '^\\d{4}-\\d{2}-\\d{2}$' }, // YYYY-MM-DD
              weightKg: { bsonType: NUM, minimum: 0 },
              // Tout ce que l'animal a deja mange (meme une seule fois) ; code -> feed_catalog
              diet: {
                bsonType: 'array',
                items: {
                  bsonType: 'object',
                  required: ['code', 'description'],
                  properties: {
                    code: { bsonType: 'string', pattern: '^ALI[0-9]{3}$' },
                    description: { bsonType: 'string' }
                  },
                  additionalProperties: false
                }
              },
              medical: {
                bsonType: 'object',
                required: ['medical_events', 'vaccinations'],
                properties: {
                  // Traitements : code -> health_catalog (delai avant abattage)
                  medical_events: {
                    bsonType: 'array',
                    items: {
                      bsonType: 'object',
                      required: ['code', 'description', 'date', 'vet'],
                      properties: {
                        code: { bsonType: 'string', pattern: '^MED[0-9]{3}$' },
                        description: { bsonType: 'string' },
                        date: { bsonType: 'date' },
                        vet: { bsonType: 'string', pattern: EMAIL }
                      },
                      additionalProperties: false
                    }
                  },
                  // Vaccinations effectuees : code -> health_catalog
                  vaccinations: {
                    bsonType: 'array',
                    items: {
                      bsonType: 'object',
                      required: ['code', 'product', 'description', 'date', 'vet'],
                      properties: {
                        code: { bsonType: 'string', pattern: '^VAC[0-9]{3}$' },
                        product: { bsonType: 'array', minItems: 1, items: { bsonType: 'string' } },
                        description: { bsonType: 'string' },
                        date: { bsonType: 'date' },
                        vet: { bsonType: 'string', pattern: EMAIL }
                      },
                      additionalProperties: false
                    }
                  }
                },
                additionalProperties: false
              }
            },
            additionalProperties: false
          }
        }
      },
      additionalProperties: false
    }
  }
});

// ---------------------------------------------------------------- catalogues (issus des xlsx)
db.createCollection('weight_curves', {              // poids_age.xlsx
  validator: {
    $jsonSchema: {
      bsonType: 'object',
      required: ['_id', 'commonNames', 'points'],
      properties: {
        _id: { bsonType: 'string', enum: SPECIES },
        commonNames: { bsonType: 'array', items: { bsonType: 'string' } },
        points: {
          bsonType: 'array',
          minItems: 2,
          items: {
            bsonType: 'object',
            required: ['ageYears', 'weightKg'],
            properties: { ageYears: { bsonType: NUM }, weightKg: { bsonType: NUM, minimum: 0 } },
            additionalProperties: false
          }
        }
      },
      additionalProperties: false
    }
  }
});

db.createCollection('health_catalog', {             // vaccins.xlsx (vaccins VAC### et traitements MED###)
  validator: {
    $jsonSchema: {
      bsonType: 'object',
      required: ['_id', 'type', 'species', 'ageYears', 'label', 'unfitYears', 'unfitForLife'],
      properties: {
        _id: { bsonType: 'string', pattern: '^(VAC|MED)[0-9]{3}$' },
        type: { bsonType: 'string', enum: ['vaccine', 'treatment'] },
        species: { bsonType: 'string', enum: SPECIES },
        ageYears: { bsonType: NUM, minimum: 0 },
        label: { bsonType: 'string' },
        product: { bsonType: 'array', items: { bsonType: 'string' } },
        // delai avant abattage en annees (0 = aucun), null si inapte a vie
        unfitYears: { bsonType: ['double', 'int', 'long', 'null'], minimum: 0 },
        unfitForLife: { bsonType: 'bool' }
      },
      additionalProperties: false
    }
  }
});

db.createCollection('feed_catalog', {               // nourriture.xlsx
  validator: {
    $jsonSchema: {
      bsonType: 'object',
      required: ['_id', 'species', 'fromAgeYears', 'toAgeYears', 'label'],
      properties: {
        _id: { bsonType: 'string', pattern: '^ALI[0-9]{3}$' },
        species: { bsonType: 'string', enum: SPECIES },
        fromAgeYears: { bsonType: NUM, minimum: 0 },
        toAgeYears: { bsonType: ['double', 'int', 'long', 'null'] },   // null = jusqu'a la fin de la vie
        label: { bsonType: 'string' }
      },
      additionalProperties: false
    }
  }
});

// ---------------------------------------------------------------- index
// tagId unique sur toute la base (AN-001 .. AN-999)
db.farms.createIndex({ 'animals.tagId': 1 }, { unique: true, name: 'ux_animal_tag' });
db.farms.createIndex({ 'animals.species': 1 });
db.farms.createIndex({ 'animals.medical.medical_events.code': 1 });
db.farms.createIndex({ 'animals.medical.vaccinations.code': 1 });
db.health_catalog.createIndex({ species: 1, ageYears: 1 });
db.feed_catalog.createIndex({ species: 1, fromAgeYears: 1 });
