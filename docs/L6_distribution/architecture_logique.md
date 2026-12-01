# L6.2 - Comparaison et architecture logique validée

## Statut et périmètre

Décision logique validée par Ameni le 2 novembre 2026. Cette validation ne porte
ni sur le déploiement physique, ni sur la création d'objets ou le chargement de
données. Le [plan physique](plan_deploiement_oracle.md) reste une proposition
soumise à validation distincte. Aucun travail MongoDB ou L7 n'est commencé ici.

Ce document est une fiche de conception L6, pas un ADR final prétendant que les
options ont été expérimentées. Les durées, blocs lus et performances distribuées
restent **À mesurer**.

## Sources et origine des propositions

- Projet_Plateforme_de_donnees_sujet.pdf, page 2, rubrique L6 ; voir la transcription
  exacte et ses limites d'interprétation dans le plan physique.
- [Schéma relationnel L1](../L1_modelisation/schema_relationnel.md) et
  [traçabilité des règles](../L1_modelisation/tracabilite_regles.md).
- [Mesures et besoins validés L6.1](analyse_besoins.md), sections A à G.
- Documentation officielle Oracle : [contraintes](https://docs.oracle.com/en/database/oracle/oracle-database/26/sqlrf/constraint.html),
  [gestion distribuée](https://docs.oracle.com/en/database/oracle/oracle-database/26/admin/managing-a-distributed-database.html)
  et [transactions distribuées](https://docs.oracle.com/en/database/oracle/oracle-database/26/admin/distributed-transactions-concepts.html).

La comparaison et l'allocation sont des propositions d'architecture du projet.
Les règles Oracle sont issues de la documentation officielle ; leur lecture ne
remplace pas les expériences. Le laboratoire M3 n'a pas été consulté : ses méthodes
et la portée de la panne attendue restent à confirmer.

## Contexte mesuré

| Mesure | Valeur | Incidence |
| --- | ---: | --- |
| Réservations valides | 364 516 | Population historique à reconstruire |
| Part de Lyon | 45,86 % | Fragments de tailles inégales |
| Réservations hors rattachement | 23 481 | Identité utilisable au-delà de la salle de rattachement |
| Groupes multisites | 1 958 sur 2 834 | Coordination métier nécessaire |
| Réservations du 11 janvier 2026 | 15 885 sur 25 728 en janvier | Pic journalier commun aux trois salles |

Les 93,56 % de réservations sur la salle de rattachement ne mesurent pas le nombre
de transactions exécutables sans accès distant : celui-ci dépend de l'allocation.

## Trois options comparées

| Critère | A - Autorité transactionnelle centrale et copies locales de lecture | B - Répartition des usagers par rattachement, cours et réservations par salle | C - Architecture hybride |
| --- | --- | --- | --- |
| Lectures locales | Copies disponibles selon leur fraîcheur | Usagers du site et cours locaux accessibles | Cours et occupation du site accessibles ; identités centrales |
| Accès intersites | Actualisation des copies et écritures au centre | Usagers hors rattachement, parrainage et groupes | Identités au centre et fragments des cours concernés |
| Groupes multisites | Écritures centralisées ; copie à actualiser | Coordination des sites et des identités | Coordination au siège des fragments de réservation |
| Cohérence | Une autorité ; risque de copies périmées | Unicité des personnes et références plus complexes | Autorité unique sur les identités et groupes ; intégrité entre fragments à organiser |
| Performances | Risque de concentration centrale ; à mesurer | Échanges et coordination variables ; à mesurer | Compromis entre localité et accès central ; à mesurer |
| Données personnelles | Coordonnées pouvant rester centrales | Coordonnées dans le site de rattachement | Coordonnées centrales sans réplication générale |
| Disponibilité | Centre nécessaire aux écritures | Dépend des sites réellement nécessaires | Centre nécessaire à certaines opérations ; panne locale à traiter explicitement |
| Risques et coût | Maintenance des copies ; adéquation L6 à confirmer si simples copies | Routage, contraintes globales et rapprochement des personnes | Dépendance au siège et coordination des groupes |

Une répartition par rattachement pourrait devenir préférable si la contrainte
imposée interdit la centralisation des coordonnées. Cette contrainte est inconnue.
Une réplication multimaître des réservations n'est pas proposée : aucun besoin ni
protocole mesuré ne justifie ici sa complexité pour le contrôle des places.

## Décision logique validée

Retenir C : autorité centrale au siège pour les personnes, leurs correspondances,
les groupes et référentiels ; fragments de cours et réservations dans les salles.
Cette décision préserve les opérations hors rattachement et le tout ou rien des
groupes, sans réplication non justifiée des coordonnées personnelles.

| Table | Options étudiées | Allocation validée et justification |
| --- | --- | --- |
| USAGER | Centrale ; par rattachement ; copies limitées | Paris : une autorité pour l'identité, l'email normalisé unique et le parrainage |
| USAGER_SOURCE | Centrale ; avec les fragments d'usagers | Paris : conserver le lien aux sources sans le diffuser aux salles |
| RESSOURCE | Centrale ; par salle ; catalogue répliqué | Salle de id_site : une séance appartient à un seul site |
| OPERATION | Centrale ; par cours ; par rattachement de l'usager | Fragment dérivé du site du cours pour rapprocher inscription et capacité |
| GROUPE_OPERATION | Centrale ; site coordinateur ; références diffusées | Paris : groupe global sans lui inventer un site propriétaire |
| SITE | Centrale ; copies contrôlées | Paris : une autorité de référence ; aucune copie initialement retenue |
| CATEGORIE | Centrale ; copies contrôlées | Paris : identifiants et libellés gérés sous une autorité |

LOT_SOURCE et les BRUT_* restent la référence source préservée. Aucun déplacement
ou effacement des objets AMENI ou des schémas des TP n'est autorisé par ce document.

## Schéma logique

```mermaid
flowchart TB
    P["Paris : identités, correspondances, groupes et référentiels<br/>Coordination métier et lectures globales"]
    V["Villeurbanne : RESSOURCE du site 2<br/>OPERATION de ces ressources"]
    N["Vénissieux : RESSOURCE du site 3<br/>OPERATION de ces ressources"]
    L["Lyon : RESSOURCE du site 4<br/>OPERATION de ces ressources"]
    P --- V
    P --- N
    P --- L
```

Paris a un rôle de coordination proposé et validé, pas de salle d'exploitation
inventée. Villeurbanne, Vénissieux et Lyon gèrent chacun leurs cours et inscriptions.
Lyon porte le plus gros volume observé ; cela ne suffit pas à dimensionner un serveur.

## Invariants et lectures globales

- Fragmenter RESSOURCE par id_site = 2, 3 ou 4 ; ne pas ajouter de cours au siège.
- Affecter chaque OPERATION à la salle de sa RESSOURCE. Le site reste dérivé,
  sans ajout automatique de colonne id_site dans OPERATION.
- Garantir complétude et disjonction : une ressource et une opération dans un
  seul fragment, sans perte lors de la reconstruction globale.
- Préserver les identifiants sources ; organiser l'unicité des nouveaux identifiants
  au-delà des PK locales. Aucun générateur indépendant par salle sans coordination.
- Reconstituer les lectures globales par union des fragments. Les vues globales
  ne sont ni une procédure d'écriture ni une preuve d'autorisation par acteur.
- Préserver les règles L1 : dates, montants, places et références. Les 553 opérations
  invalides restent dans l'archive ; les 38 dépassements historiques ne sont pas
  effacés pour rendre le jeu artificiellement conforme à un invariant initial neuf.

## Contraintes de cohérence à lever avant implémentation

Oracle exige que parent et enfant d'une FK déclarative soient dans la même base.
Dans une même PDB, les schémas peuvent se référencer avec les privilèges appropriés.
Entre bases distinctes, une FK ne peut pas simplement pointer à travers un lien :
des contrôles complémentaires doivent couvrir insertions, modifications et suppressions.
Il ne suffit pas de vérifier l'existence d'un parent une fois lors du chargement.

Une transaction entre bases utilise les mécanismes distribués Oracle, dont le
commit en deux phases. En cas d'issue incertaine, conserver l'identifiant de demande
et vérifier l'état avant relance. Ne pas annoncer un rollback automatique certain
pour toutes les erreurs réseau. Le 2PC ne remplace pas les verrous de capacité.

Le choix physique recommandé dans le plan conserve les FK dans une même PDB et
utilise des transactions locales entre schémas pour l'écriture. Il ne sera pas
présenté comme une preuve de commit entre serveurs indépendants.

## Dépendances et réserves

- Chargement métier à préparer ; les sources/vues L2 ne peuplent pas les tables
  métier. Ne pas confondre données d'analyse et chemin transactionnel actif.
- L4 : convenir du contrat du package, du commit/rollback, des contrôles de dates,
  verrous et erreurs, ainsi que de l'audit. Aucune adaptation de L4 n'est faite ici.
- L5 : convenir des autorisations, vues restreintes et comptes de test. Une simple
  vue SQL ne démontre pas l'isolation des réservations d'un adhérent.
- Contrainte imposée, conservation et effacement à confirmer ; ne pas centraliser
  des coordonnées en violation d'une contrainte qui serait fournie ultérieurement.
- Le kit local Oracle a été retrouvé ; les supports du laboratoire M3 et les
  instructions détaillées sur la panne restent manquants.

La décision logique est validée. Le plan physique et chaque étape technique
nécessitent une autorisation distincte. Aucune garantie distribuée n'est testée ici.
