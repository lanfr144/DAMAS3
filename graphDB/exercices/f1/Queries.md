| Lycée des Arts et Métiers  |
| -------------------------- |
| Exercices DAMAS3           |
| \[Sous-titre du document\] |

<table>
<tbody>
<tr class="odd">
<td><p>Lange François</p>
<p>2026-10-26</p>
<p>[Date]</p></td>
</tr>
</tbody>
</table>

# Table of Contents

[Q1: 3](#q1)

[Q2: 5](#q2)

[Q3 6](#q3)

[Q4: 7](#q4)

[Q5: 8](#q5)

[Q6: 9](#q6)

[Q7: 10](#q7)

[Q8: 11](#q8)

[Q9: 12](#q9)

[Q10: 13](#q10)

[Q11: 14](#q11)

[Q12: 15](#q12)

[Q13 16](#q13)

[Q14: 17](#q14)

[Q15: 18](#q15)

[Q16: 19](#q16)

# Q1:

MATCH (r:Race)-\[:HELD\_AT\]-\>(c:Circuit)

WHERE r.date \>= $debut AND r.date \<= $fin AND EXISTS { (r)\<-\[:IN\_RACE\]-(:RaceResult) }

MATCH (r)\<-\[:IN\_RACE\]-(v:RaceResult {position: 1})-\[:OF\_DRIVER\]-\>(vainqueur:Driver)

CALL (r) {

MATCH (d:Driver)\<-\[:OF\_DRIVER\]-(x)-\[:IN\_RACE\]-\>(p:Race {season: r.season})

WHERE (x:RaceResult OR x:SprintResult) AND p.round \<= r.round

WITH d, sum(x.points) AS apres,

sum(CASE WHEN p.round \< r.round THEN x.points ELSE 0 END) AS avant

ORDER BY avant DESC

WITH collect({pilote: d.fullName, apres: apres}) AS classement

UNWIND classement AS ligne

WITH classement\[0\].pilote AS leader\_avant, ligne

ORDER BY ligne.apres DESC

RETURN leader\_avant, collect(ligne.pilote)\[0\] AS leader\_apres

}

WITH r, c, v, vainqueur, leader\_avant, leader\_apres,

NOT EXISTS {

MATCH (vainqueur)\<-\[:OF\_DRIVER\]-(:RaceResult {position: 1})-\[:IN\_RACE\]-\>(avant:Race)

WHERE avant.date \< r.date

} AS premiere\_victoire,

COUNT { (r)\<-\[:IN\_RACE\]-(x:RaceResult) WHERE x.positionText \<\> toString(x.position) } AS abandons

WITH r, c, vainqueur, v, leader\_apres, abandons,

\[f IN \[

CASE WHEN premiere\_victoire THEN 'première victoire de ' + vainqueur.fullName END,

CASE WHEN v.grid \>= $depart\_lointain THEN 'victoire partie de la ' + toString(v.grid) + 'e place' END,

CASE WHEN r.round \> 1 AND leader\_avant \<\> leader\_apres

THEN 'nouveau leader du championnat : ' + leader\_apres + ' (avant : ' + leader\_avant + ')' END,

CASE WHEN abandons \>= $abandons\_nombreux THEN toString(abandons) + ' pilotes non classés' END

\] WHERE f IS NOT NULL\] AS faits\_marquants

RETURN r.raceId AS course, r.name AS grand\_prix, c.name AS circuit, r.date AS date,

vainqueur.fullName + ' (départ ' + toString(v.grid) + 'e)' AS vainqueur,

faits\_marquants, leader\_apres AS leader\_du\_championnat,

COLLECT {

MATCH (r)\<-\[:IN\_RACE\]-(x:RaceResult)-\[:OF\_DRIVER\]-\>(d:Driver),

(x)-\[:FOR\_CONSTRUCTOR\]-\>(k:Constructor), (x)-\[:WITH\_STATUS\]-\>(st:Status)

WITH x, d, k, st ORDER BY x.position

RETURN x.positionText + ' ' + d.fullName + ' (' + k.name + ') ' + toString(x.points) + ' pt, ' + st.name

} AS participants\_et\_resultats,

COLLECT {

MATCH (r)\<-\[:IN\_RACE\]-(x:SprintResult)-\[:OF\_DRIVER\]-\>(d:Driver)

WITH x, d ORDER BY x.position

RETURN x.positionText + ' ' + d.fullName + ' ' + toString(x.points) + ' pt'

} AS sprint

ORDER BY size(faits\_marquants) DESC, r.date DESC

# Q2:

MATCH (d:Driver)-\[:DROVE\_FOR {season: $saison\_grille}\]-\>(:Constructor)

WITH collect(DISTINCT d) AS grille

UNWIND grille AS a

UNWIND grille AS b

WITH a, b

WHERE a.driverId \< b.driverId

AND ($a IS NULL OR $a IN \[a.driverId, b.driverId\])

AND ($b IS NULL OR $b IN \[a.driverId, b.driverId\])

MATCH (a)\<-\[:OF\_DRIVER\]-(ra:RaceResult)-\[:IN\_RACE\]-\>(r:Race)\<-\[:IN\_RACE\]-(rb:RaceResult)-\[:OF\_DRIVER\]-\>(b)

WHERE r.date \< $date\_ref

WITH a, b, count(r) AS courses, max(r.date) AS derniere\_fois,

sum(CASE WHEN ra.position \< rb.position THEN 1 ELSE 0 END) AS devant\_a,

sum(CASE WHEN rb.position \< ra.position THEN 1 ELSE 0 END) AS devant\_b

RETURN $course\_ref AS prochaine\_course, a.fullName AS pilote\_a, b.fullName AS pilote\_b,

courses, devant\_a, devant\_b, derniere\_fois

ORDER BY courses DESC, pilote\_a

LIMIT 25

# Q3

MATCH (d:Driver)-\[:DROVE\_FOR {season: $saison\_grille}\]-\>(actuelle:Constructor)

WITH d, actuelle,

COLLECT {

MATCH (d)-\[p:DROVE\_FOR\]-\>(k:Constructor)

WHERE p.season \< $saison\_grille AND k \<\> actuelle

AND EXISTS { (k)\<-\[:DROVE\_FOR {season: $saison\_grille}\]-(:Driver) }

RETURN DISTINCT k.name

} AS anciennes\_ecuries\_adverses,

COLLECT {

MATCH (d)-\[p:DROVE\_FOR\]-\>(k:Constructor)\<-\[q:DROVE\_FOR\]-(t:Driver)

WHERE p.season = q.season AND p.season \< $saison\_grille AND t \<\> d

AND EXISTS { (t)-\[:DROVE\_FOR {season: $saison\_grille}\]-\>(:Constructor) }

AND NOT EXISTS { (t)-\[:DROVE\_FOR {season: $saison\_grille}\]-\>(actuelle) }

RETURN DISTINCT t.fullName

} AS anciens\_coequipiers\_adverses

WHERE size(anciennes\_ecuries\_adverses) \> 0 OR size(anciens\_coequipiers\_adverses) \> 0

RETURN $course\_ref AS course, d.fullName AS pilote, actuelle.name AS ecurie,

anciennes\_ecuries\_adverses, anciens\_coequipiers\_adverses

ORDER BY pilote

# Q4:

MATCH (r:Race {season: $saison})

WHERE EXISTS { (r)\<-\[:IN\_RACE\]-(:RaceResult) }

WITH max(r.round) AS derniere

UNWIND \[derniere - 1, derniere\] AS manche

MATCH (d:Driver)\<-\[:OF\_DRIVER\]-(x)-\[:IN\_RACE\]-\>(r:Race {season: $saison})

WHERE (x:RaceResult OR x:SprintResult) AND r.round \<= manche

WITH derniere, manche, d, sum(x.points) AS points,

collect(CASE WHEN x:RaceResult AND x.positionText = toString(x.position) THEN x.position END) AS places

WITH derniere, manche, d, points,

\[i IN range(1, 40) | size(\[p IN places WHERE p = i\])\] AS decompte

ORDER BY manche, points DESC, decompte DESC

WITH derniere, manche, collect({pilote: d, points: points}) AS classement

UNWIND range(0, size(classement) - 1) AS i

WITH derniere, manche, classement\[i\].pilote AS d, i + 1 AS rang, classement\[i\].points AS points

WITH d, derniere,

max(CASE WHEN manche = derniere - 1 THEN rang END) AS rang\_avant,

max(CASE WHEN manche = derniere THEN rang END) AS rang\_apres,

max(CASE WHEN manche = derniere THEN points END) AS points

OPTIONAL MATCH (d)-\[off:RANKED\_IN\]-\>(:Season {year: $saison})

WHERE off.afterRound = derniere

RETURN derniere AS apres\_manche, d.fullName AS pilote, rang\_avant, rang\_apres,

rang\_avant - rang\_apres AS places\_gagnees, points, off.position AS rang\_officiel

ORDER BY rang\_apres

# Q5:

MATCH (a:Driver)-\[t:TEAMMATE\_OF\]-\>(b:Driver)

WHERE EXISTS { (a)-\[:DROVE\_FOR {season: $saison}\]-\>(:Constructor) }

AND EXISTS { (b)-\[:DROVE\_FOR {season: $saison}\]-\>(:Constructor) }

RETURN a.fullName AS pilote\_a, b.fullName AS pilote\_b, t.constructors AS encadrement\_commun,

t.firstSeason AS de, t.lastSeason AS jusqu\_a, t.seasonCount AS saisons

ORDER BY saisons DESC, de

LIMIT 25

# Q6:

\--

# Q7:

MATCH (r:Race)

WHERE r.season \>= $de AND r.season \<= $a AND r.round \> 1

AND EXISTS { (r)\<-\[:IN\_RACE\]-(:RaceResult) }

CALL (r) {

MATCH (f:Driver)\<-\[:OF\_DRIVER\]-(x)-\[:IN\_RACE\]-\>(p:Race {season: r.season})

WHERE (x:RaceResult OR x:SprintResult) AND p.round \< r.round

WITH f, sum(x.points) AS points

ORDER BY points DESC

LIMIT $top

RETURN collect(f) AS favoris

}

MATCH (r)\<-\[:IN\_RACE\]-(moi:RaceResult)-\[:OF\_DRIVER\]-\>(d:Driver)

UNWIND favoris AS f

WITH r, d, moi, f WHERE f \<\> d

MATCH (r)\<-\[:IN\_RACE\]-(lui:RaceResult)-\[:OF\_DRIVER\]-\>(f)

WITH d, count(\*) AS duels, sum(CASE WHEN moi.position \< lui.position THEN 1 ELSE 0 END) AS gagnes

WHERE duels \>= $duels\_min

RETURN d.fullName AS pilote, duels, gagnes, round(100.0 \* gagnes / duels, 1) AS pct\_gagnes

ORDER BY pct\_gagnes DESC, duels DESC

LIMIT 15

# Q8:

\=Q3:

# Q9:

MATCH (d:Driver)-\[n:DROVE\_FOR {season: $saison}\]-\>(nouvelle:Constructor)

WHERE NOT EXISTS { (d)-\[:DROVE\_FOR {season: $saison - 1}\]-\>(nouvelle) }

WITH d, nouvelle,

COLLECT { MATCH (d)-\[:DROVE\_FOR {season: $saison - 1}\]-\>(k:Constructor) RETURN k.name } AS ecuries\_saison\_precedente,

COLLECT {

MATCH (d)\<-\[:OF\_DRIVER\]-(x)-\[:FOR\_CONSTRUCTOR\]-\>(nouvelle), (x)-\[:IN\_RACE\]-\>(r:Race {season: $saison})

WHERE x:RaceResult OR x:QualifyingResult OR x:SprintResult

RETURN r ORDER BY r.date LIMIT 1

} AS premiere

RETURN d.fullName AS pilote, ecuries\_saison\_precedente AS depuis, nouvelle.name AS vers,

premiere\[0\].name AS effectif\_au\_grand\_prix, premiere\[0\].date AS effectif\_le,

CASE WHEN size(ecuries\_saison\_precedente) = 0 THEN 'absent la saison précédente' END AS remarque

ORDER BY effectif\_le, pilote

# Q10:

MATCH (k:Constructor {constructorId: $ecurie})

RETURN k.name AS ecurie,

COLLECT {

MATCH (d:Driver)-\[:DROVE\_FOR\]-\>(k)

WHERE NOT EXISTS { (d)-\[:DROVE\_FOR\]-\>(autre:Constructor) WHERE autre \<\> k }

RETURN DISTINCT d.fullName

} AS pilotes\_isoles,

COUNT {

MATCH (a:Driver)-\[p:DROVE\_FOR\]-\>(k)\<-\[q:DROVE\_FOR\]-(b:Driver)

WHERE p.season = q.season AND a.driverId \< b.driverId

AND NOT EXISTS {

MATCH (a)-\[p2:DROVE\_FOR\]-\>(k2:Constructor)\<-\[q2:DROVE\_FOR\]-(b)

WHERE k2 \<\> k AND p2.season = q2.season

}

RETURN DISTINCT a, b

} AS binomes\_defaits

# Q11:

MATCH (a:Driver {driverId: $pilote})-\[:TEAMMATE\_OF\]-(m:Driver)-\[:TEAMMATE\_OF\]-(b:Driver)

WHERE b \<\> a AND NOT EXISTS { (a)-\[:TEAMMATE\_OF\]-(b) }

WITH b, collect(DISTINCT m.fullName) AS par\_l\_intermediaire\_de

RETURN b.fullName AS pilote\_relie, size(par\_l\_intermediaire\_de) AS intermediaires, par\_l\_intermediaire\_de

ORDER BY intermediaires DESC, pilote\_relie

LIMIT 25

# Q12:

Couverture : NON COUVERTE. Même en remplaçant l'entraîneur par l'écurie, il faudrait les académies de pilotes : absentes de la source, et quasi vides dans Wikidata (deux membres recensés pour la Red Bull Junior Team, le 17 octobre 2026).

# Q13

MATCH (k1:Constructor)\<-\[:DROVE\_FOR\]-(d:Driver)-\[:DROVE\_FOR\]-\>(k2:Constructor)

WHERE k1.constructorId \< k2.constructorId

WITH k1, k2, collect(DISTINCT d.fullName) AS pilotes

WHERE size(pilotes) \>= $chemins\_min

RETURN k1.name AS ecurie\_1, k2.name AS ecurie\_2, size(pilotes) AS chemins\_independants, pilotes

ORDER BY chemins\_independants DESC

LIMIT 20

# Q14:

Couverture : NON COUVERTE. Ni fédération, ni dirigeants, ni sponsors dans la source.

# Q15:

MATCH (c:Driver)-\[k:RANKED\_IN\]-\>(s:Season)

WHERE k.position = 1 AND s.year \< date().year AND s.year \>= date().year - $saisons

WITH collect(DISTINCT c) AS champions

UNWIND champions AS a

UNWIND champions AS b

WITH a, b WHERE a.driverId \< b.driverId

OPTIONAL MATCH ch = shortestPath((a)-\[:TEAMMATE\_OF\*..10\]-(b))

RETURN a.fullName AS champion\_a, b.fullName AS champion\_b,

EXISTS { (a)-\[:DROVE\_FOR\]-\>(:Constructor)\<-\[:DROVE\_FOR\]-(b) } AS meme\_ecurie\_un\_jour,

length(ch) - 1 AS intermediaires,

\[n IN nodes(ch) | n.fullName\] AS chaine\_de\_coequipiers

ORDER BY intermediaires, champion\_a

# Q16:

MATCH (a:Driver {driverId: $a}), (b:Driver {driverId: $b})

OPTIONAL MATCH ch = shortestPath((a)-\[:TEAMMATE\_OF\*..10\]-(b))

RETURN a.fullName AS pilote\_a, b.fullName AS pilote\_b,

COLLECT { MATCH (a)-\[t:TEAMMATE\_OF\]-(b) UNWIND t.seasons AS saison RETURN saison } AS coequipiers\_en,

COLLECT { MATCH (a)-\[:DROVE\_FOR\]-\>(k:Constructor)\<-\[:DROVE\_FOR\]-(b) RETURN DISTINCT k.name } AS ecuries\_communes,

COLLECT { MATCH (a)-\[:TEAMMATE\_OF\]-(t:Driver)-\[:TEAMMATE\_OF\]-(b) RETURN DISTINCT t.fullName } AS coequipiers\_communs,

\[n IN nodes(ch) | n.fullName\] AS chaine\_de\_coequipiers
