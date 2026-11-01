# L6.1 - Analyse initiale des besoins de distribution

## Statut et périmètre

Analyse en cours. Aucune fragmentation, aucun database link et aucune vue globale
distribuée ne sont implémentés à ce stade. Aucune architecture n'est arrêtée.

Les résultats ci-dessous proviennent des trois requêtes exécutées par Ameni dans
SQL Developer, puis transmises dans la conversation de travail du 1er novembre
2026. Les tableaux en reprennent les effectifs ; les pourcentages sont calculés
à partir de ces effectifs. Les sorties complètes et captures locales restent
à ajouter aux preuves après autorisation de création des fichiers correspondants.

## Environnement et reproduction

- Connexion locale : schéma `AMENI`, service `freepdb1`, conteneur Oracle `FREEPDB1`.
- Version serveur relevée : Oracle AI Database 26ai Free, `23.26.3.0.0`.
- Lot local mesuré : **1**. Les preuves historiques L2 utilisent le lot 6 sur une
  autre installation ; ne pas imposer cet identifiant à une nouvelle installation.
- Prérequis : tables et contraintes L1, chargement des quatre CSV et vues L2 de
  [validate_data.sql](../../sql/02_import/validate_data.sql).
- Les contrôles C1-C9 locaux ont retrouvé les références du groupe avant cette
  analyse. Voir leurs définitions dans
  [controles_C1_C9.sql](../../sql/03_queries/controles_C1_C9.sql).

Le script [analyse_repartition.sql](../../sql/06_distribution/analyse_repartition.sql)
assemble les trois requêtes et demande le lot avec `ACCEPT`. Dans SQL Developer,
ouvrir le fichier, choisir une connexion sans transaction en attente, puis lancer
avec F5 et saisir le lot local. Les appels `@@` réutilisent les contrôles L2 :
les conserver à leur emplacement relatif. Ils vérifient le jeu officiel du groupe
08 ; leurs effectifs attendus ne conviennent pas à un autre jeu de données.

**Les requêtes ont été exécutées séparément. Le fichier assemblé, son paramétrage
et ses appels de contrôles n'ont pas encore été exécutés : vérification à faire.**

Le script lit les données et ajuste le paramètre NLS de sa session. Il ne crée
aucun objet et ne charge aucune donnée. Sa gestion d'erreur peut effectuer un
rollback avant de quitter : utiliser une connexion sans travail en attente.

### Incident de session NLS observé

La première répartition affichait zéro réservation valide. Le diagnostic a retourné
494 lignes avec `est_valide = 0` et 364 575 avec `est_valide = NULL`, toutes avec
`conversion_a_verifier = 1`. Apres exécution de :

```sql
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';
```

le comptage de `V_OPERATIONS_VALIDES` a retrouve **364 516** lignes pour le lot 1.
Les vues L2 dépendent donc du contexte numérique de session pour ces conversions.
Le réglage doit précéder leurs lectures dans toute nouvelle session d'analyse.
La valeur du paramètre avant correction n'a pas été transmise. Les définitions
des vues et les données sources n'ont pas été modifiées.

## A - Répartition par site

| Site | Adhérents bruts | Cours | Réservations valides | Confirmées valides | Part des réservations valides (calculée) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Paris - siège | 0 | 0 | 0 | 0 | 0 % |
| Villeurbanne | 4 475 | 6 318 | 81 657 | 75 432 | 22,40 % |
| Vénissieux | 6 488 | 9 042 | 115 680 | 106 634 | 31,74 % |
| Lyon | 9 504 | 13 211 | 167 179 | 154 026 | 45,86 % |
| **Total** | **20 467** | **28 571** | **364 516** | **336 092** | **100 %** |

Les adhérents sont comptes selon leur site de rattachement, sans rapprochement
des doublons. Ce total ne doit pas etre confondu avec C1 (20 416 personnes).
Les réservations sont comptees selon le site du cours. Les opérations valides
incluent les annulations ; la colonne des confirmations ajoute le filtre de statut.
Les 553 opérations invalides restent conservées dans les sources et sont hors
de cette population de réservations valides.

Lyon concentre 45,86 % des réservations valides. Une fragmentation par salle
produirait des fragments inégaux, celui de Lyon àtant environ deux fois plus
volumineux que celui de Villeurbanne. Le siège n'a pas d'activité dans les CSV.
Ces volumes ne mesurent ni la charge simultanée ni les latences.

## B - Flux entre rattachement et lieu du cours

| Rattachement | Lieu du cours | Type | Réservations valides |
| --- | --- | --- | ---: |
| Lyon | Lyon | Même site | 157 286 |
| Lyon | Vénissieux | Autre site | 4 140 |
| Lyon | Villeurbanne | Autre site | 3 129 |
| Vénissieux | Lyon | Autre site | 5 114 |
| Vénissieux | Vénissieux | Même site | 108 137 |
| Vénissieux | Villeurbanne | Autre site | 2 916 |
| Villeurbanne | Lyon | Autre site | 4 779 |
| Villeurbanne | Vénissieux | Autre site | 3 403 |
| Villeurbanne | Villeurbanne | Même site | 75 612 |
| **Total** | | | **364 516** |

Les sommes donnent **341 035** réservations sur le même site (93,56 %) et
**23 481** hors site de rattachement (6,44 %). Ce sont des réservations, pas des
personnes distinctes. Les totaux par lieu du cours retrouvent le tableau A.

Un rattachement ne doit donc pas interdire de reserver ailleurs. Une réservation
hors site de rattachement n'est pas automatiquement une transaction multisite :
cela dépend des données effectivement lues ou àcrites et de leur allocation.

## C - Groupes selon le nombre de sites

| Sites concernés | Groupes | Réservations valides concernées |
| ---: | ---: | ---: |
| 1 | 876 | 2 605 |
| 2 | 680 | 1 360 |
| 3 | 1 278 | 4 484 |
| **Total** | **2 834** | **8 449** |

Le périmètre est celui de C8 : réservations valides groupees, annulations comprises.
Les **1 958 groupes multisites** (680 + 1 278) retrouvent C8 et representent
**69,09 % des groupes**. Ils regroupent **5 844 réservations valides**.
Leurs sites sont ceux de leurs cours ; un groupe n'a pas de site unique dans L1.

Ces données historiques ne prouvent pas que les groupes ont été créés dans une
transaction atomique. Cette garantie doit être implémentée et testée avec L4.

## Dépendances transactionnelles a préserver

Si les cours et réservations sont répartis par salle, une réservation groupee peut
modifier plusieurs fragments. Il faut alors garantir :

- la validation de toutes les réservations du groupe, ou leur annulation complète ;
- le refus de tout le groupe si un cours ne peut pas accueillir les places demandees ;
- la protection contre un nouveau dépassement de capacité sous concurrence ;
- l'absence de succès partiel annonce en cas d'indisponibilite d'un site nécessaire ;
- la résolution des identifiants d'usager et de cours à travers les sites.

Les 38 cours historiquement en sur-réservation (C7) restent conserves. Leur presence
doit être distinguee du refus de nouvelles réservations depassant la capacité.

## Options a comparer, sans decision d'architecture

Ces pistes sont des propositions d'architecture fondées sur le modèle L1 et les
mesures du projet. Leur conformité aux laboratoires M3 reste à vérifier à réception
des supports et du kit.

| Table | Possibilite | Dependance ou compromis |
| --- | --- | --- |
| RESSOURCE | Fragmentation horizontale par site | Identifiants uniques et gestion d'un changement de salle |
| OPERATION | Fragmentation dérivée du site de la ressource | Site obtenu par jointure ; groupes pouvant traverser plusieurs fragments |
| USAGER | Centralisation ou fragmentation par rattachement | Réservations hors site et unicité des personnes rapprochées |
| USAGER_SOURCE | Allocation suivant la gestion des usagers | Conserver les correspondances des lignes sources |
| GROUPE_OPERATION | Centralisation ou coordination répartie | Le groupe multisite n'a pas de site propre |
| SITE, CATEGORIE | Centralisation ou copies de référence | Autorité de modification et actualisation des copies |
| LOT_SOURCE, BRUT_* | Archive de référence a conserver | Traçabilité des sources, anomalies et contrôles officiels |

La colocalisation des cours et réservations est une piste à approfondir. Les
références aux usagers, l'atomicité des groupes et le déséquilibre des volumes
doivent être traités avant de choisir l'allocation physique.

## Limites et travail restant

- USAGER, USAGER_SOURCE, RESSOURCE et OPERATION sont créées mais encore vides
  dans l'installation locale au moment de ces mesures. L'analyse utilise les
  tables brutes et vues L2. Le chargement métier reproductible reste à établir.
- Le contrat du package L4, les mécanismes de concurrence et la sécurité L5
  ne sont pas disponibles dans les fichiers examinés.
- Les requêtes locales/globales cibles, la sécurité et la contrainte imposée
  au groupe restent à préciser pour terminer L6.1.
- La distribution temporelle par site pendant janvier reste à analyser.
- Temps, plans, blocs lus, tests de concurrence, pannes et latences : **À mesurer**.
- Clé de sharding et répartition réelle des shards : **À mesurer** ; aucun choix fait.
- Les requêtes de ce script ne restituent ni nom, ni email, ni téléphone ;
  l'usage futur de données personnelles reste à définir. `cle_personne` dans L2
  peut contenir un email et ne doit pas etre assimilée a un identifiant anonyme.
- Les captures des trois requêtes et la vérification du script assemblé restent
  à produire. Aucun fichier de preuve n'est créé dans cette première contribution.

La conception L6.2, l'implémentation et les tests de panne nécessitent des àtapes
distinctes et une validation explicite. Cette contribution documente uniquement
les premiers résultats de L6.1.
