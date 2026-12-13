# L6.2 - Plan de déploiement physique Oracle

## Statut

Le rejeu du 13 décembre 2026 a mis en œuvre les fragments et les vues globales sur quatre schémas d’une même PDB. Le [compte rendu du rejeu](rejeu_oracle.md) décrit les scripts et les résultats effectivement obtenus. Le plan ci-dessous conserve les variantes et hypothèses de l’étude initiale.

Proposition du 2 novembre 2026, à valider avant toute étape technique.
L'[architecture logique hybride](architecture_logique.md) seule est validée.
Aucun rôle, schéma, lien, table, procédure, vue ou donnée n'est créé par ce plan.
Les scripts techniques cités comme futurs ne sont pas encore écrits ou exécutés.
Aucun travail MongoDB ni L7 n'est commencé.

## 1. Exigences exactes et portée de la panne

Source relue : Projet_Plateforme_de_donnees_sujet.pdf, page 2, ligne L6 :

> fragmentation de vos données par site, mise en œuvre avec plusieurs schémas,
> des liens et des vues globales ; une panne de site et sa reprise ; une collection
> MongoDB shardée avec une clé de sharding justifiée par la répartition mesurée ;
> le classement CAP / PACELC de vos choix

| Exigence écrite | Traduction proposée | Ce que le sujet ne précise pas |
| --- | --- | --- |
| Plusieurs schémas | Un schéma Paris et un par salle | Nombre de bases ou de serveurs indépendants |
| Des liens | Database links privés pour les lectures globales | Liens obligatoirement entre instances distinctes |
| Vues globales | Reconstruction en lecture des ressources et opérations | Obligation d'écrire directement dans ces vues |
| Panne de site et reprise | Protocole isolé avec état initial, erreur exacte et contrôle après reprise | Acceptation d'une indisponibilité logique plutôt que d'un arrêt de service |
| MongoDB et CAP/PACELC | Travail ultérieur restant obligatoire | Aucun de ces points n'est satisfait par cette seule étude Oracle |

**Le sujet seul ne permet pas d'affirmer qu'une révocation d'accès représente
la panne attendue par l'enseignante.** Le laboratoire M3 n'est pas disponible.
La validation du plan doit accepter explicitement sa portée pédagogique ou conduire
à une variante avec services Oracle indépendants avant de figer les tests de panne.

## 2. Environnement constaté en lecture seule

Inspection Docker du 2 novembre 2026 ; aucune connexion SQL pendant cette étude.

| Élément | Observation |
| --- | --- |
| Conteneur Oracle | oracle-bdd, actif et healthy lors de l'inspection |
| Image configurée | gvenzl/oracle-free:23-slim |
| Identifiant de l'image locale | sha256:6d61d267a3b978c24c5ac1790e62e927416a0aec446bd86e4b3a1527562757bd |
| Version serveur relevée antérieurement | Oracle AI Database 26ai Free, 23.26.3.0.0 ; non réinterrogée ici |
| Service local | freepdb1, port hôte 1521 vers 1521 du conteneur |
| PDB et propriétaire des sources | FREEPDB1 ; AMENI ; lot local 1 lors des mesures |
| Volume persistant | bdd-relationnel_oracle-donnees vers /opt/oracle/oradata |
| Réseau existant | bdd-relationnel_default |
| Ressources annoncées par Docker | 16 CPU ; 16 615 620 608 octets de mémoire totale ; mémoire libre non mesurée |
| Mémoire plafonnée du conteneur | Pas de limite explicite observée ; ce n'est pas une réservation de mémoire |
| Autres services actifs | Deux services d'un autre projet ; ni arrêt ni modification prévus |

L'identifiant d'image est une empreinte locale, pas un digest de registre à copier
dans une déclaration de déploiement. Le tag peut évoluer : relever version et digest
disponible lors d'une reproduction, sans changer l'image existante automatiquement.

Le montage du conteneur a permis de retrouver le kit local, puis de lire son
LISEZMOI.txt, le Compose Oracle/MySQL et son script d'initialisation CLUB.
Le kit prévoit une instance Oracle persistante et un compte de TP CLUB ; il ne
fournit pas dans les fichiers lus un déploiement à quatre bases Oracle.
Les chemins de ces montages sont propres à cette installation : aucune future
commande du projet ne devra dépendre d'un chemin absolu de l'ordinateur d'Ameni.

Les informations de connexion du kit ne sont pas recopiées dans Git. Son compte
de TP n'est pas un modèle de moindre privilège pour les futurs comptes métier.

## 3. Topologie physique proposée

### Variante T1 recommandée sous réserve du laboratoire

Conserver le conteneur, l'image et le volume existants. Dans FREEPDB1, ajouter
ultérieurement quatre schémas dédiés L6, sans réutiliser les schémas des TP.

| Emplacement proposé | Contenu prévu |
| --- | --- |
| AMENI existant | Sources BRUT_*, LOT_SOURCE, vues L2 et objets L1-L5 préservés |
| L6_PARIS, nouveau | USAGER, USAGER_SOURCE, GROUPE_OPERATION, SITE, CATEGORIE ; point de coordination et vues globales |
| L6_VILLEURBANNE, nouveau | RESSOURCE id_site = 2 ; OPERATION des cours correspondants |
| L6_VENISSIEUX, nouveau | RESSOURCE id_site = 3 ; OPERATION des cours correspondants |
| L6_LYON, nouveau | RESSOURCE id_site = 4 ; OPERATION des cours correspondants |

Les noms sont proposés, non réservés. Vérifier leur absence avant création et
refuser tout écrasement. Aucun déplacement, renommage ou suppression d'objet
existant n'est prévu. Les noms accentués des villes restent dans les données.

Deux chemins sont distingués pour préserver l'intégrité et éviter une ambiguïté :

- **Lecture L6 par liens** : liens privés du centre vers les accès de lecture des
  salles, et vues globales reposant sur ces liens. Reconnexion au service de la
  même PDB : ce sont des liens en boucle locale, pas des réseaux géographiques.
- **Écriture métier dans T1** : procédure contrôlée visant directement les objets
  qualifiés par schéma dans la même PDB, sans commit autonome d'une salle. Les FK
  sont locales ou entre schémas de cette PDB. La transaction est locale à une base,
  même si le groupe concerne plusieurs salles. Ce n'est pas une preuve de 2PC.

L'accès d'un database link utilise une autre session. Les lectures via liens ne
doivent pas servir à prouver la visibilité d'écritures non validées de la session
appelante. Le contrôle de capacité utilise le chemin transactionnel direct.

### Connexions et configuration reproductibles

- Depuis SQL Developer : hôte configurable, port hôte configuré, service freepdb1,
  utilisateur correspondant au schéma ou compte de test autorisé.
- Depuis Oracle pour un lien : utiliser l'adresse du service vue depuis le
  conteneur, avec son listener interne. Pour T1, une connexion locale au listener
  est une candidate à vérifier ; ne pas confondre ce localhost avec celui de Windows.
- Lot source, propriétaire source, noms des schémas, service et paramètres réseau
  seront des entrées explicites des scripts futurs, pas des chemins absolus.
- Exécuter les futurs scripts avec F5 dans SQL Developer, sous la connexion indiquée
  pour chacun. Les opérations d'administration auront leur connexion distincte.
- Fournir les secrets à l'exécution, hors des fichiers versionnés et des captures.
  Ne pas recopier les identifiants du kit ni utiliser de lien public.
- Fixer le contexte NLS nécessaire aux lectures L2 ; le lot n'est pas universellement 1.

### Variante T2 si une panne indépendante est exigée

Conserver le centre existant et étudier trois services Oracle de salle, chacun
avec stockage persistant distinct et réseau Docker commun contrôlé. Les services
de salle seraient nommés par DNS Docker ; les éventuels ports hôte seraient distincts
et configurables. Aucun partage du volume oradata entre instances.

T2 permettrait d'arrêter une salle sans arrêter le centre, mais exige de reprendre
la conception des FK distantes, la coordination 2PC, les droits, la récupération,
les ressources et la configuration du kit. La mémoire totale observée ne prouve pas
que quatre instances simultanées sont supportables. Un essai de capacité et une
validation spécifique sont nécessaires ; aucun service ne sera lancé ici.

La décision entre T1 et T2 ne peut pas être remplacée par l'affirmation qu'un compte
verrouillé ou un lien cassé équivaut à la perte d'un serveur indépendant.

## 4. Tables métier vides et chargement proposé

Le chargement L2 ne remplit pas les tables métier L1. La dernière vérification
locale les montrait vides ; une nouvelle vérification en lecture seule sera nécessaire.

**Proposition pour T1 : charger directement les futures structures métier L6 dédiées,
en laissant les objets AMENI existants inchangés.** Elles reprendraient le modèle
L1 et ses invariants avec des propriétaires différents. Les tables L1 vides ne
deviendraient pas une deuxième autorité d'écriture. Si L4 exige leur peuplement,
obtenir une autorisation et revoir ce choix avant chargement, sans double écriture
implicite entre AMENI et L6.

| Ordre de chargement futur | Traitement et contrôle |
| --- | --- |
| 1. SITE et CATEGORIE au centre | Reprendre les quatre sites et les cinq catégories ; conserver un dictionnaire déterministe des identifiants |
| 2. USAGER au centre | Normaliser les emails comme L2 ; une personne par email renseigné, une personne distincte par ligne sans email ; examiner tout conflit de coordonnées avant choix |
| 3. USAGER_SOURCE au centre | Correspondance de chaque ligne source vers la personne ; FK vers la source AMENI dans T1 avec les droits appropriés |
| 4. RESSOURCE par salle | Valeurs typées et catégorie résolue ; contrôle du site imposé au fragment ; aucun cours artificiel pour les références absentes |
| 5. GROUPE_OPERATION au centre | Créer les groupes référencés par les opérations admises ; ne pas inventer de propriétaire ou de site de groupe |
| 6. OPERATION par cours | Résoudre id_usager via USAGER_SOURCE ; conserver dates, places, montant, statut et groupe ; vérifier les références et les règles d'admission |

Attendus conditionnels à l'admission de toutes les lignes valides connues :

| Objet ou population | Attendu de référence |
| --- | ---: |
| USAGER | 20 416 |
| USAGER_SOURCE | 20 467 |
| RESSOURCE Villeurbanne / Vénissieux / Lyon | 6 318 / 9 042 / 13 211 |
| OPERATION Villeurbanne / Vénissieux / Lyon | 81 657 / 115 680 / 167 179 |
| OPERATION total | 364 516, annulations valides comprises |

Ces nombres ne sont pas des chargements déjà obtenus dans les schémas L6.
Préserver les 553 lignes invalides dans BRUT_OPERATION, avec leur traçabilité.
Ne pas éliminer les 38 dépassements historiques. Toute autre anomalie d'admission
doit être rapportée avant de changer les attendus. Aucun parrainage n'est inventé.

Précontrôler les sources, exécuter une copie sous sources stables et comparer le
contenu dans les deux sens, pas seulement les totaux. Séparer le DDL (commits
implicites) du chargement DML. Un échec après DDL ne supprime pas les tables ;
aucune relance ne doit effacer, doubler ou écraser des données existantes.

## 5. Clés étrangères, identifiants et transactions

| Référence | Dans T1 | Si T2 est retenue |
| --- | --- | --- |
| OPERATION vers RESSOURCE | FK dans le schéma de salle | FK locale possible dans chaque base de salle |
| OPERATION vers USAGER et GROUPE_OPERATION | FK vers L6_PARIS, même PDB, droits REFERENCES ciblés | Pas de FK déclarative à travers un lien ; protocole complet requis |
| RESSOURCE vers SITE et CATEGORIE | FK vers L6_PARIS dans la même PDB | Contrôle de références distantes à concevoir |
| USAGER vers SITE et vers son parrain | FK centrales | FK centrales si ces tables restent dans la base du centre |
| USAGER_SOURCE vers USAGER et source brute | FK centrales et vers AMENI, même PDB | Placement de l'archive et des correspondances à conserver compatible |

Ne pas remplacer ces FK par des contraintes de vue non appliquées ou par une simple
requête de vérification initiale. Les suppressions et modifications de parents
doivent rester sûres sous concurrence. Les restrictions du modèle L1 sont préservées.

Les PK de fragments ne suffisent pas à garantir l'unicité globale. Pour T1,
proposition : allocation centrale des nouveaux identifiants de cours et opérations,
initialisée au-delà des identifiants importés, accessible uniquement par le chemin
métier autorisé ; contrôle des doublons interfragments au chargement. Des valeurs
de séquence consommées après rollback ne sont pas une perte de réservation.
Ne pas autoriser les comptes opérationnels à imposer librement un identifiant ou
changer le site d'un cours. Le déplacement de cours est hors du premier périmètre
et devra avoir un protocole explicite si requis.

L4 doit préciser : identité/éligibilité, ordre stable de verrouillage des ressources,
capacité calculée sur les confirmations admises, dates, atomicité du groupe,
responsabilité unique du commit/rollback, erreurs et relance. La disponibilité
affichée n'est pas une réservation. Les annulations et changements de capacité
devront respecter le même protocole de concurrence.

T1 : transaction interschémas locale, pas de garantie de serveurs indépendants.
T2 : coordination distribuée Oracle et gestion des transactions en doute, des
délais et des demandes rejouées. Une coupure pendant commit ne justifie pas une
relance aveugle. Le 2PC ne protège pas seul contre la sur-réservation.

## 6. Dépendances L4/L5 et protection des données

- Les fichiers examinés ne fournissent pas le contrat L4 ou la sécurité L5.
  Ne pas réécrire leurs objets ni supposer les garanties du groupe déjà livrées.
- Proposer un adaptateur L6 seulement après accord sur les noms, signatures,
  propriétaires et transactions attendus par L4. Si l'adaptation exige de toucher
  L4, demander une autorisation distincte.
- Distinguer propriétaire de données, compte d'exécution, compte de lecture et
  administrateur. Les comptes opérationnels ne disposent pas de privilèges ANY
  ou d'un accès administrateur par défaut. Aucun rôle n'est créé par ce plan.
- Database links privés avec droits minimaux, pas de mot de passe dans Git ;
  ne pas donner les droits du compte propriétaire à un simple lecteur.
- Aucune réplication des noms, emails ou téléphones dans les salles. L'identifiant
  interne suffit lorsque le besoin le permet ; il n'anonymise pas l'historique.
- La vue globale brute des opérations ne doit pas être accordée automatiquement
  au reporting. Les restrictions et agrégations doivent suivre la matrice L6.1.
- L'isolation par adhérent exige authentification et autorisations ; une vue SQL
  seule ne prouve rien. Tester les autorisations et les refus avec L5.
- Contrainte du groupe, conservation, effacement et traitement des copies restent
  à confirmer, sans durée ou localisation inventée.

## 7. Étapes techniques futures, une validation par étape

Ce tableau est un plan ; aucune étape n'est lancée par cette documentation.
Ameni écrit et exécute les scripts SQL dans SQL Developer ; l'assistant analyse
les résultats. Ne pas exécuter de SQL à sa place sans instruction explicite.

| Étape | Prérequis et action limitée | Tests et preuves attendus | Condition de sortie |
| --- | --- | --- | --- |
| E0 - Contrat physique | Valider T1 ou T2, portée de panne, contrainte et compatibilité kit | Fiche de topologie, sources, réserves et décision explicite | Pas de création tant que la topologie n'est pas approuvée |
| E1 - Précontrôle | Connexions en lecture seule : version, PDB, encodage, propriétaires, données, NLS, noms libres ; examiner capacité et droits | Sorties datées, connexion visible ; cohérence avec lot source ; contrôle des objets L1-L5 | État initial connu, aucune collision |
| E2 - Schémas et accès | Créer seulement les quatre propriétaires puis les accès minimaux validés | Comptes, quotas, droits attendus et refus ; aucune modification des comptes des TP | Périmètre limité aux nouveaux objets |
| E3 - Structures | Créer tables centrales et fragments, PK/FK/CHECK ; préparer génération d'identifiants | Objets valides, contraintes ENABLED/VALIDATED ; refus de mauvaises références et mauvais sites sur données de test contrôlées | Invariants structurels vérifiés |
| E4 - Chargement métier | Sources stables, traitement explicite des identités ; charger dans l'ordre de la section 4 | Comptages, correspondances, différences bidirectionnelles, anomalies conservées et contrôles applicables | Aucun écart inexpliqué, aucune double autorité |
| E5 - Liens | Configurer uniquement les liens privés de lecture et connexions de salle | Test de chaque destination, propriétaire réellement contacté, absence d'accès excessif ; aucun secret dans captures | Chemins de lecture identifiés |
| E6 - Vues globales | Définir les unions globales et les accès restreints | Complétude, disjonction, totaux et contenu comparés aux sources admises ; refus des accès non prévus | Lectures globales vérifiées |
| E7 - Intégration L4/L5 | Adapter le chemin transactionnel après accord, préparer deux sessions | Groupe réussi/refusé, cas local/multisite, concurrence, dates et accès interdits ; messages exacts et état final | Aucune garantie présumée sur les historiques |
| E8 - Panne et reprise | Protocole approuvé et périmètre isolé ; section 8 | État initial, erreur exacte, portée de la panne, reprise, contenu et contraintes après reprise | Pas de succès partiel ; pas de perte ou doublon |
| E9 - Reproduction et bilan | Rejouer dans l'environnement neuf validé, sans supprimer l'existant ; documenter CAP/PACELC selon les garanties réelles | Versions, ordre, configurations sans secrets, résultats, limites et écarts | Acceptation de la partie Oracle ; MongoDB reste un travail séparé |

Les preuves seront conservées dans un futur sous-dossier L6 dédié, après
autorisation. Aucune capture ni sortie fictive n'est ajoutée à ce plan.

## 8. Panne : protocole proposé et limites

### T1 - Indisponibilité du chemin de lecture d'une salle logique

1. Établir une lecture locale et une lecture globale réussies, leurs comptages
   et l'état des droits du compte dédié au lien de lecture de la salle choisie.
2. Fermer les sessions de test et liens utilisés, puis simuler une indisponibilité
   uniquement sur cet accès de lecture dédié, sans toucher aux comptes des TP.
   Le mécanisme exact sera proposé après contrôle des privilèges et approbation.
3. Depuis une nouvelle session, exécuter la même lecture globale et conserver
   l'erreur réelle. Une vue globale doit signaler l'échec, pas masquer le site
   indisponible en retournant un résultat incomplet présenté comme total.
4. Vérifier qu'une lecture directe d'une autre salle fonctionne encore.
5. Restaurer exactement les droits ou l'accès modifiés ; rouvrir une connexion,
   comparer volumes, contenu et contraintes à l'état initial.

**Ce test démontre une indisponibilité d'accès logique.** Dans T1, l'écriture
métier directe entre schémas peut rester opérationnelle malgré l'échec du lien
de lecture. Ce test ne prouve donc ni une panne serveur, ni une partition réseau,
ni le comportement 2PC, ni l'atomicité en panne. Les tests d'erreurs du package
et de rollback font l'objet de E7 ; leur portée doit être annoncée séparément.
Le verrouillage d'un compte seul n'est pas une preuve suffisante de coupure des
sessions existantes. Aucun message ORA ni temps de reprise n'est prédit.

### T2 - Si l'arrêt d'un service de salle est demandé

Après validation et création d'une topologie distincte, arrêter uniquement le
service de salle choisi, conserver centre et autres salles, observer les requêtes
et transactions affectées, puis redémarrer le même service avec son même volume.
Ne jamais arrêter oracle-bdd dans T1 en prétendant qu'une seule salle est perdue.
Le comportement pendant un commit exige un scénario séparé et la vérification
des transactions en doute ; il ne sera pas déduit d'un simple échec de lecture.

## 9. Reproductibilité et préservation de l'existant

- Ne pas modifier le Compose ni les scripts d'initialisation du kit : ils concernent
  d'autres TP et peuvent contenir des secrets locaux. Les scripts init de l'image
  ne sont exécutés qu'à la première initialisation, pas par simple redémarrage
  d'un volume déjà peuplé. Prévoir des scripts L6 explicites et ordonnés.
- Ne pas recréer le conteneur ou son volume pour ajouter les schémas. Aucun
  nettoyage automatique de volumes, tables ou lots. Toute reprise examine d'abord
  l'état réel et refuse l'écrasement d'objets existants.
- Réutiliser le kit comme prérequis externe ; ne pas embarquer ses secrets ni
  ses chemins absolus. Aucun changement des services d'autres projets.
- Séparer attendus, sorties réelles et valeurs « À mesurer ». La configuration
  observée ici ne prouve pas la relance sur un kit neuf.
- Pour un kit neuf, l'utilisateur installe son kit, exécute L1/L2 sur les CSV,
  valide C1-C9, puis les étapes L6 autorisées dans l'ordre documenté. Le lot local
  sera relevé au chargement ; la référence L4/L5 doit être fixée avant E7.

## 10. Sources techniques et décisions ouvertes

Sources officielles consultées le 2 novembre 2026 :

- [Oracle - Contraintes](https://docs.oracle.com/en/database/oracle/oracle-database/26/sqlrf/constraint.html) : parent et enfant d'une FK dans la même base.
- [Oracle - Gestion distribuée](https://docs.oracle.com/en/database/oracle/oracle-database/26/admin/managing-a-distributed-database.html) : liens et transparence de localisation.
- [Oracle - Transactions distribuées](https://docs.oracle.com/en/database/oracle/oracle-database/26/admin/distributed-transactions-concepts.html) : transactions entre nœuds et transactions en doute.
- [Image gvenzl/oracle-free](https://github.com/gvenzl/oci-oracle-free) : stockage persistant et exécution initiale des scripts init.

Le kit local est une source de configuration observée, pas le support du laboratoire
M3. Le choix T1, l'usage de liens en boucle locale et la simulation d'accès sont
des propositions du projet, pas une méthode attribuée au cours sans preuve.

À valider : T1 et sa portée de panne, ou besoin de T2 ; chargement direct des
structures L6 ; articulation L4/L5 ; contrainte du groupe et support M3.
**Arrêt : attendre la validation explicite avant E1 - Précontrôle, première étape
technique du tableau. Aucune implémentation n'est autorisée par ce document.**
