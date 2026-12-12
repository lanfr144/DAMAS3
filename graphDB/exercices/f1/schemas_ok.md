# Modèle relationnel équivalent au graphe Neo4j

Traduction, table par table, du graphe chargé par charger.py. Chaque table correspond à une étiquette de nœud ou à une relation porteuse de propriétés. Les noms de colonnes reprennent les propriétés du graphe en snake\_case.

> *(Diagramme du modèle : voir `graphDB/docs/modele-relationnel.png`, image non recopiée ici.)*

> *(Diagramme du modèle : voir `graphDB/docs/modele-relationnel.png`, image non recopiée ici.)*

##

## Correspondance graphe → tables

<table>
<tbody>
<tr class="odd">
<td>Graphe Neo4j</td>
<td>Relationnel</td>
</tr>
<tr class="even">
<td><p>Nœud</p>
<p>Season</p>
<p>,</p>
<p>Circuit</p>
<p>,</p>
<p>Country</p>
<p>,</p>
<p>Nationality</p>
<p>,</p>
<p>Driver</p>
<p>,</p>
<p>Constructor</p>
<p>,</p>
<p>Status</p>
<p>,</p>
<p>Race</p></td>
<td>Une table chacun, clé primaire = clé d'unicité du graphe</td>
</tr>
<tr class="odd">
<td><p>Relation un-à-un ou plusieurs-à-un (</p>
<p>IN_SEASON</p>
<p>,</p>
<p>HELD_AT</p>
<p>,</p>
<p>LOCATED_IN</p>
<p>,</p>
<p>HAS_NATIONALITY</p>
<p>)</p></td>
<td>Clé étrangère dans la table de départ</td>
</tr>
<tr class="even">
<td><p>Nœuds n-aires</p>
<p>RaceResult</p>
<p>,</p>
<p>SprintResult</p>
<p>,</p>
<p>QualifyingResult</p></td>
<td><p>Tables de résultats ; leurs relations</p>
<p>IN_RACE</p>
<p>,</p>
<p>OF_DRIVER</p>
<p>,</p>
<p>FOR_CONSTRUCTOR</p>
<p>,</p>
<p>WITH_STATUS</p>
<p>deviennent des clés étrangères</p></td>
</tr>
<tr class="odd">
<td><p>PitStop</p>
<p>,</p>
<p>LapTime</p></td>
<td><p>Tables à clé primaire composite</p>
<p>(race_id, driver_id, stop)</p>
<p>ou</p>
<p>(race_id, driver_id, lap)</p>
<p>, qui remplace la clé texte concaténée du graphe</p></td>
</tr>
<tr class="even">
<td><p>Relation</p>
<p>DROVE_FOR {season}</p></td>
<td><p>Table d'association</p>
<p>driver_constructor_season</p></td>
</tr>
<tr class="odd">
<td><p>Relations</p>
<p>RANKED_IN</p>
<p>(pilote, constructeur)</p></td>
<td><p>Tables</p>
<p>driver_standing</p>
<p>et</p>
<p>constructor_standing</p>
<p>, une ligne par saison</p></td>
</tr>
<tr class="even">
<td><p>Propriétés</p>
<p>firstPracticeDate</p>
<p>,</p>
<p>qualifyingStartsAt</p>
<p>… de</p>
<p>Race</p></td>
<td><p>Table</p>
<p>race_session</p>
<p>, une ligne par séance : 14 colonnes souvent vides deviennent des lignes présentes seulement quand la séance existe</p></td>
</tr>
</tbody>
</table>

## Différences assumées

  - **Clés des résultats** : result\_id reste une clé texte de substitution. La clé naturelle (race\_id, number, driver\_id) ne peut pas servir de clé primaire, car number est absent pour six engagés forfaits (1961-1963). Une contrainte UNIQUE (race\_id, number, driver\_id) reste possible, puisque les NULL ne s'y comparent pas.

  - **Point géographique** : Circuit.location (type POINT) n'existe pas en SQL standard. Restent latitude et longitude, ou une colonne geography(Point) sous PostGIS.

  - **Contraintes que Neo4j Community n'impose pas** : la cardinalité « exactement une course, un pilote, une écurie par résultat », vérifiée après coup par charger.py, devient ici des clés étrangères NOT NULL, imposées par le moteur.
