# L4 — Package de réservation

## Objectif

PKG_RESERVATION permet de créer un groupe de réservations, éventuellement réparties sur plusieurs sites, dans une même transaction.

La procédure CREER_GROUPE reçoit un identifiant de groupe et une collection d’opérations. Toutes les opérations sont insérées, ou l’ensemble des insertions réalisées par cet appel est annulé.

## Interface

Le package expose :

- T_OPERATION_SAISIE : enregistrement contenant les informations d’une opération ;
- T_LISTE_OPERATIONS : collection associative de ces enregistrements ;
- CREER_GROUPE : procédure de création du groupe et de ses opérations.

Chaque opération contient son identifiant, l’usager, la ressource, la date d’exécution, le nombre de places, le montant et le statut.

## Déroulement

1. Poser un SAVEPOINT pour délimiter le travail de l’appel.
2. Vérifier l’identifiant du groupe, son absence en base et la présence d’opérations.
3. Vérifier les champs obligatoires, les places positives, le montant non négatif et le statut.
4. Recenser les ressources concernées.
5. Verrouiller leurs lignes avec SELECT FOR UPDATE, dans un ordre stable.
6. Contrôler les dates et additionner les places confirmées demandées pour chaque ressource.
7. Ajouter les places déjà engagées par les opérations valides confirmées.
8. Refuser le groupe si une capacité serait dépassée.
9. Insérer le groupe et toutes ses opérations.

Une erreur provoque un ROLLBACK TO SAVEPOINT, puis est retransmise à l’appelant.

## Gestion de la transaction

La procédure ne fait aucun COMMIT. L’appelant décide de valider ou d’annuler sa transaction.

Le retour au SAVEPOINT annule le travail du seul appel en échec. Il conserve les modifications antérieures de l’appelant.

Les traces produites par le déclencheur d’audit suivent les mêmes règles transactionnelles.

## Capacité et concurrence

Les ressources sont verrouillées avant le calcul des places disponibles. Une deuxième session utilisant le même protocole attend la libération des ressources.

Après l’attente, elle contrôle l’occupation en tenant compte des réservations validées par la première session.

Les ressources sont parcourues dans un ordre stable pour limiter les interblocages entre appels au package.

Les opérations annulées ne consomment pas de places confirmées.

## Tests fonctionnels observés

Le package et son corps ont été compilés avec le statut VALID, sans erreur de compilation affichée.

| Test | Résultat observé |
|---|---|
| T1 — Groupe réparti sur deux sites | Deux réservations confirmées créées |
| T2 — Capacité dépassée | ORA-20107 ; aucune insertion |
| T3 — Erreur de clé sur la deuxième opération | ORA-00001 ; groupe, première insertion et audit annulés ; groupe précédent conservé |
| T4 — Date d’opération invalide | ORA-20013 déclenchée par le contrôle de date |
| T5 — Modification invalide du début du cours | ORA-20015 |
| T6 — Audit des modifications | Deux INSERT, un UPDATE du montant de 10 vers 11 et un DELETE audités |

Le script a affiché : « BILAN : 6 tests réussis ; données de test annulées. »

Les tests T4 à T6 vérifient les déclencheurs associés aux tables utilisées par le package.

## Limites

Le package autorise un groupe multisite, mais n’impose pas que chaque groupe concerne plusieurs sites.

La protection de capacité suppose que les écritures concurrentes suivent le protocole de verrouillage des ressources. Une insertion directe dans OPERATION peut contourner ce contrôle.

Pour une application, il faudrait donc limiter les écritures directes et accorder les droits d’exécution du package aux comptes appropriés.

Le verrouillage peut entraîner une attente. Aucun délai maximal d’attente n’est défini dans le SELECT FOR UPDATE utilisé.

## Scripts

- sql/05_fiabilite/02_package_reservation.sql
- sql/05_fiabilite/04_tests_fiabilite.sql
- sql/05_fiabilite/08_concurrence_avec_verrou.sql

## Preuves

Captures disponibles dans le dépôt :

- [L4_02_compilation_package.png](../../preuves/L4_02_compilation_package.png)
- [L4_04_tests_fiabilite.png](../../preuves/L4_04_tests_fiabilite.png)

Les résultats détaillés sont retranscrits à partir des sorties SQL Developer observées pendant les essais. Toutes ces sorties ne disposent pas d’une capture conservée dans le dépôt.
