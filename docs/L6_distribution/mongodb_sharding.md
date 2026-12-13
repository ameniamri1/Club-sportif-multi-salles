# L6 — Sharding MongoDB du catalogue

## Mise en œuvre testée le 1er décembre 2026

La collection `groupe08_l6_l7.cours` contient les 28 571 cours du CSV, sur deux
shards du laboratoire dédié. Le [guide MongoDB](guide_mongodb.md) donne
les commandes, modèles et preuves. Cette partie couvre la collection shardée de
L6 et fournit un catalogue réutilisable. Elle ne remplace pas la fragmentation Oracle.

Le cluster du kit existant n'a pas pu démarrer complètement : le port hôte 27018
de `shard1a` est déjà occupé par `aquasave-mongo`. Ce service n'a pas été interrompu.
Un Compose dédié sans ports publiés a permis de tester sans modifier le kit.
Les anciens conteneurs du kit démarrés pour le diagnostic ont été remis à l'arrêt.

## Clés comparées sur les données

| Clé candidate | Mesure locale | Conséquence |
| --- | --- | --- |
| `id_salle` | 3 valeurs ; 6 318 / 9 042 / 13 211 cours | Faible cardinalité, Lyon représente environ 46,24 % du catalogue |
| `_id` croissant | 28 571 valeurs distinctes | Identifiant unique, mais les nouvelles valeurs arrivent en bout de plage |
| `_id: "hashed"` | 28 571 valeurs distinctes avant hachage ; 14 067 / 14 504 documents observés après import | Choix retenu pour répartir le catalogue et cibler la lecture du détail |

Les mesures portent sur les **cours**, et non les 364 516 réservations valides
étudiées dans l'analyse Oracle. Les deux populations ont des répartitions différentes.
Le hachage est effectué par MongoDB ; aucune simulation Python n'est présentée
comme une distribution physique.

La collection vide est shardée avec six chunks initiaux. Un index secondaire
`{id_salle: 1, categorie: 1, debut_local: 1}` sert la recherche catalogue.
La lecture du cours 1 produit `SINGLE_SHARD`. La recherche par salle et période
interroge les deux shards et fusionne les résultats : c'est le coût accepté de
ce choix, mesuré dans le plan `SHARD_MERGE_SORT`.

Le shard ne désigne pas une ville : aucune zone géographique n'est configurée.
Si la contrainte du groupe impose une localisation par salle, ce choix devra
être revu, par exemple avec une clé composée et des zones. La contrainte reste
inconnue ; aucune conformité à une règle non fournie n'est affirmée.

## Panne, cohérence et disponibilité

Le laboratoire comprend un replica set de configuration et deux replica sets de
shards, chacun à **un seul membre**, sur un seul ordinateur. Il n'offre pas de
tolérance à la perte d'un membre ni de bascule vers une réplique secondaire.
La panne/reprise réellement testée est décrite dans le guide MongoDB : erreur de lecture
globale pendant l'arrêt du shard 1, autre shard lisible, contenu intégral retrouvé
après redémarrage du même volume.

## CAP / PACELC : portée du classement

| Choix | En cas de partition ou perte d'un nœud | Sans panne et limites de classement |
| --- | --- | --- |
| Oracle T1, proposé dans le plan existant | Une seule base : l'isolement de schémas ne crée pas de tolérance aux partitions entre serveurs | Transaction locale ; liens de lecture distincts. Une étiquette CAP distribuée n'est pas démontrée par cette topologie |
| MongoDB du laboratoire | Pour les données d'un shard perdu, préférence pour l'échec plutôt qu'un résultat global incomplet ; orientation CP pour ce chemin de lecture | Primaires uniques, pas de réplique de secours. Les réglages de lecture/écriture et l'absence de réplication ne permettent pas de conclure à une cohérence globale linéarisable ni de mesurer un arbitrage PACELC |

L'observation d'une panne de processus n'est pas une expérience de partition réseau.
Un classement de production doit préciser la réplication, les niveaux de lecture
et d'écriture, les lectures obsolètes tolérées et leurs mesures ; le nom du moteur
ne suffit pas. Le tableau rend explicite ce qui reste à compléter pour L6.

## Suite Oracle et éléments restant à obtenir

- Obtenir la contrainte du groupe et confirmer la topologie physique Oracle.
- Précontrôler l'environnement Oracle et l'état des comptes L6 ; les scripts E2
  préexistants sont des préparations, sans exécution attestée dans cette session.
- Mettre en œuvre les fragments, les liens privés, les vues globales et leurs
  contrôles de complétude/disjonction, puis tester une panne et sa reprise Oracle.
- Coordonner le chemin d'écriture et les droits avec les responsables L4/L5.
- Compléter le classement CAP/PACELC selon les configurations finalement retenues.
- Ajouter les captures du rapport et les décisions au format ADR avec l'équipe.

Source : [MongoDB — choisir une clé de sharding](https://www.mongodb.com/docs/manual/core/sharding-choose-a-shard-key/).
