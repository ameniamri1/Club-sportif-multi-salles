# L5 — Sécurité et limitation des accès

## Comptes et rôle

| Compte ou rôle | Usage |
|---|---|
| `PROJET_MULTISITE` | Propriétaire des objets du projet |
| `L5_LECTURE` | Compte de test des accès limités |
| `ROLE_LECTURE_STATS` | Lecture des deux vues restreintes |
| `SYS`, connexion SYSDBA | Administration et consultation des traces d’audit |

Le compte de lecture dispose de `CREATE SESSION` et du rôle de lecture. Les droits de consultation sont accordés au rôle sur les deux vues prévues.

Les mots de passe ne sont pas reproduits dans cette documentation.

## Vues accessibles

### V_STATS_RESERVATIONS_SEC

Expose des agrégats par lot, site et catégorie : nombres d’opérations, réservations confirmées et annulées, places confirmées et chiffre d’affaires confirmé.

Elle n’expose ni nom, ni email, ni téléphone, ni clé de personne.

### V_USAGERS_EMAIL_MASQUE

Expose le lot, le numéro de ligne et un email remplacé par `***@***` lorsqu’il est présent. Les emails absents restent nuls.

Il s’agit d’un masquage par une vue SQL. La valeur d’origine reste conservée dans les sources, auxquelles le compte de lecture n’a pas accès.

Les deux vues sont définies en lecture seule.

## Résultats du compte L5_LECTURE

Connexion vérifiée dans `FREEPDB1`, avec le rôle actif `ROLE_LECTURE_STATS`.

| Test | Résultat observé |
|---|---|
| Lecture des statistiques | 15 lignes, par site et catégorie |
| Total des opérations valides | 364 516 |
| Total des réservations confirmées | 336 092 |
| Chiffre d’affaires confirmé | 2 016 406 |
| Lignes accessibles dans la vue des emails | 20 467 |
| Valeurs ne respectant pas le masquage attendu | 0 |
| Accès direct à `BRUT_USAGER` | Refusé : ORA-00942 |
| Accès direct à `USAGER` | Refusé : ORA-00942 |
| Accès direct à `V_USAGERS_SOURCE` | Refusé : ORA-00942 |
| Accès direct à `MV_DEPENSES_CONFIRMEES` | Refusé : ORA-00942 |

## Correction de la dépendance au format numérique

La première exécution avec le compte de lecture renvoyait des statistiques vides, alors que les emails masqués étaient accessibles.

Le diagnostic a montré une dépendance des conversions numériques aux paramètres de session. Les conversions des vues sources ont été rendues explicites dans `validate_data.sql`.

Après correction, les totaux attendus sont obtenus avec `NLS_NUMERIC_CHARACTERS = ', '`. Les contrôles C1 à C9 ont également été rejoués sans changement de résultat.

## Audit unifié

La politique `L5_AUDIT_LECTURE` est activée pour `L5_LECTURE`, pour les succès et les échecs.

Elle porte sur les actions SELECT sur :

- `V_STATS_RESERVATIONS_SEC`
- `V_USAGERS_EMAIL_MASQUE`
- `BRUT_USAGER`
- `USAGER`

La consultation de `UNIFIED_AUDIT_TRAIL` avec SYS a montré des événements contenant le compte, l’horodatage, l’action, l’objet et le code retour.

Les lectures réussies des vues portent le code retour 0. Des tentatives en échec apparaissent avec le code 2004 dans les traces collectées. Le refus direct est établi par les erreurs ORA-00942 du script de test ; aucune équivalence entre ces deux codes n’est supposée.

Des événements réussis sur `BRUT_USAGER` apparaissent également lors des lectures des vues. Ils ne constituent pas, à eux seuls, la preuve d’un accès direct autorisé à la table.

## Limites et conservation

Les restrictions testées concernent le compte `L5_LECTURE`. Le propriétaire et les administrateurs conservent leurs accès.

Le masquage de l’email ne constitue pas une anonymisation complète : le numéro de ligne permet encore un rapprochement pour une personne disposant des sources.

La vue matérialisée conserve des clés de personne contenant des emails normalisés ; son accès direct est donc refusé au compte de lecture.

Les données brutes, copies, exports, captures et journaux doivent être inclus dans la politique de conservation et de suppression. Aucune purge automatique ni durée de conservation n’a été mise en œuvre dans ces tests.

## Preuves

Captures disponibles dans le dépôt :

- [L5_creation_compte_role.png](../../preuves/L5_creation_compte_role.png)
- [L5_activation_audit_unifie.png](../../preuves/L5_activation_audit_unifie.png)

Les résultats détaillés sont retranscrits à partir des sorties SQL Developer observées pendant les essais. Toutes ces sorties ne disposent pas d’une capture conservée dans le dépôt.
