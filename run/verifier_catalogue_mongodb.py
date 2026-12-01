"""Comparer tous les champs d'un export MongoDB à la génération depuis les CSV."""

import json
from decimal import Decimal
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]


def lire(chemin):
    resultat = {}
    with chemin.open(encoding="utf-8-sig") as fichier:
        for ligne in fichier:
            document = json.loads(ligne)
            document["prix_unitaire"] = Decimal(document["prix_unitaire"]["$numberDecimal"])
            if document["_id"] in resultat:
                raise ValueError(f"Identifiant dupliqué : {document['_id']}")
            resultat[document["_id"]] = document
    return resultat


if __name__ == "__main__":
    dossier = RACINE / "data/derived/mongodb"
    source = lire(dossier / "cours.ndjson")
    export = lire(dossier / "export_controle.ndjson")
    if source != export:
        raise ValueError("Écart de contenu entre génération CSV et export MongoDB")
    print(f"Comparaison bidirectionnelle : {len(source)} documents identiques, tous les champs vérifiés.")
