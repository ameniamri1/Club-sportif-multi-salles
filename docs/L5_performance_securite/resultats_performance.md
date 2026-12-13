# L5 — Résultats de performance

## Première campagne, avant correction numérique

Trois passages ont été collectés avant puis après création des index et de la vue matérialisée, avec la même définition des vues sources.

| Requête | Temps initiaux (s) | Temps optimisés (s) | Médiane initiale (s) | Médiane optimisée (s) |
|---|---|---|---:|---:|
| Q03 | 2,187 ; 2,132 ; 2,166 | 2,198 ; 2,177 ; 2,253 | 2,166 | 2,198 |
| Q04 | 2,891 ; 2,914 ; 2,892 | 2,960 ; 2,990 ; 2,978 | 2,892 | 2,978 |
| Q09 | 1,865 ; 2,112 ; 1,898 | 0,024 ; 0,021 ; 0,015 | 1,898 | 0,021 |

### Accès aux blocs

Les valeurs ci-dessous proviennent de la ligne `SELECT STATEMENT` des plans réels.

| Requête | Buffers initiaux | Buffers optimisés | Reads initiaux |
|---|---:|---:|---:|
| Q03 | 13 635 | 13 642 | 10 865 |
| Q04 | 12 761 | 12 767 | 10 865 |
| Q09 | 12 757 | 288 | 10 865 |

Les lectures physiques après optimisation ne sont pas renseignées dans les sorties collectées.

## Analyse des index

Cinq index ont été créés :

- `IX_BU_LOT_ADHERENT`
- `IX_BO_LOT_ADHERENT_COURS`
- `IX_BO_LOT_COURS_ADHERENT`
- `IX_BR_LOT_COURS`
- `IX_BS_LOT_SALLE_ROLE`

Pour Q03, le plan conserve le hash `3692093964`. Aucun gain n’est observé.

Pour Q04, le plan optimisé utilise notamment `IX_BS_LOT_SALLE_ROLE`, mais les lectures logiques et le temps médian ne diminuent pas.

Cette campagne ne démontre donc aucun bénéfice des index pour Q03 et Q04 sur ce lot. Leur création seule ne suffit pas à justifier leur conservation : leur coût de stockage et de maintenance doit également être considéré.

## Analyse de la vue matérialisée

`MV_DEPENSES_CONFIRMEES` préagrège les dépenses valides confirmées par lot et par personne. Q09 a été réécrite pour la lire explicitement.

Elle utilise `BUILD IMMEDIATE` et `REFRESH COMPLETE ON DEMAND`.

Contrôles observés lors de sa création :

| Contrôle | Résultat |
|---|---:|
| Temps de création et chargement | 2,584 s |
| Personnes du lot 26 | 20 416 |
| Réservations confirmées | 336 092 |
| Montant total | 2 016 406 |
| Écarts avec les agrégats sources, comparaison dans les deux sens | 0 |

Le temps médian de Q09 passe de 1,898 s à 0,021 s dans la première campagne. Les lectures logiques passent de 12 757 à 288, soit une baisse d’environ **97,74 %**.

Ce gain concerne la lecture. Le coût de création ou de rafraîchissement doit être compté séparément. La vue doit être rafraîchie après une évolution des données pour restituer des agrégats à jour.

## Série après correction numérique

Après correction des conversions dans les vues sources, trois nouveaux passages optimisés ont été collectés :

| Requête | Passage 1 (s) | Passage 2 (s) | Passage 3 (s) | Médiane (s) | Buffers |
|---|---:|---:|---:|---:|---:|
| Q03 | 2,238 | 2,247 | 2,486 | 2,247 | 13 642 |
| Q04 | 3,038 | 3,389 | 3,160 | 3,160 | 12 767 |
| Q09 | 0,014 | 0,027 | 0,013 | 0,014 | 288 |

Les résultats métier C1 à C9 restent identiques. La vue matérialisée et sa table de stockage sont `VALID`, avec les mêmes totaux.

Cette série décrit l’état corrigé. Une mesure initiale sans les index ajoutés, sous cette même définition corrigée des vues, n’a pas été collectée : aucun gain causal supplémentaire n’en est déduit.

## Preuves

Le 13 décembre 2026, le rejeu sur un kit neuf a produit les trois plans réels dans les deux états. Un passage supplémentaire après optimisation a relevé les compteurs `V$SQL` pour des curseurs exécutés une fois. Les lectures physiques étaient de **0 bloc** pour Q03, Q04 et Q09 dans ce passage avec cache sollicité. Les buffers cumulés étaient respectivement de 14 309, 679 318 et 342. Ces compteurs de curseur sont distincts des valeurs affichées à la racine du plan. La forte hausse de buffers de Q04 dans le rejeu justifie de revoir l’indexation de cette requête. [Plans du rejeu](../../preuves/rejeu_kit_neuf/oracle_l5.txt) et [compteurs du passage supplémentaire](../../preuves/rejeu_kit_neuf/oracle_l5_lectures.txt).

Captures disponibles dans le dépôt :

- [L5_stats_initiales_passage_2.png](../../preuves/L5_stats_initiales_passage_2.png)
- [L5_Q09_vue_materialisee.png](../../preuves/L5_Q09_vue_materialisee.png)
- [L5_creation_indexes.png](../../preuves/L5_creation_indexes.png)
- [L5_vue_materialisee_valide_apres_correction.png](../../preuves/L5_vue_materialisee_valide_apres_correction.png)

Les résultats détaillés sont retranscrits à partir des sorties SQL Developer observées pendant les essais. 
