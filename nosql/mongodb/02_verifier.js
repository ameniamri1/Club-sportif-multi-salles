// Lecture seule, après import, via mongos.
const cible = db.getSiblingDB("groupe08_l6_l7");
function egal(attendu, obtenu, message) {
    if (JSON.stringify(attendu) !== JSON.stringify(obtenu)) {
        throw new Error(message || ("Attendu " + JSON.stringify(attendu) + ", obtenu " + JSON.stringify(obtenu)));
    }
}
print("VERSION " + db.version());
egal(28571, cible.cours.countDocuments({}), "Nombre de cours incorrect");
const repartition = cible.cours.aggregate([
    {$group: {_id: "$id_salle", cours: {$sum: 1}}}, {$sort: {_id: 1}}
]).toArray();
print("REPARTITION PAR SALLE");
printjson(repartition);
egal([6318, 9042, 13211], repartition.map(x => x.cours));
print("REPARTITION PHYSIQUE PAR SHARD");
printjson(cible.cours.aggregate([
    {$collStats: {count: {}}}, {$project: {_id: 0, shard: 1, count: 1}}
]).toArray());
print("Q1 : consulter le détail d'un cours");
printjson(cible.cours.findOne({_id: 1}));
print("PLAN Q1");
printjson(cible.cours.find({_id: 1}).explain("executionStats"));
const filtre = {id_salle: 2, categorie: "yoga",
    debut_local: {$gte: "2026-01-01T00:00:00", $lt: "2026-02-01T00:00:00"}};
print("Q2 : catalogue yoga à Villeurbanne en janvier, dix premiers cours");
printjson(cible.cours.find(filtre).sort({debut_local: 1}).limit(10).toArray());
print("PLAN Q2");
printjson(cible.cours.find(filtre).sort({debut_local: 1}).limit(10).explain("executionStats"));
print("Q3 : nombre de cours par catégorie");
printjson(cible.cours.aggregate([
    {$group: {_id: "$categorie", cours: {$sum: 1}}}, {$sort: {_id: 1}}
]).toArray());
print("METADONNEES SHARDING");
printjson(db.getSiblingDB("config").collections.findOne({_id: "groupe08_l6_l7.cours"}));
