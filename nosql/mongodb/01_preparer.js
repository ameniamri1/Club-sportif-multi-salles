// mongosh via le routeur mongos ; base dédiée, aucun remplacement.
const nomBase = "groupe08_l6_l7";
function verifier(condition, message) { if (!condition) throw new Error(message); }
function commande(resultat) { verifier(resultat.ok === 1, EJSON.stringify(resultat)); return resultat; }
const admin = db.getSiblingDB("admin");
if (admin.runCommand({hello: 1}).msg !== "isdbgrid") {
    throw new Error("Se connecter au routeur mongos, pas à un shard isolé.");
}
const cible = db.getSiblingDB(nomBase);
if (cible.getCollectionNames().length !== 0) {
    throw new Error("Base dédiée déjà utilisée : examiner son état avant toute reprise.");
}
const shards = admin.runCommand({listShards: 1});
commande(shards);
verifier(shards.shards.length >= 2, "Au moins deux shards enregistrés sont requis.");
commande(admin.runCommand({enableSharding: nomBase}));
commande(cible.createCollection("cours", {
    validator: {$jsonSchema: {
        bsonType: "object",
        required: ["_id", "libelle", "categorie", "id_salle", "debut_local",
                   "duree_minutes", "capacite", "prix_unitaire"],
        additionalProperties: false,
        properties: {
            _id: {bsonType: ["int", "long"]},
            libelle: {bsonType: "string"},
            categorie: {enum: ["boxe", "cross-training", "natation", "pilates", "yoga"]},
            id_salle: {enum: [2, 3, 4]},
            debut_local: {bsonType: "string", pattern: "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}$"},
            duree_minutes: {bsonType: ["int", "long"], minimum: 1},
            capacite: {bsonType: ["int", "long"], minimum: 1},
            prix_unitaire: {bsonType: "decimal", minimum: 0}
        }
    }},
    validationAction: "error"
}));
printjson(cible.cours.createIndex({_id: "hashed"}));
commande(admin.runCommand({
    shardCollection: nomBase + ".cours", key: {_id: "hashed"}, numInitialChunks: 6
}));
printjson(cible.cours.createIndex({id_salle: 1, categorie: 1, debut_local: 1}));
print("Collection créée et shardée ; importer ensuite cours.ndjson.");
