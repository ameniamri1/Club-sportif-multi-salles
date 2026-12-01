# L6 - Guide des captures réelles

## Périmètre et statut

Version préparée le 2 novembre 2026 pour **E2 uniquement**, SQL Developer **26.2**,
service `freepdb1`, PDB `FREEPDB1`, topologie T1 provisoire, stratégie C candidate.
Toutes les captures ci-dessous sont **À produire**. Aucun résultat attendu ne
doit être présenté comme obtenu, et aucune image n'a été créée par l'assistant.

E2 concerne les propriétaires et leurs accès initiaux, prérequis de la distribution
en plusieurs schémas. Ces preuves ne démontrent pas encore la fragmentation,
les database links, les vues globales, la panne/reprise ou la conformité complète L6.
Les futurs guides E3-E9 seront préparés à leur étape, avec scripts exacts et
autorisation distincte. Aucun script ni test E3-E9 n'est autorisé ici.

## Organisation et séparation des scripts

| Fichier | Nature | Connexion et exécution | Statut |
| --- | --- | --- | --- |
| [00_tester_saisie_fictive.sql](../../sql/06_distribution/e2/00_tester_saisie_fictive.sql) | Préparation client, SELECT sur valeur fictive, aucune modification de base | Connexion de test sans transaction en attente ; F5 | À vérifier ; ne jamais saisir un vrai secret |
| [01_creer_comptes.sql](../../sql/06_distribution/e2/01_creer_comptes.sql) | **Modification : quatre utilisateurs et quatre GRANT CREATE SESSION** | SYSTEM / FREEPDB1 ; F5 | Brouillon non exécuté ; autorisation explicite et méthode de saisie validée requises |
| [02_verifier_administration.sql](../../sql/06_distribution/e2/02_verifier_administration.sql) | Vérification par SELECT | SYSTEM ; chaque SELECT avec Ctrl+Entrée | À exécuter après création autorisée |
| [03_verifier_connexion.sql](../../sql/06_distribution/e2/03_verifier_connexion.sql) | Vérification par SELECT | Chacune des quatre connexions L6 ; Ctrl+Entrée | À exécuter après création autorisée |
| [04_verifier_refus.sql](../../sql/06_distribution/e2/04_verifier_refus.sql) | Refus attendu sur une lecture, sans DML | L6_PARIS ; F5 | À exécuter après préparation décrite pour L6_E2_07 |

Les quatre comptes ne recevront que CREATE SESSION, avec quota nul sur USERS.
Cette proposition reste à autoriser avant création ; aucun quota de fragments
n'est fixé. Les droits de création d'objets seront étudiés à leur étape.
Les DDL impliquent des commits : le rollback n'annule pas une création réussie.
En cas d'échec partiel, arrêter, inventorier et demander une décision de reprise ;
ne pas supprimer, recréer ni réinitialiser automatiquement un compte.

## Procédure de capture et secrets

1. Ne lancer une préparation modifiant la base qu'après autorisation explicite.
2. Valider localement le comportement de `ACCEPT ... HIDE` avec la valeur fictive
   du script 00. Le manuel SQL Developer 26.2 consulté ne suffit pas à certifier
   ce comportement sur le poste ; aucun essai réel n'est encore réalisé.
3. Avant tout secret réel, contrôler masquage, sortie, historique et options de
   journalisation. Ne pas considérer un simple SET ECHO OFF comme une protection
   de toutes les traces. Si le test ne convient pas, revoir la méthode avant création.
4. Ne pas capturer les dialogues de saisie, le script de création exécuté, les
   fichiers de configuration du kit ou des messages contenant un secret.
5. Après préparation, ouvrir une nouvelle feuille SQL pour les preuves SELECT.
   Ne pas y recopier le script contenant les instructions de saisie des secrets.
6. Montrer le SQL exact, son résultat ou erreur complète et la connexion associée.
   Les requêtes incluent également l'identité ou la PDB. Agrandir les colonnes
   pour éviter les valeurs tronquées ; ne pas recomposer des résultats de sessions
   différentes dans une capture présentée comme une seule exécution.
7. Enregistrer les PNG sous `preuves/L6_distribution/E2/`, à créer par Ameni lors
   de la prise des captures. Aucun dossier d'images vide n'est créé maintenant.
8. Vérifier le résultat avant d'insérer l'image dans le rapport. Si une erreur
   diffère de l'attendu, la conserver et l'analyser ; ne pas changer les droits
   pour forcer artificiellement la preuve.

Le guide officiel décrit le filtrage de certaines instructions sensibles dans
l'historique, pas l'absence de toute trace possible. Référence :
[SQL Developer 26.2 - Concepts et usage, historique SQL](https://docs.oracle.com/en/database/oracle/sql-developer/26.2/rptug/sql-developer-concepts-usage.html).
Les instructions de ce guide pour les preuves sont des SELECT, sans mot de passe.
Le test de saisie fictive sert à la préparation ; aucune capture de ce test n'est
prévue dans le rapport car il ne démontre pas une exigence L6.

## Registre des preuves E2

| Identifiant | Objet | Statut |
| --- | --- | --- |
| L6_E2_01 | Quatre comptes, PDB, état et quota initial | À produire après autorisation et création |
| L6_E2_02 | Privilèges directs et absence de délégations, rôles et droits objets explicites | À produire après création |
| L6_E2_03 | Connexion réelle de Paris | À produire après création |
| L6_E2_04 | Connexion réelle de Villeurbanne | À produire après création |
| L6_E2_05 | Connexion réelle de Vénissieux | À produire après création |
| L6_E2_06 | Connexion réelle de Lyon | À produire après création |
| L6_E2_07 | Refus de lecture des identités centrales par Paris sans droit | À produire après création et contrôle de la cible |

Les quatre preuves de connexion établissent un accès réel à chacun des schémas
prévus ; un état OPEN dans le catalogue ne prouverait pas ces quatre connexions.
Pour limiter le rapport, placer ces images dans l'annexe E2 et garder une synthèse
dans le corps du livrable L6. Aucune capture redondante de message « User created »
ou d'absence de table n'est demandée en plus des preuves ci-dessous.

## L6_E2_01 - Comptes, PDB et quotas initiaux

1. **Identifiant :** L6_E2_01.
2. **Objectif :** établir l'existence des quatre utilisateurs locaux de T1 et
   leurs paramètres initiaux de stockage, prérequis des futurs fragments.
3. **Connexion :** administrative SYSTEM sur FREEPDB1, jamais AMENI.
4. **Script SQL complet :**

```sql
WITH comptes AS (
    SELECT 'L6_PARIS' AS nom FROM dual
    UNION ALL SELECT 'L6_VILLEURBANNE' FROM dual
    UNION ALL SELECT 'L6_VENISSIEUX' FROM dual
    UNION ALL SELECT 'L6_LYON' FROM dual
)
SELECT SYS_CONTEXT('USERENV', 'SESSION_USER') AS observateur,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       c.nom AS compte,
       NVL(u.account_status, 'ABSENT') AS etat,
       u.default_tablespace AS permanent,
       u.temporary_tablespace AS temporaire,
       NVL(q.max_bytes, 0) AS quota_users_octets
FROM comptes c
LEFT JOIN dba_users u ON u.username = c.nom
LEFT JOIN dba_ts_quotas q ON q.username = c.nom AND q.tablespace_name = 'USERS'
ORDER BY c.nom;
```

5. **Mode :** sélectionner cette requête, Ctrl+Entrée.
6. **Attendu, non observé :** quatre lignes ; SYSTEM, FREEPDB1 ; état OPEN ;
   permanent USERS, temporaire TEMP, quota_users_octets = 0. ABSENT signale un
   compte manquant et n'est jamais un succès, même si la colonne quota affiche 0.
7. **À afficher :** requête, quatre lignes complètes et connexion administrative.
8. **Image :** `preuves/L6_distribution/E2/L6_E2_01_comptes_oracle.png`.
9. **Rapport :** annexe « L6 / E2 / Schémas et accès » ; légende « Quatre comptes
   techniques dans FREEPDB1, avec quota initial nul avant création des fragments ».
10. **Interprétation :** confirme la préparation des propriétaires, pas leur
    peuplement ni leur connexion effective. L'absence de ligne de quota est
    affichée comme zéro ; la preuve suivante contrôle les privilèges susceptibles
    de contourner les quotas, dont UNLIMITED TABLESPACE.

## L6_E2_02 - Accès minimaux explicitement attribués

1. **Identifiant :** L6_E2_02.
2. **Objectif :** démontrer que seuls les droits de connexion prévus en E2 ont
   été directement attribués, sans privilèges d'installation anticipés.
3. **Connexion :** SYSTEM / FREEPDB1.
4. **Script SQL complet :**

```sql
WITH comptes AS (
    SELECT 'L6_PARIS' AS nom FROM dual
    UNION ALL SELECT 'L6_VILLEURBANNE' FROM dual
    UNION ALL SELECT 'L6_VENISSIEUX' FROM dual
    UNION ALL SELECT 'L6_LYON' FROM dual
)
SELECT SYS_CONTEXT('USERENV', 'SESSION_USER') AS observateur,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       c.nom AS compte,
       (SELECT LISTAGG(p.privilege, ', ') WITHIN GROUP (ORDER BY p.privilege)
        FROM dba_sys_privs p WHERE p.grantee = c.nom) AS privileges_directs,
       (SELECT COUNT(*) FROM dba_sys_privs p
        WHERE p.grantee = c.nom AND p.admin_option = 'YES') AS delegations,
       (SELECT COUNT(*) FROM dba_role_privs r WHERE r.grantee = c.nom) AS roles,
       (SELECT COUNT(*) FROM dba_tab_privs t WHERE t.grantee = c.nom)
       + (SELECT COUNT(*) FROM dba_col_privs x WHERE x.grantee = c.nom)
           AS droits_objets_explicites
FROM comptes c
ORDER BY c.nom;
```

5. **Mode :** Ctrl+Entrée.
6. **Attendu, non observé :** quatre lignes ; privileges_directs = CREATE SESSION
   uniquement ; delegations = 0, roles = 0, droits_objets_explicites = 0.
7. **À afficher :** requête et colonnes de droits lisibles pour les quatre comptes.
8. **Image :** `preuves/L6_distribution/E2/L6_E2_02_privileges_minimaux.png`.
9. **Rapport :** même annexe, légende « Droits initiaux : connexion seule, sans
   délégation, rôle ou droit objet explicitement attribué aux comptes L6 ».
10. **Interprétation :** établit les attributions directes et les rôles des comptes,
    pas l'absence de tous les accès hérités de PUBLIC. Les précontrôles précédents
    ne retournaient aucun droit public sur AMENI ; le refus réel L6_E2_07 complète
    cette vérification pour une cible précise.

## L6_E2_03 - Connexion réelle de Paris

1. **Identifiant :** L6_E2_03.
2. **Objectif :** vérifier que le propriétaire de coordination proposé se connecte
   réellement au bon service, avant création de toute vue ou procédure.
3. **Connexion :** L6_PARIS / freepdb1, dans une nouvelle feuille.
4. **Script SQL complet :**

```sql
SELECT USER AS utilisateur,
       SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS schema_courant,
       SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       (SELECT COUNT(*) FROM user_tables) AS tables_possedees,
       (SELECT COUNT(*) FROM user_db_links) AS liens_possedes
FROM dual;
```

5. **Mode :** Ctrl+Entrée.
6. **Attendu, non observé :** une ligne L6_PARIS / L6_PARIS / freepdb1 /
   FREEPDB1 / 0 / 0 ; le service peut être affiché avec la casse configurée.
7. **À afficher :** requête, résultat et connexion L6_PARIS ; aucun dialogue de secret.
8. **Image :** `preuves/L6_distribution/E2/L6_E2_03_connexion_paris.png`.
9. **Rapport :** annexe E2, légende « Connexion du compte technique Paris dans FREEPDB1 ».
10. **Interprétation :** démontre la connexion et l'absence de tables et liens à
    cet instant. Ne démontre pas une centralisation des données déjà réalisée ;
    sous la stratégie C candidate, les tables centrales resteraient dans AMENI.

## L6_E2_04 - Connexion réelle de Villeurbanne

1. **Identifiant :** L6_E2_04.
2. **Objectif :** vérifier l'accès au futur propriétaire des fragments du site 2.
3. **Connexion :** L6_VILLEURBANNE / freepdb1, nouvelle feuille.
4. **Script SQL complet :**

```sql
SELECT USER AS utilisateur,
       SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS schema_courant,
       SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       (SELECT COUNT(*) FROM user_tables) AS tables_possedees,
       (SELECT COUNT(*) FROM user_db_links) AS liens_possedes
FROM dual;
```

5. **Mode :** Ctrl+Entrée.
6. **Attendu, non observé :** L6_VILLEURBANNE / L6_VILLEURBANNE / freepdb1 /
   FREEPDB1 / 0 / 0, une ligne.
7. **À afficher :** SQL complet, résultat, connexion ; aucune fenêtre de mot de passe.
8. **Image :** `preuves/L6_distribution/E2/L6_E2_04_connexion_villeurbanne.png`.
9. **Rapport :** annexe E2, légende « Connexion du propriétaire Villeurbanne avant fragmentation ».
10. **Interprétation :** prouve l'accès au compte distinct du site 2 dans la PDB
    commune. Ne démontre ni un serveur indépendant ni le chargement d'un fragment.

## L6_E2_05 - Connexion réelle de Vénissieux

1. **Identifiant :** L6_E2_05.
2. **Objectif :** vérifier l'accès au futur propriétaire des fragments du site 3.
3. **Connexion :** L6_VENISSIEUX / freepdb1, nouvelle feuille.
4. **Script SQL complet :**

```sql
SELECT USER AS utilisateur,
       SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS schema_courant,
       SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       (SELECT COUNT(*) FROM user_tables) AS tables_possedees,
       (SELECT COUNT(*) FROM user_db_links) AS liens_possedes
FROM dual;
```

5. **Mode :** Ctrl+Entrée.
6. **Attendu, non observé :** L6_VENISSIEUX / L6_VENISSIEUX / freepdb1 /
   FREEPDB1 / 0 / 0, une ligne.
7. **À afficher :** SQL complet, résultat et connexion L6_VENISSIEUX.
8. **Image :** `preuves/L6_distribution/E2/L6_E2_05_connexion_venissieux.png`.
9. **Rapport :** annexe E2, légende « Connexion du propriétaire Vénissieux avant fragmentation ».
10. **Interprétation :** prouve la connexion distincte du site 3 dans FREEPDB1.
    Aucune autonomie physique, transaction ou garantie de fragmentation n'est testée.

## L6_E2_06 - Connexion réelle de Lyon

1. **Identifiant :** L6_E2_06.
2. **Objectif :** vérifier l'accès au futur propriétaire des fragments du site 4.
3. **Connexion :** L6_LYON / freepdb1, nouvelle feuille.
4. **Script SQL complet :**

```sql
SELECT USER AS utilisateur,
       SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS schema_courant,
       SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       (SELECT COUNT(*) FROM user_tables) AS tables_possedees,
       (SELECT COUNT(*) FROM user_db_links) AS liens_possedes
FROM dual;
```

5. **Mode :** Ctrl+Entrée.
6. **Attendu, non observé :** L6_LYON / L6_LYON / freepdb1 / FREEPDB1 / 0 / 0,
   une ligne.
7. **À afficher :** SQL complet, résultat et connexion L6_LYON.
8. **Image :** `preuves/L6_distribution/E2/L6_E2_06_connexion_lyon.png`.
9. **Rapport :** annexe E2, légende « Connexion du propriétaire Lyon avant fragmentation ».
10. **Interprétation :** démontre que Lyon dispose de son compte technique.
    Ne prouve ni capacité de stockage ni performances ; son quota de tables est
    volontairement nul en E2 malgré le volume supérieur attendu ultérieurement.

## L6_E2_07 - Refus de lecture des identités centrales

1. **Identifiant :** L6_E2_07.
2. **Objectif :** montrer qu'une connexion seule n'autorise pas le propriétaire
   de coordination à lire les identités centrales d'AMENI.
3. **Connexions :** SYSTEM pour vérifier la cible, puis L6_PARIS pour le test réel.
4. **Protocole et scripts SQL complets :**

Préparation en lecture seule, dans SYSTEM / FREEPDB1 :

```sql
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       owner, table_name
FROM dba_tables
WHERE owner = 'AMENI' AND table_name = 'USAGER';

SELECT grantee, privilege
FROM dba_tab_privs
WHERE owner = 'AMENI' AND table_name = 'USAGER'
  AND grantee IN ('PUBLIC', 'L6_PARIS')
ORDER BY grantee, privilege;
```

Attendu de préparation : une table AMENI.USAGER dans FREEPDB1, aucun droit retourné.
Sinon arrêter et analyser. Aucun GRANT ni révocation pour forcer le résultat.

Test dans une **nouvelle feuille L6_PARIS / FREEPDB1** :

```sql
SELECT USER AS utilisateur,
       SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS schema_courant,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb
FROM dual;

SELECT COUNT(*) AS lecture_non_autorisee
FROM ameni.usager;
```

5. **Mode :** préparation SELECT par SELECT avec Ctrl+Entrée ; test avec F5
   pour conserver l'identité puis le message d'erreur dans la même sortie.
6. **Attendu, non observé :** identité L6_PARIS / L6_PARIS / FREEPDB1 puis
   ORA-00942 sur la lecture d'AMENI.USAGER, puisque l'objet existe mais n'est pas
   accessible dans le périmètre prévu. Copier le message exact réellement obtenu.
   Un comptage réussi, même zéro, contredit l'attendu et exige une analyse des accès.
7. **À afficher :** les deux requêtes du test, identité et erreur complète,
   connexion L6_PARIS. La vérification SYSTEM est un préalable à conserver dans
   les résultats de travail ; aucune capture supplémentaire n'est imposée.
8. **Image :** `preuves/L6_distribution/E2/L6_E2_07_refus_lecture_usagers.png`.
9. **Rapport :** annexe E2, légende « Refus de lecture des identités centrales
   depuis L6_PARIS avant attribution des accès métier ».
10. **Interprétation :** l'existence de la table a été vérifiée séparément ; l'erreur
    peut donc être interprétée dans ce contexte comme un accès refusé, pas comme
    une preuve générale de sécurité. Le test ne couvre ni toutes les tables ni
    les autres acteurs, qui seront testés à leur étape avec L5.

## Validation et suite

Ordre : relire ce guide et les scripts ; valider le test fictif ; demander une
autorisation explicite avant 01_creer_comptes.sql ; exécuter sous contrôle d'Ameni ;
vérifier les résultats ; prendre les captures réelles ; seulement ensuite préparer
l'étape suivante. Ne pas lancer tous les fichiers d'un dossier automatiquement.

La création des comptes n'est pas encore autorisée par cette préparation. La
stratégie C et T1 restent provisoires ; les droits et quotas initiaux ne valident
ni le chargement, ni la panne logique, ni le package L4 ou les restrictions L5.
Le guide sera complété pour E3-E9 à chaque validation, avec les mêmes dix rubriques.
**Arrêt après E2 : attendre la validation explicite avant E3, MongoDB ou L7.**
