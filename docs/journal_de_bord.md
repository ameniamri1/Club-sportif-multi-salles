# Journal de bord du groupe 08

Ce journal a été reconstitué le 13 décembre 2026 à partir de l’historique Git, des sorties et des notes d’essai disponibles.

| Date | Décisions et vérifications |
| --- | --- |
| 1er novembre 2026 | Création du modèle Oracle et de ses contraintes. Les données sources sont conservées dans les tables brutes pour garder les opérations invalides traçables. Le chargement par blocs a validé les quatre fichiers du lot 6. |
| 1er novembre 2026 | Vérification de C1 à C9 et exécution des dix requêtes métier. C6 inclut les annulations valides et regroupe les lignes d’une même personne. Q03 utilise `MINUS` et renvoie zéro ligne en 2,976 s. |
| 1er novembre 2026 | Préparation de deux copies de 364 516 opérations valides et vérification de leur contenu. Sur 30 séries, Q06 donne les mêmes résultats et sa durée médiane passe de 0,07 s à 0,05 s avec la copie dénormalisée. |
| 1er décembre 2026 | Chargement de 28 571 cours sur deux shards MongoDB. Le scénario de panne et de reprise a confirmé la disponibilité de l’autre shard et la conformité du catalogue après redémarrage. Redis a validé la lecture, l’expiration et l’invalidation à la déconnexion. |
| 5 décembre 2026 | Mesures du lot 26 avec les index et la vue matérialisée. Pour Q09, les buffers passent de 12 757 à 288. Les mesures de Q03 et Q04 ont servi à évaluer l’intérêt des index. Le compte de lecture accède aux vues autorisées et le test d’accès direct aux tables d’usagers renvoie ORA-00942, comme attendu. |
| 13 décembre 2026 | Rejeu sur un kit neuf et vérification des contrôles C1 à C9, des plans et des accès restreints. Les six tests L4 ont confirmé les résultats attendus. Lors du test de concurrence, la session B a attendu 3,96 s puis obtenu ORA-20107, le refus prévu en cas de dépassement de capacité. |
| 13 décembre 2026 | Test de coupure et de rétablissement du lien Oracle de Villeurbanne. Lyon est resté accessible et la vue globale a retrouvé 364 516 opérations après rétablissement. Les scénarios MongoDB et Redis ont été rejoués. Les captures des contrôles et des requêtes métier du lot 6 ont été vérifiées et intégrées aux annexes. |
