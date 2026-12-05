# L5 — Protocole de mesure

## Environnement et données

Mesures réalisées le 5 décembre 2026 avec SQL Developer, sur Oracle Free dans le conteneur Docker `oracle-bdd`.

- Schéma : `PROJET_MULTISITE`.
- Service : `FREEPDB1`.
- Lot étudié : **26**.
- Données brutes : 4 salles, 20 467 lignes d’usagers, 28 571 ressources et 365 069 opérations.
- Opérations valides : **364 516**, dont **336 092 confirmées**.

Les sources brutes sont conservées. Les requêtes utilisent les vues de validation.

## Requêtes étudiées

| Requête | Objectif |
|---|---|
| Q03 | Trouver les personnes sans réservation valide |
| Q04 | Trouver les personnes ayant réservé dans chacun des trois sites opérationnels |
| Q09 | Trouver les personnes dont la dépense confirmée dépasse la moyenne |

Les requêtes affichent au maximum vingt lignes. Pour Q03, le résultat vide est attendu sur ce lot.

## Déroulement

1. Vérifier les index et l’absence de la vue matérialisée avant optimisation.
2. Exécuter les requêtes initiales et conserver leurs résultats.
3. Recueillir trois passages avec `07_stats_execution.sql`.
4. Créer et contrôler `MV_DEPENSES_CONFIRMEES`.
5. Créer les cinq index de `04_optimisations_indexes.sql`.
6. Recueillir trois passages avec `08_stats_optimises.sql`.
7. Comparer les résultats, les temps et les plans réels.

Chaque fichier est exécuté entièrement avec F5 et le lot 26.

## Indicateurs

- Temps écoulé affiché pour chaque requête, hors requête d’affichage du plan.
- Médiane de trois passages.
- Plan réel obtenu avec `gather_plan_statistics` et `DBMS_XPLAN.DISPLAY_CURSOR`.
- `Buffers` : lectures logiques, relevées sur la ligne `SELECT STATEMENT`.
- `Reads` : lectures physiques lorsqu’elles sont affichées.

Les compteurs des différentes lignes du plan ne sont pas additionnés : cela compterait plusieurs fois certains accès.

## Correction des conversions numériques

Les essais avec `L5_LECTURE` ont révélé une dépendance des conversions aux paramètres numériques de la session.

Les conversions de `validate_data.sql` ont été corrigées avec un format et un paramètre NLS explicites. Les contrôles C1 à C9 sont restés identiques et les statistiques sont désormais correctes sous le format numérique français.

Après cette correction :
- la vue matérialisée a été recompilée et vérifiée ;
- une nouvelle série de trois passages optimisés a été effectuée.

Cette série est présentée séparément. Elle ne constitue pas une comparaison isolant uniquement l’effet des index, puisque la définition des vues a changé.

## Limites

Les mesures incluent les effets du cache, du client et de la charge locale. Les caches n’ont pas été vidés.

Trois passages donnent une indication sur cet environnement ; ils ne constituent pas une garantie de performance en production.

Les lectures physiques ne sont pas affichées dans les plans optimisés collectés. Leur absence d’affichage n’est pas assimilée à zéro.

## Preuves

Captures disponibles dans le dépôt :

- [L5_stats_initiales_passage_2.png](../../preuves/L5_stats_initiales_passage_2.png)

Les résultats détaillés sont retranscrits à partir des sorties SQL Developer observées pendant les essais. Toutes ces sorties ne disposent pas d’une capture conservée dans le dépôt.
