# L4 — Audit et déclencheurs

## Objectif et périmètre

Les déclencheurs protègent la cohérence des dates entre les opérations et les ressources dans les tables métier. Un journal conserve les insertions, modifications et suppressions dans OPERATION.

Ces contrôles de date contribuent à RG13. La validité complète selon RG13 exige également une ressource existante et un montant non négatif.

Les données brutes restent conservées, y compris les opérations invalides identifiées lors du chargement.

## Déclencheurs de contrôle

| Déclencheur | Contrôle | Erreur |
|---|---|---|
| TRG_OPERATION_RG13 | Refuse une date d’opération postérieure au début du cours | ORA-20013 |
| TRG_OPERATION_RG13 | Refuse une ressource introuvable | ORA-20014 |
| TRG_RESSOURCE_DEBUT_RG13 | Refuse une modification du début du cours qui invaliderait une opération existante | ORA-20015 |

TRG_OPERATION_RG13 intervient avant une insertion ou une modification de la ressource ou de la date d’une opération.

TRG_RESSOURCE_DEBUT_RG13 intervient avant une modification du début d’une ressource.

## Journal d’audit

TRG_OPERATION_AUDIT ajoute une ligne dans AUDIT_OPERATION après chaque INSERT, UPDATE ou DELETE sur OPERATION.

La trace contient le type d’action, l’horodatage, l’utilisateur Oracle et les anciennes et nouvelles valeurs suivies : ressource, date, nombre de places, montant, statut et groupe.

L’audit appartient à la transaction de l’opération. Il n’utilise pas de transaction autonome : une annulation de l’opération annule également sa trace.

## Résultats observés

Les trois déclencheurs ont été compilés avec le statut VALID. La consultation des erreurs de compilation n’a retourné aucune ligne.

Le script 04_tests_fiabilite.sql a produit les résultats suivants :

| Test | Résultat observé |
|---|---|
| T3 — Erreur lors de la deuxième insertion du groupe | Groupe, première insertion et audit correspondants annulés ; groupe précédent conservé |
| T4 — Modification d’une date d’opération | Refus attendu avec ORA-20013 |
| T5 — Modification du début d’un cours | Refus attendu avec ORA-20015 |
| T6 — Traçabilité des modifications | Deux INSERT, un UPDATE du montant de 10 vers 11 et un DELETE audités |

Le bilan du script confirme six tests réussis, avec annulation des données de test.

Le refus ORA-20014 figure dans le déclencheur, mais aucun test isolé de cette branche n’est présenté dans les résultats ci-dessus.

## Limites

Le journal ne conserve pas les anciennes et nouvelles valeurs de ID_USAGER. Il ne constitue donc pas une copie complète de chaque version d’une opération.

Son caractère transactionnel signifie qu’il ne conserve pas les opérations finalement annulées par ROLLBACK. L’audit unifié des accès SELECT est traité séparément dans L5.

Ces déclencheurs ne suffisent pas à empêcher une sur-réservation concurrente. Le verrouillage des ressources dans PKG_RESERVATION répond à ce problème pour les écritures passant par le package.

## Scripts

- sql/05_fiabilite/01_audit_et_triggers.sql
- sql/05_fiabilite/04_tests_fiabilite.sql

## Preuves

Captures disponibles dans le dépôt :

- [L4_01_creation_audit_triggers.png](../../preuves/L4_01_creation_audit_triggers.png)
- [L4_04_tests_fiabilite.png](../../preuves/L4_04_tests_fiabilite.png)

Les résultats détaillés sont retranscrits à partir des sorties SQL Developer observées pendant les essais. Toutes ces sorties ne disposent pas d’une capture conservée dans le dépôt.
