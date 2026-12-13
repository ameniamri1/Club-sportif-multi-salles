"""Exporter le catalogue sans données d'adhérents, avec la bibliothèque standard."""

import argparse
import csv
import hashlib
import json
from collections import Counter
from datetime import datetime
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]


def generer(source, sortie):
    # Refus d'écrasement : utiliser un nouveau dossier pour une autre génération.
    lignes = []
    identifiants = set()
    repartition = Counter()
    categories = Counter()
    with source.open(encoding="utf-8-sig", newline="") as fichier:
        for ligne in csv.DictReader(fichier):
            identifiant = int(ligne["id_cours"])
            if identifiant in identifiants:
                raise ValueError(f"Cours dupliqué : {identifiant}")
            identifiants.add(identifiant)
            document = {
                "_id": identifiant,
                "libelle": ligne["libelle"],
                "categorie": ligne["categorie"],
                "id_salle": int(ligne["id_salle"]),
                # Date civile du CSV, sans inventer de fuseau ni d'instant UTC.
                "debut_local": datetime.fromisoformat(ligne["debut"]).isoformat(),
                "duree_minutes": int(ligne["duree_minutes"]),
                "capacite": int(ligne["capacite"]),
                "prix_unitaire": {"$numberDecimal": ligne["prix_unitaire"]},
            }
            if document["id_salle"] not in (2, 3, 4):
                raise ValueError(f"Salle inattendue : {document['id_salle']}")
            if document["capacite"] <= 0 or document["duree_minutes"] <= 0:
                raise ValueError(f"Capacité ou durée invalide : {identifiant}")
            repartition[document["id_salle"]] += 1
            categories[document["categorie"]] += 1
            lignes.append(document)
    bilan = {
        "source": "data/raw/cours.csv",
        "sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
        "documents": len(lignes),
        "par_salle": dict(sorted(repartition.items())),
        "par_categorie": dict(sorted(categories.items())),
        "cardinalite_cle_salle": len(repartition),
        "cardinalite_cle_id_cours": len(identifiants),
        "dates": "Dates civiles sources, sans fuseau ; pas d'index TTL sur debut_local.",
    }
    sortie.mkdir(parents=True, exist_ok=False)
    with (sortie / "cours.ndjson").open("w", encoding="utf-8", newline="\n") as fichier:
        for document in lignes:
            fichier.write(json.dumps(document, ensure_ascii=False) + "\n")
    (sortie / "bilan.json").write_text(
        json.dumps(bilan, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(bilan, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sortie", type=Path, default=RACINE / "data/derived/mongodb")
    arguments = parser.parse_args()
    generer(RACINE / "data/raw/cours.csv", arguments.sortie)
