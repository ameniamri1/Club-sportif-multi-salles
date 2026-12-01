# L6.1 - Analyse initiale des besoins de distribution

## Statut et périmètre

La synthèse L6.1 a été validée par Ameni le 2 novembre 2026. L'architecture logique
hybride de L6.2 a ensuite été validée séparément ; voir
[la comparaison et la décision](architecture_logique.md). Le
[plan de déploiement physique](plan_deploiement_oracle.md) reste à valider.
Aucune fragmentation, aucun database link et aucune vue globale distribuée ne
sont implémentés à ce stade. La validation logique n'autorise aucune création.
Les besoins et hypothèses ci-dessous ne constituent pas des mécanismes livrés.

Les résultats ci-dessous proviennent de quatre requêtes exécutées séparément
par Ameni dans SQL Developer. Les résultats A à C ont été transmis dans la
conversation de travail du 1er novembre 2026 ; le résultat D, sur janvier, a été
transmis le 2 novembre 2026. Les tableaux en reprennent les effectifs ; les pourcentages sont calculés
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
assemble les quatre requêtes et demande le lot avec `ACCEPT`. Dans SQL Developer,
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
produirait des fragments inégaux, celui de Lyon étant environ deux fois plus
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
cela dépend des données effectivement lues ou écrites et de leur allocation.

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

## D - Pic de janvier 2026 par salle

La requête utilise la **date de réservation** et non la date du cours. Elle porte
sur les opérations valides du lot 1 du 1er janvier 2026 inclus au 1er février 2026
exclu, annulations comprises. Janvier 2026 est retenu car C4 situe le maximum
global au 11 janvier 2026. Les dates et heures restent celles des sources, sans
conversion de fuseau. Aucune comparaison avec janvier 2025 n'est réalisée ici.

### Résultats transmis dans SQL Developer

| Salle | Rang | Jour | Réservations du jour | Total de janvier | Part du mois (%) |
| --- | ---: | --- | ---: | ---: | ---: |
| Villeurbanne | 1 | 2026-01-11 | 3 756 | 6 080 | 61,78 |
| Villeurbanne | 2 | 2026-01-01 | 92 | 6 080 | 1,51 |
| Villeurbanne | 3 | 2026-01-09 | 92 | 6 080 | 1,51 |
| Vénissieux | 1 | 2026-01-11 | 4 970 | 8 170 | 60,83 |
| Vénissieux | 2 | 2026-01-17 | 126 | 8 170 | 1,54 |
| Vénissieux | 3 | 2026-01-03 | 125 | 8 170 | 1,53 |
| Lyon | 1 | 2026-01-11 | 7 159 | 11 478 | 62,37 |
| Lyon | 2 | 2026-01-01 | 179 | 11 478 | 1,56 |
| Lyon | 3 | 2026-01-03 | 171 | 11 478 | 1,49 |

`ROW_NUMBER` conserve au plus trois journées avec activité par salle. En cas
d'égalité, la date la plus ancienne est classée en premier ; tous les ex aequo ne
sont donc pas nécessairement affichés. Le total mensuel est calculé avant cette
sélection et répété sur chaque ligne d'une même salle : ne pas additionner les
neuf valeurs de cette colonne.

### Vérifications et interprétation

Les trois totaux mensuels distincts donnent **25 728 réservations valides**
(6 080 + 8 170 + 11 478). Les maxima des trois salles surviennent le même jour,
le **11 janvier 2026** : **3 756 + 4 970 + 7 159 = 15 885**, ce qui retrouve C4.
Cette journée représente **61,74 %** du total de janvier, pourcentage calculé
sur les totaux, et non par moyenne des pourcentages des salles.

Le pic journalier est commun aux trois salles et Lyon reste la salle la plus
sollicitée en volume. Une répartition par salle ne décalerait donc pas les pics
observés à l'échelle de la journée. Il faudra étudier une charge inégale entre
sites et tester les réservations groupées pendant une sollicitation des trois
sites. Ces orientations ne constituent pas encore un choix d'architecture.

Il s'agit de volumes historiques journaliers, pas de mesures de charge serveur.
Les requêtes par seconde, la simultanéité, les latences et la capacité nécessaire
restent **À mesurer**. La répartition des groupes multisites pendant cette journée
n'a pas été mesurée par cette requête. Les captures de cette exécution restent
à produire ; le script assemblé n'a pas été réexécuté lors de cet ajout.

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

## E - Opérations locales et globales : besoins validés

La matrice suivante reprend les six opérations validées dans la conversation.
Elle décrit leur périmètre métier, sans décider de l'allocation physique des tables.

| Opération | Périmètre métier | Données nécessaires | Exigence |
| --- | --- | --- | --- |
| Consulter les cours disponibles d'une salle | Une salle | Cours et réservations confirmées de cette salle | Lecture ciblée ; disponibilité à revérifier lors de la réservation |
| Réserver un cours | Une salle pour le cours | Usager, cours, réservations existantes | Contrôle des places et écriture atomiques |
| Réserver plusieurs cours dans une seule salle | Une salle pour les cours | Groupe et cours concernés | Tout ou rien pour le groupe |
| Réserver plusieurs cours dans plusieurs salles | Plusieurs salles | Groupe, usager, cours et réservations concernés | Tout ou rien entre sites |
| Consulter l'historique d'un adhérent | Potentiellement plusieurs salles | Réservations de la personne et cours associés | Retrouver toutes ses réservations |
| Produire les statistiques du club | Toutes les salles | Agrégats des réservations et référentiels | Résultats complets ; fraîcheur à définir |

Le périmètre métier ne détermine pas le nombre de bases contactées. Une réservation
d'un seul cours peut nécessiter plusieurs emplacements si les usagers et les cours
sont alloués séparément. Une disponibilité affichée ne suffit pas à garantir la
place : le contrôle doit être refait pendant la transaction de réservation.
Ces exigences sont à implémenter avec L4 ; aucune procédure n'est créée ici.

### Ancrage dans les requêtes et le modèle existants

Les [requêtes métier L2](../../sql/03_queries/requetes_metier.sql) couvrent déjà
des besoins globaux. Leurs versions actuelles interrogent le lot sans restriction
à une seule salle ; un regroupement par site ne les rend pas locales.

| Références L2 | Besoin global existant |
| --- | --- |
| Q01, Q06, Q10 | Activité, annulations et chiffre d'affaires du club |
| Q02, Q05 | Classement des cours |
| Q03, Q04, Q09 | Analyse des personnes à travers leurs réservations |
| Q07 | Recherche de places disponibles dans les salles |
| Q08 | Analyse des groupes multisites |

La consultation ciblée d'une salle et l'historique personnel sont des besoins
métier validés pour la plateforme ; cela ne signifie pas qu'une interface ou une
requête dédiée est déjà livrée. Adapter Q07 à une salle serait un travail ultérieur.
Les [règles L1](../L1_modelisation/tracabilite_regles.md) RG07, RG14, RG17 à RG20
confirment les références à l'usager, le site dérivé du cours, les réservations
hors rattachement, les groupes multisites et la mesure des sur-réservations.

## F - Accès par acteur : hypothèses d'architecture validées

La matrice suivante intègre les précisions validées par Ameni le 2 novembre 2026.
Les acteurs sont des fonctions proposées, pas des rôles Oracle existants.
Les restrictions sont des objectifs d'accès : aucun rôle, privilège, compte
métier, mécanisme d'authentification ou contrôle d'autorisation n'est mis en œuvre
ou testé par cette analyse. Les identifiants techniques utilisés pour installer
le schéma local ne constituent pas une démonstration des droits métier.

| Acteur proposé | Accès nécessaire | Restriction proposée et mécanisme restant à définir |
| --- | --- | --- |
| Adhérent | Catalogue global et ses propres réservations | Aucun accès aux réservations des autres personnes. L'isolation doit reposer sur une authentification et des autorisations appropriées ; une simple vue SQL ne garantit pas automatiquement cette isolation. |
| Personnel d'une salle | Cours, inscriptions et informations nécessaires au fonctionnement de sa salle | Accès aux informations d'un adhérent d'une autre salle uniquement pour une opération métier justifiée. Aucun accès général aux coordonnées ou historiques des autres salles. |
| Service de réservation | Vérifier l'identité ou l'éligibilité de l'adhérent, la disponibilité des cours et enregistrer les réservations multisites | Privilégier une procédure métier contrôlée, coordonnée avec L4, pour garantir la cohérence transactionnelle et éviter les modifications directes non autorisées. |
| Siège — reporting | Statistiques globales par salle, période et catégorie | Résultats agrégés, sans exposition inutile des données personnelles. |
| Responsable des adhérents | Accès nominatifs nécessaires à la gestion des identités et des correspondances entre sources | Accès limités aux besoins de cette fonction. |
| Administration technique | Installation, diagnostic et maintenance | Comptes distincts des comptes métier. Aucun privilège administratif attribué par défaut aux utilisateurs opérationnels. |

L'accès inter-sites du personnel ne justifie donc pas la réplication générale
des coordonnées. L'architecture devra préciser les informations strictement
nécessaires à chaque opération et la façon dont l'autorisation est vérifiée.
Le choix entre contrôle applicatif, sécurité par ligne, vues de restriction ou
autres moyens n'est pas fait dans L6.1 et doit être coordonné avec L5.

### Protection des données et actualisation des copies

- `cle_personne` peut contenir une adresse email normalisée. Elle constitue donc
  potentiellement une donnée personnelle et ne doit pas être considérée comme
  anonyme, même si elle sert de clé dans les analyses.
- Éviter de dupliquer noms, emails et téléphones dans les statistiques et copies
  de reporting. Utiliser un identifiant interne quand l'identification d'un
  adhérent est nécessaire. Un identifiant interne ne rend pas automatiquement
  son historique anonyme.
- Prévoir la propagation des rectifications et effacements vers les éventuelles
  copies et vues matérialisées. Le mécanisme, les délais de rafraîchissement et
  les contrôles restent à définir et à tester. Une vue ordinaire lit ses sources ;
  sa présence ne démontre ni une politique d'effacement ni une restriction d'accès.
- Inclure les sources, exports, sauvegardes et éventuelles répliques dans l'analyse
  des traitements concernés ; la conservation des anomalies historiques ne vaut
  pas décision de conservation indéfinie des données personnelles.
- Aucune durée de conservation, procédure de purge ou contrainte de localisation
  n'est inventée ici. La contrainte spécifique imposée au groupe reste à obtenir.

## G - Cohérence, dépendances et points restant à confirmer

La vérification documentaire croise le sujet (exigences L4, L5 et L6), le
[schéma relationnel L1](../L1_modelisation/schema_relationnel.md), les règles
tracées en L1, les requêtes L2 et les mesures A à D. Elle ne constitue pas un
test de sécurité ou de transaction distribuée.

| Sujet | Constat et dépendance |
| --- | --- |
| Chargement métier | Les dernières vérifications locales montraient USAGER, USAGER_SOURCE, RESSOURCE et OPERATION vides. Le chargement L2 concerne les BRUT_* et les vues ; le passage au modèle métier reste à établir sans modifier L1-L5 sans autorisation. |
| Identité et éligibilité | L1 distingue les identifiants sources des personnes rapprochées par USAGER_SOURCE. La définition métier de l'éligibilité reste à confirmer : aucun attribut d'éligibilité n'est défini dans le modèle examiné. Ne pas inventer un statut d'adhésion. |
| L4 — transaction | Coordonner l'interface du package de réservation, le périmètre du commit/rollback, les contrôles de date et de places, les verrous et erreurs. Démontrer le tout ou rien et la concurrence avec deux sessions. Les groupes historiques ne prouvent pas ces garanties. |
| L4 — audit | Identifier l'articulation avec les triggers et le journal d'audit demandés ; préciser les événements et données utiles sans recopier inutilement les coordonnées. Aucun audit de réservation n'est démontré ici. |
| L5 — accès | Définir avec L5 l'authentification, les autorisations, les privilèges de consultation/exécution et les restrictions d'écriture directe. Prévoir les preuves positives et négatives par compte ; aucun contrôle métier ne peut être déduit d'une exécution administrateur. |
| L5 — performances et copies | Aligner les requêtes cibles, les éventuelles vues matérialisées ou partitions, les index, la fraîcheur des copies et les restrictions de reporting. Les performances distribuées restent à mesurer. |
| L6 — distribution | L'analyse prépare l'allocation par site et les lectures globales. Les schémas, liens, vues globales, panne/reprise, sharding et classement CAP/PACELC exigés par le sujet restent des travaux ultérieurs. |
| Contrainte imposée et supports | Obtenir la contrainte du groupe et les laboratoires M3/kit pour confirmer les choix possibles. Aucune localisation obligatoire, durée de conservation ni topologie n'est supposée. |

Les travaux L4/L5 ne sont pas présents dans les fichiers examinés : leurs interfaces
et garanties sont à confirmer, et non à présumer absentes de tout travail du groupe.
Les objectifs d'accès définis en F remplacent le précédent point ouvert sur les
besoins de sécurité ; leurs mécanismes restent ouverts. Le niveau de fraîcheur
acceptable pour le reporting, les durées de conservation et le traitement détaillé
des rectifications/effacements restent également à confirmer.

### Preuves à produire ultérieurement

- Reconstitution globale sans perte ni doublon et rapprochement avec les contrôles
  sources applicables, en conservant les anomalies historiques dans leur périmètre.
- Groupe entièrement enregistré en cas de succès ; aucune réservation du groupe
  ajoutée en cas de refus ; absence de nouveau dépassement sous concurrence.
- Panne et reprise sans succès partiel annoncé ; état final et erreurs conservés.
- Isolation des réservations d'un adhérent ; refus des accès d'un autre adhérent
  et des accès non justifiés du personnel aux autres salles.
- Reporting global utile sans coordonnées inutiles ; impossibilité des écritures
  directes non autorisées ; séparation des comptes techniques et métier.
- Rectifications, effacements et actualisation des éventuelles copies vérifiés
  selon la politique qui sera retenue, sans délai ni résultat anticipé.

Ces éléments sont des tests attendus, pas des résultats obtenus. Le contrôle des
accès relève notamment de L5 ; les tests de transaction relèvent de L4 et de son
intégration ultérieure dans L6.

## Options étudiées pendant L6.1

Ces pistes retracent l'état de l'analyse L6.1 avant la décision logique L6.2.
La comparaison et le choix hybride désormais validé sont consignés dans
[architecture_logique.md](architecture_logique.md). Le kit local Oracle a été
retrouvé pendant l'étude physique ; les supports du laboratoire M3 restent à obtenir.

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
- Les opérations locales/globales sont validées en E et les hypothèses d'accès
  en F. L'allocation logique hybride est validée dans le document L6.2 ; le choix
  physique, les mécanismes d'accès et la fraîcheur du reporting restent à décider.
  La contrainte imposée au groupe reste à obtenir.
- La concentration journalière par site en janvier 2026 est mesurée en section D.
  La charge intrajournalière et la comparaison avec janvier 2025 restent à analyser.
- Temps, plans, blocs lus, tests de concurrence, pannes et latences : **À mesurer**.
- Clé de sharding et répartition réelle des shards : **À mesurer** ; aucun choix fait.
- Les requêtes de ce script ne restituent ni nom, ni email, ni téléphone ;
  la politique détaillée de protection des données reste à définir selon F et G.
  `cle_personne` dans L2 peut contenir un email et ne doit pas être assimilée
  à un identifiant anonyme.
- Les captures des quatre requêtes et la vérification du script assemblé restent
  à produire. Aucun fichier de preuve n'est créé dans cette première contribution.

## Synthèse L6.1 validée

| Statut | Éléments |
| --- | --- |
| Mesures observées et validées dans la conversation | Répartition des 364 516 réservations valides ; Lyon à 45,86 % ; 23 481 réservations hors rattachement ; 1 958 groupes multisites ; 15 885 réservations le 11 janvier 2026 sur 25 728 en janvier. |
| Besoins métier établis | Préserver les réservations hors rattachement, les lectures globales et le tout ou rien des groupes ; empêcher les nouveaux dépassements ; conserver la traçabilité des sources et anomalies. Les six opérations de E sont validées comme besoins. |
| Hypothèses d'architecture validées | Les six fonctions d'acteurs et les restrictions proposées en F, la minimisation des copies et la séparation des comptes techniques et métier. Leur validation ne crée aucun rôle ni garantie d'accès effective. |
| Décision logique validée ensuite en L6.2 | Paris pour identités, correspondances, groupes et référentiels ; cours et opérations par salle. Voir le document de décision ; aucun choix physique n'est encore approuvé. |
| Contraintes et décisions à confirmer | Contrainte spécifique du groupe, supports M3, validation de la topologie du kit local retrouvé, chargement métier, interface L4, sécurité L5, éligibilité, fraîcheur du reporting, conservation et propagation des effacements. |
| Non implémenté ou non testé par L6.1 | Contrôles d'accès par acteur, procédure transactionnelle distribuée, fragmentation, liens et vues globales, panne/reprise, synchronisation des copies, sharding et performances distribuées. |
| Preuves restantes | Captures des quatre requêtes, exécution du script assemblé et tests ultérieurs listés en G. Les valeurs non mesurées restent indiquées « À mesurer ». |

L6.1 et la décision logique L6.2 sont validées. La documentation physique reste
une proposition. Toute création d'objet, modification de permissions ou de données,
ainsi que tout travail L7, restent hors de cette mise à jour documentaire.
**Arrêt avant l'implémentation : attendre la validation explicite du plan physique.**
