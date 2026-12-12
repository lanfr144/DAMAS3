# Database information

## Diagram

> *(Diagramme du modèle : voir `graphDB/docs/modele-relationnel.png`, image non recopiée ici.)*

> *(Diagramme du modèle : voir `graphDB/docs/modele-relationnel.png`, image non recopiée ici.)*

> *(Diagramme du modèle : voir `graphDB/docs/modele-relationnel.png`, image non recopiée ici.)*

**exports\_badges.pdf**

## Modèle

| Nœud             | Clé                                                | Données                                            | Disponible depuis                 |
| ---------------- | -------------------------------------------------- | -------------------------------------------------- | --------------------------------- |
| Circuit          | circuitId                                          | nom, localité, location (point WGS-84)             |                                   |
| Constructor      | constructorId                                      | nom                                                |                                   |
| Country          | name                                               | libellé de l'API (UK, USA…), non normalisé         |                                   |
| Driver           | driverId                                           | nom, trigramme, numéro permanent actuel, naissance |                                   |
| LapTime          | lapTimeId (AAAA-RR-pilote-tour)                    | position, temps                                    | 1996, avec --tours                |
| Nationality      | name                                               | gentilé (British…)                                 |                                   |
| PitStop          | pitStopId (AAAA-RR-pilote-arrêt)                   | tour, heure locale, durée                          | 2011, avec --arrets               |
| QualifyingResult | resultId                                           | Q1, Q2, Q3 (texte et millisecondes)                | partiel avant 2003                |
| Race             | raceId (AAAA-RR), unique aussi sur (season, round) | date, heure UTC, horaires des séances              | 1950 ; horaires selon les saisons |
| RaceResult       | resultId (AAAA-RR-numéro-pilote)                   | grille, position, points, temps, meilleur tour     | 1950                              |
| Season           | year                                               |                                                    | 1950                              |
| SprintResult     | resultId                                           | idem, sans vitesse moyenne                         | 2021                              |
| Status           | name                                               | Finished, +1 Lap, Engine…                          |                                   |

Le numéro de voiture fait partie de la clé d'un résultat : dans les années 1950, un pilote peut courir deux voitures dans la même course, et deux pilotes partager une voiture (même position). Ni (course, pilote) ni (course, position) ne sont uniques.

DROVE\_FOR et RANKED\_IN sont issus de la source (résultats, qualifications, classements), pas d'une déduction : RANKED\_IN est le classement final (afterRound indique la manche ; pour la saison en cours, la dernière disputée).

Ce qui n'est volontairement pas modélisé

  - Les classements après chaque manche : une requête par manche et par championnat, soit environ 2 200 requêtes de plus (environ 4 h 30 au rythme autorisé).

  - Le lien Nationality → Country : la source ne le fournit pas, le deviner serait inventer.

  - L'historique des numéros permanents : l'API ne donne que le numéro actuel.

CALL db.schema.relTypeProperties()

|                       |              |                   |           |
| --------------------- | ------------ | ----------------- | --------- |
| relType               | propertyName | propertyTypes     | mandatory |
| :\`PART\_OF\`         | null         | null              | FALSE     |
| :\`OFFERED\_BY\`      | null         | null              | FALSE     |
| :\`OWNED\_BY\`        | null         | null              | FALSE     |
| :\`MEMBER\_OF\`       | null         | null              | FALSE     |
| :\`REQUIRES\`         | null         | null              | FALSE     |
| :\`INCLUDES\`         | studyYear    | \[INTEGER NN\]    | TRUE      |
| :\`INCLUDES\`         | mandatory    | \[BOOLEAN NN\]    | TRUE      |
| :\`ENROLLED\_IN\`     | since        | \[DATE NN\]       | TRUE      |
| :\`SECTION\_OF\`      | null         | null              | FALSE     |
| :\`TEACHES\`          | role         | \[STRING NN\]     | TRUE      |
| :\`MEETS\`            | startTime    | \[ZONED TIME NN\] | TRUE      |
| :\`MEETS\`            | day          | \[STRING NN\]     | TRUE      |
| :\`MEETS\`            | endTime      | \[ZONED TIME NN\] | TRUE      |
| :\`ATTENDS\`          | status       | \[STRING NN\]     | TRUE      |
| :\`ATTENDS\`          | grade        | \[INTEGER NN\]    | FALSE     |
| :\`DROVE\_FOR\`       | key          | \[STRING NN\]     | TRUE      |
| :\`DROVE\_FOR\`       | season       | \[INTEGER NN\]    | TRUE      |
| :\`RANKED\_IN\`       | wins         | \[INTEGER NN\]    | TRUE      |
| :\`RANKED\_IN\`       | afterRound   | \[INTEGER NN\]    | TRUE      |
| :\`RANKED\_IN\`       | key          | \[STRING NN\]     | TRUE      |
| :\`RANKED\_IN\`       | points       | \[FLOAT NN\]      | TRUE      |
| :\`RANKED\_IN\`       | season       | \[INTEGER NN\]    | TRUE      |
| :\`RANKED\_IN\`       | positionText | \[STRING NN\]     | TRUE      |
| :\`RANKED\_IN\`       | position     | \[INTEGER NN\]    | FALSE     |
| :\`LOCATED\_IN\`      | null         | null              | FALSE     |
| :\`HAS\_NATIONALITY\` | null         | null              | FALSE     |
| :\`IN\_SEASON\`       | null         | null              | FALSE     |
| :\`HELD\_AT\`         | null         | null              | FALSE     |
| :\`IN\_RACE\`         | null         | null              | FALSE     |
| :\`OF\_DRIVER\`       | null         | null              | FALSE     |
| :\`FOR\_CONSTRUCTOR\` | null         | null              | FALSE     |
| :\`WITH\_STATUS\`     | null         | null              | FALSE     |

CALL db.schema.nodeTypeProperties()

| nodeType              | nodeLabels           | propertyName             | propertyTypes         | mandatory |
| --------------------- | -------------------- | ------------------------ | --------------------- | --------- |
| :\`Department\`       | \[Department\]       | code                     | \[STRING NN\]         | TRUE      |
| :\`Department\`       | \[Department\]       | name                     | \[STRING NN\]         | TRUE      |
| :\`Program\`          | \[Program\]          | code                     | \[STRING NN\]         | TRUE      |
| :\`Program\`          | \[Program\]          | name                     | \[STRING NN\]         | TRUE      |
| :\`Program\`          | \[Program\]          | credits                  | \[INTEGER NN\]        | TRUE      |
| :\`Program\`          | \[Program\]          | degree                   | \[STRING NN\]         | TRUE      |
|                       | \[\]                 | null                     | null                  | FALSE     |
| :\`Course\`           | \[Course\]           | code                     | \[STRING NN\]         | TRUE      |
| :\`Course\`           | \[Course\]           | credits                  | \[INTEGER NN\]        | TRUE      |
| :\`Course\`           | \[Course\]           | level                    | \[INTEGER NN\]        | TRUE      |
| :\`Course\`           | \[Course\]           | title                    | \[STRING NN\]         | TRUE      |
| :\`Teacher\`          | \[Teacher\]          | title                    | \[STRING NN\]         | TRUE      |
| :\`Teacher\`          | \[Teacher\]          | lastName                 | \[STRING NN\]         | TRUE      |
| :\`Teacher\`          | \[Teacher\]          | firstName                | \[STRING NN\]         | TRUE      |
| :\`Teacher\`          | \[Teacher\]          | teacherId                | \[STRING NN\]         | TRUE      |
| :\`Teacher\`          | \[Teacher\]          | hiredYear                | \[INTEGER NN\]        | TRUE      |
| :\`Student\`          | \[Student\]          | lastName                 | \[STRING NN\]         | TRUE      |
| :\`Student\`          | \[Student\]          | firstName                | \[STRING NN\]         | TRUE      |
| :\`Student\`          | \[Student\]          | studentId                | \[STRING NN\]         | TRUE      |
| :\`Student\`          | \[Student\]          | startYear                | \[INTEGER NN\]        | TRUE      |
| :\`Student\`          | \[Student\]          | email                    | \[STRING NN\]         | TRUE      |
| :\`Room\`             | \[Room\]             | code                     | \[STRING NN\]         | TRUE      |
| :\`Room\`             | \[Room\]             | projector                | \[BOOLEAN NN\]        | TRUE      |
| :\`Room\`             | \[Room\]             | seats                    | \[INTEGER NN\]        | TRUE      |
| :\`Room\`             | \[Room\]             | building                 | \[STRING NN\]         | TRUE      |
| :\`Section\`          | \[Section\]          | mode                     | \[STRING NN\]         | TRUE      |
| :\`Section\`          | \[Section\]          | sectionCode              | \[STRING NN\]         | TRUE      |
| :\`Section\`          | \[Section\]          | term                     | \[STRING NN\]         | TRUE      |
| :\`Section\`          | \[Section\]          | capacity                 | \[INTEGER NN\]        | TRUE      |
| :\`Season\`           | \[Season\]           | url                      | \[STRING NN\]         | TRUE      |
| :\`Season\`           | \[Season\]           | year                     | \[INTEGER NN\]        | TRUE      |
| :\`Circuit\`          | \[Circuit\]          | name                     | \[STRING NN\]         | TRUE      |
| :\`Circuit\`          | \[Circuit\]          | circuitId                | \[STRING NN\]         | TRUE      |
| :\`Circuit\`          | \[Circuit\]          | locality                 | \[STRING NN\]         | TRUE      |
| :\`Circuit\`          | \[Circuit\]          | location                 | \[POINT NN\]          | TRUE      |
| :\`Circuit\`          | \[Circuit\]          | latitude                 | \[FLOAT NN\]          | TRUE      |
| :\`Circuit\`          | \[Circuit\]          | url                      | \[STRING NN\]         | TRUE      |
| :\`Circuit\`          | \[Circuit\]          | longitude                | \[FLOAT NN\]          | TRUE      |
| :\`Country\`          | \[Country\]          | name                     | \[STRING NN\]         | TRUE      |
| :\`Nationality\`      | \[Nationality\]      | name                     | \[STRING NN\]         | TRUE      |
| :\`Driver\`           | \[Driver\]           | code                     | \[STRING NN\]         | FALSE     |
| :\`Driver\`           | \[Driver\]           | familyName               | \[STRING NN\]         | TRUE      |
| :\`Driver\`           | \[Driver\]           | givenName                | \[STRING NN\]         | TRUE      |
| :\`Driver\`           | \[Driver\]           | url                      | \[STRING NN\]         | FALSE     |
| :\`Driver\`           | \[Driver\]           | permanentNumber          | \[INTEGER NN\]        | FALSE     |
| :\`Driver\`           | \[Driver\]           | fullName                 | \[STRING NN\]         | TRUE      |
| :\`Driver\`           | \[Driver\]           | driverId                 | \[STRING NN\]         | TRUE      |
| :\`Driver\`           | \[Driver\]           | dateOfBirth              | \[DATE NN\]           | FALSE     |
| :\`Constructor\`      | \[Constructor\]      | name                     | \[STRING NN\]         | TRUE      |
| :\`Constructor\`      | \[Constructor\]      | constructorId            | \[STRING NN\]         | TRUE      |
| :\`Constructor\`      | \[Constructor\]      | url                      | \[STRING NN\]         | TRUE      |
| :\`Status\`           | \[Status\]           | name                     | \[STRING NN\]         | TRUE      |
| :\`Race\`             | \[Race\]             | name                     | \[STRING NN\]         | TRUE      |
| :\`Race\`             | \[Race\]             | sprintStartsAt           | \[ZONED DATETIME NN\] | FALSE     |
| :\`Race\`             | \[Race\]             | startsAt                 | \[ZONED DATETIME NN\] | FALSE     |
| :\`Race\`             | \[Race\]             | thirdPracticeStartsAt    | \[ZONED DATETIME NN\] | FALSE     |
| :\`Race\`             | \[Race\]             | sprintDate               | \[DATE NN\]           | FALSE     |
| :\`Race\`             | \[Race\]             | sprintQualifyingStartsAt | \[ZONED DATETIME NN\] | FALSE     |
| :\`Race\`             | \[Race\]             | secondPracticeDate       | \[DATE NN\]           | FALSE     |
| :\`Race\`             | \[Race\]             | sprintShootoutStartsAt   | \[ZONED DATETIME NN\] | FALSE     |
| :\`Race\`             | \[Race\]             | sprintQualifyingDate     | \[DATE NN\]           | FALSE     |
| :\`Race\`             | \[Race\]             | raceId                   | \[STRING NN\]         | TRUE      |
| :\`Race\`             | \[Race\]             | secondPracticeStartsAt   | \[ZONED DATETIME NN\] | FALSE     |
| :\`Race\`             | \[Race\]             | url                      | \[STRING NN\]         | TRUE      |
| :\`Race\`             | \[Race\]             | firstPracticeDate        | \[DATE NN\]           | FALSE     |
| :\`Race\`             | \[Race\]             | thirdPracticeDate        | \[DATE NN\]           | FALSE     |
| :\`Race\`             | \[Race\]             | date                     | \[DATE NN\]           | TRUE      |
| :\`Race\`             | \[Race\]             | sprintShootoutDate       | \[DATE NN\]           | FALSE     |
| :\`Race\`             | \[Race\]             | round                    | \[INTEGER NN\]        | TRUE      |
| :\`Race\`             | \[Race\]             | season                   | \[INTEGER NN\]        | TRUE      |
| :\`Race\`             | \[Race\]             | qualifyingStartsAt       | \[ZONED DATETIME NN\] | FALSE     |
| :\`Race\`             | \[Race\]             | firstPracticeStartsAt    | \[ZONED DATETIME NN\] | FALSE     |
| :\`Race\`             | \[Race\]             | qualifyingDate           | \[DATE NN\]           | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | fastestLapNumber         | \[INTEGER NN\]        | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | fastestLapMillis         | \[INTEGER NN\]        | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | resultId                 | \[STRING NN\]         | TRUE      |
| :\`RaceResult\`       | \[RaceResult\]       | position                 | \[INTEGER NN\]        | TRUE      |
| :\`RaceResult\`       | \[RaceResult\]       | fastestLapTime           | \[STRING NN\]         | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | timeMillis               | \[INTEGER NN\]        | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | grid                     | \[INTEGER NN\]        | TRUE      |
| :\`RaceResult\`       | \[RaceResult\]       | fastestLapRank           | \[INTEGER NN\]        | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | laps                     | \[INTEGER NN\]        | TRUE      |
| :\`RaceResult\`       | \[RaceResult\]       | time                     | \[STRING NN\]         | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | points                   | \[FLOAT NN\]          | TRUE      |
| :\`RaceResult\`       | \[RaceResult\]       | fastestLapAvgSpeedKph    | \[FLOAT NN\]          | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | number                   | \[INTEGER NN\]        | FALSE     |
| :\`RaceResult\`       | \[RaceResult\]       | positionText             | \[STRING NN\]         | TRUE      |
| :\`SprintResult\`     | \[SprintResult\]     | fastestLapNumber         | \[INTEGER NN\]        | FALSE     |
| :\`SprintResult\`     | \[SprintResult\]     | fastestLapMillis         | \[INTEGER NN\]        | FALSE     |
| :\`SprintResult\`     | \[SprintResult\]     | resultId                 | \[STRING NN\]         | TRUE      |
| :\`SprintResult\`     | \[SprintResult\]     | position                 | \[INTEGER NN\]        | TRUE      |
| :\`SprintResult\`     | \[SprintResult\]     | fastestLapTime           | \[STRING NN\]         | FALSE     |
| :\`SprintResult\`     | \[SprintResult\]     | timeMillis               | \[INTEGER NN\]        | FALSE     |
| :\`SprintResult\`     | \[SprintResult\]     | grid                     | \[INTEGER NN\]        | TRUE      |
| :\`SprintResult\`     | \[SprintResult\]     | fastestLapRank           | \[INTEGER NN\]        | FALSE     |
| :\`SprintResult\`     | \[SprintResult\]     | laps                     | \[INTEGER NN\]        | TRUE      |
| :\`SprintResult\`     | \[SprintResult\]     | time                     | \[STRING NN\]         | FALSE     |
| :\`SprintResult\`     | \[SprintResult\]     | points                   | \[FLOAT NN\]          | TRUE      |
| :\`SprintResult\`     | \[SprintResult\]     | number                   | \[INTEGER NN\]        | TRUE      |
| :\`SprintResult\`     | \[SprintResult\]     | positionText             | \[STRING NN\]         | TRUE      |
| :\`QualifyingResult\` | \[QualifyingResult\] | position                 | \[INTEGER NN\]        | TRUE      |
| :\`QualifyingResult\` | \[QualifyingResult\] | q2                       | \[STRING NN\]         | FALSE     |
| :\`QualifyingResult\` | \[QualifyingResult\] | q1Millis                 | \[INTEGER NN\]        | FALSE     |
| :\`QualifyingResult\` | \[QualifyingResult\] | q2Millis                 | \[INTEGER NN\]        | FALSE     |
| :\`QualifyingResult\` | \[QualifyingResult\] | q3Millis                 | \[INTEGER NN\]        | FALSE     |
| :\`QualifyingResult\` | \[QualifyingResult\] | resultId                 | \[STRING NN\]         | TRUE      |
| :\`QualifyingResult\` | \[QualifyingResult\] | q1                       | \[STRING NN\]         | FALSE     |
| :\`QualifyingResult\` | \[QualifyingResult\] | q3                       | \[STRING NN\]         | FALSE     |
| :\`QualifyingResult\` | \[QualifyingResult\] | number                   | \[INTEGER NN\]        | TRUE      |
| :\`PitStop\`          | \[PitStop\]          | timeOfDay                | \[LOCAL TIME NN\]     | TRUE      |
| :\`PitStop\`          | \[PitStop\]          | lap                      | \[INTEGER NN\]        | TRUE      |
| :\`PitStop\`          | \[PitStop\]          | duration                 | \[STRING NN\]         | FALSE     |
| :\`PitStop\`          | \[PitStop\]          | pitStopId                | \[STRING NN\]         | TRUE      |
| :\`PitStop\`          | \[PitStop\]          | durationMillis           | \[INTEGER NN\]        | FALSE     |
| :\`PitStop\`          | \[PitStop\]          | stop                     | \[INTEGER NN\]        | TRUE      |
| :\`LapTime\`          | \[LapTime\]          | millis                   | \[INTEGER NN\]        | TRUE      |
| :\`LapTime\`          | \[LapTime\]          | lap                      | \[INTEGER NN\]        | TRUE      |
| :\`LapTime\`          | \[LapTime\]          | lapTimeId                | \[STRING NN\]         | TRUE      |
| :\`LapTime\`          | \[LapTime\]          | time                     | \[STRING NN\]         | TRUE      |
| :\`LapTime\`          | \[LapTime\]          | position                 | \[INTEGER NN\]        | TRUE      |
| :\`Faculty\`          | \[Faculty\]          | code                     | \[STRING NN\]         | TRUE      |
| :\`Faculty\`          | \[Faculty\]          | name                     | \[STRING NN\]         | TRUE      |
| :\`Faculty\`          | \[Faculty\]          | foundedYear              | \[INTEGER NN\]        | TRUE      |

Voici la traduction de ces questions journalistiques en requêtes Cypher.

Puisque notre modèle précédent était centré sur la Formule 1 (API Ergast/Jolpi), j'ai adapté certains termes (Coach \(\rightarrow\) Directeur d'écurie / Constructeur ; Match \(\rightarrow\) Course ; Équipe \(\rightarrow\) Constructeur) pour que ces requêtes soient exécutables sur votre base. Pour les concepts absents de l'API publique (Sponsors, Académies), j'inclus les relations théoriques que vous pourriez facilement ajouter à votre modèle.

*(Note : La question 3 et la 8 sont identiques dans votre liste, je les ai fusionnées).*

**1. Événements de la semaine, participants et résultats**

Cypher

MATCH (r:Race)\<-\[comp:COMPETED\_IN\]-(d:Driver)

// Filtre sur la semaine en cours (exemple de dates)

WHERE r.date \>= date('2023-01-01') AND r.date \<= date('2023-12-31')

RETURN r.name AS Evenement, r.date AS Date, d.name AS Athlete, comp.position AS Resultat

ORDER BY d.name, r.date , comp.position;

**2. Historique des confrontations directes (Head-to-head record)**

*En F1, tous les pilotes s'affrontent en même temps. La confrontation directe se mesure face au coéquipier (même voiture).*

Cypher

MATCH (d1:Driver)-\[df1:DROVE\_FOR {season: 2023}\]-\>(c:Constructor)\<-\[df2:DROVE\_FOR {season: 2023}\]-(d2:Driver)

WHERE d1.driverId \< d2.driverId

MATCH (d1)-\[r1:COMPETED\_IN\]-\>(race:Race {season: 2023})\<-\[r2:COMPETED\_IN\]-(d2)

RETURN d1.name AS Pilote1, d2.name AS Pilote2, c.name AS Equipe,

SUM(CASE WHEN r1.position \< r2.position THEN 1 ELSE 0 END) AS Victoires\_Pilote1,

SUM(CASE WHEN r2.position \< r1.position THEN 1 ELSE 0 END) AS Victoires\_Pilote2;

**3 & 8. Participants affrontant une ancienne équipe ou d'anciens coéquipiers**

Cypher

MATCH (d:Driver)-\[actuel:DROVE\_FOR {season: 2023}\]-\>(current\_team:Constructor)

MATCH (d)-\[passe:DROVE\_FOR\]-\>(former\_team:Constructor)

WHERE passe.season \< 2023 AND former\_team \<\> current\_team

RETURN DISTINCT d.name AS Pilote, current\_team.name AS Equipe\_Actuelle, former\_team.name AS Ancienne\_Equipe;

**4. Évolution dans les classements depuis la semaine précédente**

Cypher

MATCH (d:Driver)\<-\[:OF\_DRIVER\]-(s1:DRIVER\_STANDING {season: 2023, after\_round: 4})

MATCH (d)\<-\[:OF\_DRIVER\]-(s2:DRIVER\_STANDING {season: 2023, after\_round: 5})

RETURN d.name AS Pilote,

s1.position AS Ancien\_Rang,

s2.position AS Nouveau\_Rang,

(s1.position - s2.position) AS Places\_Gagnees

ORDER BY Places\_Gagnees DESC;

**5. Athlètes ayant partagé le même coach (ou directeur d'écurie) à la même période**

Cypher

MATCH (d1:Driver)-\[df1:DROVE\_FOR\]-\>(c:Constructor)\<-\[df2:DROVE\_FOR\]-(d2:Driver)

WHERE d1.driverId \< d2.driverId AND df1.season = df2.season

RETURN d1.name AS Pilote1, d2.name AS Pilote2, c.name AS Equipe, df1.season AS Saison

ORDER BY Saison DESC;

**6. Événements à venir impliquant des participants suivis par la rédaction**

*Nécessite un nœud :Newsroom ou un label :Followed.*

Cypher

MATCH (d:Driver:FollowedByNewsroom)-\[:COMPETED\_IN\]-\>(r:Race)

WHERE r.date \> date() // Courses dans le futur

RETURN r.name AS Course, r.date AS Date, collect(d.name) AS Pilotes\_Suivis

ORDER BY r.date ASC;

**7. Meilleures performances contre les adversaires les mieux classés au moment du match**

*En F1 : Qui a gagné la course alors que le leader du championnat était présent et ne l'a pas gagnée ?*

Cypher

MATCH (leader:Driver)\<-\[:OF\_DRIVER\]-(ds:DRIVER\_STANDING {position: 1})

MATCH (r:Race {season: ds.season, round: ds.after\_round + 1}) // La course suivante

MATCH (d:Driver)-\[comp:COMPETED\_IN {position: 1}\]-\>(r)

WHERE d \<\> leader // Le vainqueur n'est pas le leader

RETURN d.name AS Vainqueur, count(r) AS Victoires\_Face\_Au\_Leader

ORDER BY Victoires\_Face\_Au\_Leader DESC;

**9. Transferts ou changements annoncés et leur date d'effet**

Cypher

MATCH (d:Driver)-\[df1:DROVE\_FOR {season: 2023}\]-\>(c1:Constructor)

MATCH (d)-\[df2:DROVE\_FOR {season: 2024}\]-\>(c2:Constructor)

WHERE c1 \<\> c2

RETURN d.name AS Pilote, c1.name AS Ancienne\_Equipe, c2.name AS Nouvelle\_Equipe, 2024 AS Saison\_Effet;

**10. Identification des points de défaillance (Quels joueurs sont déconnectés si on retire un coach/équipe)**

*Utilisation des algorithmes de théorie des graphes (Graph Data Science) pour trouver les "Articulation Points" (nœuds dont la suppression brise le graphe en plusieurs morceaux isolés).*

Cypher

CALL gds.alpha.spanningTree.minimum('MonGrapheSports', {

startNodeId: id(n),

weightProperty: 'weight'

}) // En mode analytique pur, Neo4j identifie les nœuds-ponts.

*Version Cypher classique pour trouver un coach qui est l'unique lien entre deux joueurs :*

Cypher

MATCH (d1:Driver)-\[:COACHED\_BY\]-\>(c:Coach)\<-\[:COACHED\_BY\]-(d2:Driver)

WHERE NOT (d1)-\[\*\]-(d2) // Aucun autre chemin n'existe entre eux

RETURN c.name AS Point\_Central, d1.name, d2.name;

**11. Joueurs connectés indirectement via leur parcours (sans académie ni coach commun)**

*Trouver un chemin de relations d'une longueur exacte (ex: 3 sauts) en excluant les relations directes de type Coach/Académie.*

Cypher

MATCH p = shortestPath((d1:Driver)-\[:DROVE\_FOR\*3..5\]-(d2:Driver))

WHERE d1 \<\> d2

AND NOT (d1)-\[:TRAINED\_AT\]-\>()\<-\[:TRAINED\_AT\]-(d2)

AND d1.driverId \< d2.driverId

RETURN d1.name, d2.name, \[n IN nodes(p) | n.name\] AS Chemin

LIMIT 10;

**12. Coachs connectant des joueurs d'académies différentes**

Cypher

MATCH (a1:Academy)\<-\[:TRAINED\_AT\]-(d1:Driver)-\[:COACHED\_BY\]-\>(c:Coach)

MATCH (c)\<-\[:COACHED\_BY\]-(d2:Driver)-\[:TRAINED\_AT\]-\>(a2:Academy)

WHERE a1 \<\> a2 AND d1.driverId \< d2.driverId

RETURN c.name AS Coach, d1.name, a1.name, d2.name, a2.name;

**13. Équipes connectées par de multiples chemins indépendants (coach, sponsor, ancien coéquipier)**

Cypher

MATCH (t1:Constructor)-\[r\*1..2\]-(t2:Constructor)

WHERE t1.constructorId \< t2.constructorId

WITH t1, t2, count(DISTINCT r) AS nb\_connexions, collect(r) AS types\_connexions

WHERE nb\_connexions \>= 3

RETURN t1.name, t2.name, nb\_connexions;

**14. Liens documentés (max 3 intermédiaires) entre décideurs, dirigeants et sponsors**

Cypher

MATCH p = (f:FederationOfficial)-\[\*1..3\]-(s:Sponsor)

// On s'assure qu'un dirigeant d'équipe fait partie du chemin

WHERE any(n IN nodes(p) WHERE n:TeamExecutive)

RETURN f.name AS Officiel, s.name AS Sponsor, \[n IN nodes(p) | labels(n)\[0\] + ':' + n.name\] AS Parcours;

**15. Réseaux partagés entre les champions des 10 dernières années (sans équipe commune directe)**

Cypher

MATCH (c1:Driver {is\_champion: true}), (c2:Driver {is\_champion: true})

WHERE c1.driverId \< c2.driverId

// Chemin le plus court passant par des équipes, coachs ou sponsors, mais longueur \> 2 (pas la même équipe)

MATCH p = shortestPath((c1)-\[\*2..4\]-(c2))

RETURN c1.name AS Champion1, c2.name AS Champion2, length(p) AS Degres\_Separation,

\[n IN nodes(p) | n.name\] AS Entites\_Communes;

**16. Historique partagé et connexions indirectes entre deux adversaires précis**

MATCH (d:Driver)

where d.fullName = 'Lewis Hamilton'

RETURN properties(d) AS Tous\_Les\_Attributs

{

code: "HAM",

driverId: "hamilton",

permanentNumber: 44,

givenName: "Lewis",

familyName: "Hamilton",

fullName: "Lewis Hamilton",

dateOfBirth: 1985-01-07,

url: "http://en.wikipedia.org/wiki/Lewis\_Hamilton"

}

MATCH (d:Driver)

where d.fullName = 'Max Verstappen'

RETURN properties(d) AS Tous\_Les\_Attributs

{

code: "VER",

driverId: "max\_verstappen",

permanentNumber: 3,

familyName: "Verstappen",

givenName: "Max",

fullName: "Max Verstappen",

dateOfBirth: 1997-09-30,

url: "http://en.wikipedia.org/wiki/Max\_Verstappen"

}

Cypher

MATCH (d1:Driver { fullName: "Lewis Hamilton"}), (d2:Driver { fullName: "Max Verstappen"})

// allShortestPaths trouve TOUTES les connexions les plus courtes possibles (ex: ingénieurs partagés, anciens coéquipiers en commun)

RETURN \[n IN nodes(paths) | coalesce(n.fullName, n.name, labels(n)\[0\])\] AS Connexion\_Commune,

length(paths) AS Distance;

MATCH paths = allShortestPaths(

(d1:Driver {fullName: "Lewis Hamilton"})-\[\*1..5\]-(d2:Driver {fullName: "Max Verstappen"})

)

RETURN

\[n IN nodes(paths) | coalesce(n.fullName, n.name, labels(n)\[0\])\] AS Nodes,

\[r IN relationships(paths) | type(r)\] AS Relations,

length(paths) AS Distance;

MATCH paths = allShortestPaths((d1)-\[\*\]-(d2))

RETURN \[n IN nodes(paths) | n.name\] AS Connexion\_Commune, length(paths) AS Distance;

MATCH paths = allShortestPaths(

(d1:Driver {fullName: "Lewis Hamilton"})-\[\*1..5\]-(d2:Driver {fullName: "Max Verstappen"})

)

RETURN reduce(

// On construit les propriétés du premier nœud

output = labels(d1)\[0\] + " {" + reduce(s="", k IN keys(d1) | s + " " + k + ": " + toString(d1\[k\]) + "\\n") + "}",

// On itère sur le reste du chemin

i IN range(0, length(paths)-1) |

output + "\\nRelation { ""Relation"": ""-\[" + type(relationships(paths)\[i\]) + "\]-""\\n" +

labels(nodes(paths)\[i+1\])\[0\] + " {" +

reduce(s="", k IN keys(nodes(paths)\[i+1\]) | s + " " +k + ": " + toString(nodes(paths)\[i+1\]\[k\]) + "\\n") + "}"

) AS Full\_Path\_Description,

length(paths) AS Distance;

MATCH paths = allShortestPaths(

(d1:Driver {fullName: "Lewis Hamilton"})-\[\*1..5\]-(d2:Driver {fullName: "Max Verstappen"})

)

RETURN reduce(

// On construit les propriétés du premier nœud

output = labels(d1)\[0\] + " {\\n" + reduce(s="", k IN keys(d1) | s + " " + k + ": " + toString(d1\[k\]) + ",\\n") + "}",

// On itère sur le reste du chemin

i IN range(0, length(paths)-1) |

output + "\\nRelation{\\n " + type(relationships(paths)\[i\]) + ":\\n {\\n " +

labels(nodes(paths)\[i+1\])\[0\] + ":\\n {\\n" +

reduce(s="", k IN keys(nodes(paths)\[i+1\]) | s + " " +k + ": " + toString(nodes(paths)\[i+1\]\[k\]) + ",\\n") + " }\\n }\\n }"

) AS Full\_Path\_Description,

length(paths) AS Distance;
