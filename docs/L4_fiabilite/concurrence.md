# L4 — Concurrence et prévention de la sur-réservation

## Objectif

Reproduire une sur-réservation avec deux transactions concurrentes, puis vérifier sa prévention par le verrouillage utilisé dans PKG_RESERVATION.

## Préparation

Deux connexions distinctes au schéma PROJET_MULTISITE ont été utilisées :

| Session | Identifiant de session observé |
|---|---:|
| A | 180 |
| B | 49 |

Deux ressources de test ont été préparées :

| Ressource | Site | Capacité | Occupation initiale |
|---|---:|---:|---:|
| 900000001 | 2 | 1 | 0 |
| 900000002 | 3 | 1 | 0 |

Les transactions sont validées explicitement. Les groupes et identifiants de test sont distincts des données importées.

## Scénario sans verrouillage

Les deux sessions contrôlent les places disponibles, puis insèrent leurs réservations sans verrouiller préalablement les ressources.

Déroulement observé :

1. A lit zéro place occupée pour chaque ressource.
2. A insère son groupe sans valider sa transaction.
3. B lit également zéro place occupée : les insertions non validées de A ne lui sont pas visibles.
4. B insère son groupe sans valider sa transaction.
5. Les deux transactions sont validées.

Résultat :

| Ressource | Capacité | Places confirmées | Dépassement |
|---|---:|---:|---:|
| 900000001 | 1 | 2 | 1 |
| 900000002 | 1 | 2 | 1 |

La séparation entre le contrôle de capacité et l’insertion permet aux deux sessions d’accepter la même dernière place.

## Réinitialisation

Les réservations et groupes du scénario sans verrouillage ont été supprimés.

Le contrôle suivant a confirmé zéro place occupée pour chacune des deux ressources avant le scénario corrigé.

## Scénario avec verrouillage

Les deux sessions appellent CREER_GROUPE. La procédure verrouille les ressources avec SELECT FOR UPDATE avant de contrôler l’occupation.

Déroulement observé :

1. A appelle le package et insère son groupe.
2. A laisse sa transaction ouverte et conserve les verrous.
3. B appelle le package sur les mêmes ressources et reste en attente.
4. A exécute COMMIT.
5. B reprend, constate la capacité déjà utilisée et refuse son groupe avec ORA-20107.
6. La transaction de B est terminée par ROLLBACK.

La durée observée de l’appel de A était de 0,02 seconde. Celle de B était de 58,05 secondes.

L’attente de B dépend du moment où A valide sa transaction : elle illustre le blocage, sans constituer un temps de traitement normal du package.

Un premier essai avait refusé B presque immédiatement ; il ne démontrait pas l’attente. La preuve retenue est l’essai où B attend 58,05 secondes avant le COMMIT de A.

## État final vérifié

| Ressource | Capacité | Places confirmées |
|---|---:|---:|
| 900000001 | 1 | 1 |
| 900000002 | 1 | 1 |

Contrôle du groupe refusé de B :

| Contrôle | Nombre |
|---|---:|
| Groupes B conservés | 0 |
| Opérations B conservées | 0 |

La capacité reste respectée et aucun fragment du groupe refusé n’est conservé.

## Nettoyage

Le nettoyage final a supprimé deux opérations, un groupe et deux ressources de test, puis a été validé.

Les volumes métier sont revenus à :

| Table | Lignes |
|---|---:|
| RESSOURCE | 28 571 |
| OPERATION | 364 516 |

Les traces d’audit des actions validées peuvent rester présentes : le nettoyage des données métier ne constitue pas une purge du journal.

## Limites

La démonstration concerne deux sessions et deux ressources.

La protection suppose que les écritures concurrentes verrouillent les mêmes ressources avant leur contrôle de capacité. Elle ne couvre pas les écritures directes contournant ce protocole.

## Ordre des scripts

1. 05_preparer_concurrence.sql
2. 06_concurrence_sans_verrou.sql dans A et B, en respectant les étapes du scénario
3. 07_reinitialiser_concurrence.sql
4. 08_concurrence_avec_verrou.sql dans A et B, en laissant A ouverte pendant le démarrage de B
5. 09_nettoyer_concurrence.sql

Les validations et annulations sont réalisées aux moments indiqués par le scénario. Les deux sessions ne doivent pas être remplacées par une seule feuille partageant la même transaction.

## Preuves

Les résultats détaillés sont retranscrits à partir des sorties SQL Developer observées pendant les essais. Toutes ces sorties ne disposent pas d’une capture conservée dans le dépôt.
