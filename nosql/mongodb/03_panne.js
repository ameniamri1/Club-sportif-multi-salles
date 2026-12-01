// Exécuter uniquement pendant l'arrêt du shard dédié g08-mongo-shard1.
const cible = db.getSiblingDB("groupe08_l6_l7");
let panneObservee = false;
try {
    printjson(cible.cours.find({}).maxTimeMS(3000).toArray().length);
} catch (erreur) {
    panneObservee = true;
    printjson({panneObservee: true, code: erreur.code, codeName: erreur.codeName, message: erreur.message});
}
if (!panneObservee) throw new Error("Une lecture globale a réussi malgré la panne attendue : examiner la topologie.");
