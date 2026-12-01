param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('sharding', 'catalogue', 'plans', 'panne')]
    [string]$Etape
)
$ErrorActionPreference = 'Stop'
$racineProjet = Split-Path $PSScriptRoot -Parent

function Invoke-MongoPreuve {
    param([string]$Code, [string]$Conteneur = 'g08-mongos')
    $Code | & docker exec -i $Conteneur mongosh --quiet --file /dev/stdin
    if ($LASTEXITCODE -ne 0) { throw 'Echec de la preuve MongoDB' }
}

Write-Output "PREUVE $Etape - UTC $([DateTime]::UtcNow.ToString('o'))"
Write-Output 'Connexion : g08-mongos:27017 / base groupe08_l6_l7 / collection cours'

$contexte = @'
const c = db.getSiblingDB("groupe08_l6_l7").cours;
function ligne(x) { print(EJSON.stringify(x)); }
function verifier(ok, message) { if (!ok) throw new Error(message); }
verifier(db.adminCommand({hello:1}).msg === "isdbgrid", "Routeur mongos requis");
'@

switch ($Etape) {
    'sharding' {
        Invoke-MongoPreuve ($contexte + @'
print("MongoDB " + db.version());
print('REQUETE : config.collections.findOne({_id:"groupe08_l6_l7.cours"})');
const meta=db.getSiblingDB("config").collections.findOne({_id:"groupe08_l6_l7.cours"});
verifier(meta && meta.key._id === "hashed", "Cle de sharding inattendue");
ligne({collection:meta._id, cle:meta.key});
print('REQUETE : cours.countDocuments({})');
const total=c.countDocuments({}); ligne({cours:total});
verifier(total === 28571, "Nombre de cours incorrect");
print('REQUETE : cours.aggregate([{$group:{_id:"$id_salle",cours:{$sum:1}}},{$sort:{_id:1}}])');
c.aggregate([{$group:{_id:"$id_salle",cours:{$sum:1}}},{$sort:{_id:1}}]).forEach(ligne);
print('REQUETE : cours.aggregate([{$collStats:{count:{}}},{$project:{_id:0,shard:1,count:1}}])');
const fragments=c.aggregate([{$collStats:{count:{}}},{$project:{_id:0,shard:1,count:1}}]).toArray();
fragments.forEach(ligne);
verifier(fragments.length === 2 && fragments.reduce((s,x)=>s+x.count,0) === total,
    "Repartition physique inattendue");
print("SUCCES : collection shardee et effectifs verifies");
'@)
    }
    'catalogue' {
        Invoke-MongoPreuve ($contexte + @'
print('REQUETE : cours.findOne({_id:1})');
ligne(c.findOne({_id:1}));
const filtre={id_salle:2,categorie:"yoga",debut_local:{$gte:"2026-01-01T00:00:00",$lt:"2026-02-01T00:00:00"}};
print('REQUETE : cours.find(' + EJSON.stringify(filtre) + ').sort({debut_local:1}).limit(3)');
const resultats=c.find(filtre).sort({debut_local:1}).limit(3).toArray();
verifier(resultats.length === 3, "Trois resultats attendus");
resultats.forEach(x => ligne({_id:x._id,categorie:x.categorie,id_salle:x.id_salle,debut_local:x.debut_local}));
print("SUCCES : detail et recherche catalogue verifies");
'@)
    }
    'plans' {
        Invoke-MongoPreuve ($contexte + @'
function resume(p) {
    ligne({etape:p.queryPlanner.winningPlan.stage,
        shards:p.queryPlanner.winningPlan.shards.map(s=>s.shardName),
        documentsExamines:p.executionStats.totalDocsExamined,
        clesExaminees:p.executionStats.totalKeysExamined,
        tempsMs:p.executionStats.executionTimeMillis});
}
print('REQUETE : cours.find({_id:1}).explain("executionStats")');
const detail=c.find({_id:1}).explain("executionStats");
verifier(detail.queryPlanner.winningPlan.stage === "SINGLE_SHARD", "Detail non cible");
resume(detail);
const filtre={id_salle:2,categorie:"yoga",debut_local:{$gte:"2026-01-01T00:00:00",$lt:"2026-02-01T00:00:00"}};
print('REQUETE : cours.find(' + EJSON.stringify(filtre) + ').sort({debut_local:1}).limit(10).explain("executionStats")');
resume(c.find(filtre).sort({debut_local:1}).limit(10).explain("executionStats"));
print("Temps d'un seul passage : aucune conclusion de gain de performance.");
'@)
    }
    'panne' {
        # Ce test arrete uniquement le shard dedie au groupe et le restaure toujours.
        Invoke-MongoPreuve ($contexte + 'verifier(c.countDocuments({})===28571,"Etat initial incorrect"); print("AVANT : 28571 cours accessibles");')
        try {
            Write-Output 'COMMANDE : docker stop g08-mongo-shard1'
            & docker stop g08-mongo-shard1
            if ($LASTEXITCODE -ne 0) { throw 'Arret du shard echoue' }
            Invoke-MongoPreuve ($contexte + @'
print('REQUETE PENDANT PANNE : cours.find({}).maxTimeMS(3000).toArray()');
let erreurObservee=false;
try { c.find({}).maxTimeMS(3000).toArray(); }
catch(e) { erreurObservee=true; ligne({code:e.code,nom:e.codeName,message:e.message}); }
verifier(erreurObservee,"La lecture globale devait echouer");
'@)
            Write-Output 'Connexion directe : g08-mongo-shard2 / groupe08_l6_l7.cours'
            Invoke-MongoPreuve 'print("REQUETE : cours.countDocuments({})"); print(db.getSiblingDB("groupe08_l6_l7").cours.countDocuments({}));' 'g08-mongo-shard2'
        } finally {
            Write-Output 'COMMANDE DE REPRISE : docker start g08-mongo-shard1'
            & docker start g08-mongo-shard1
            if ($LASTEXITCODE -ne 0) { throw 'Redemarrage du shard echoue' }
        }
        # docker start precede l'ouverture du listener : attendre la connexion
        # et le primaire, pas seulement la creation du processus du conteneur.
        $primairePret = $false
        for ($essai = 0; $essai -lt 40; $essai++) {
            try {
                $reponsePrimaire = & docker exec g08-mongo-shard1 mongosh --quiet --eval 'print(db.hello().isWritablePrimary)' 2>$null
                if ($LASTEXITCODE -eq 0 -and $reponsePrimaire -eq 'true') {
                    $primairePret = $true
                    break
                }
            } catch { }
            Start-Sleep -Milliseconds 500
        }
        if (-not $primairePret) { throw 'Primaire indisponible apres reprise' }
        Invoke-MongoPreuve ($contexte + 'verifier(c.countDocuments({})===28571,"Etat final incorrect"); print("APRES REPRISE : 28571 cours accessibles");')
        & docker exec g08-mongos mongoexport --quiet --host localhost:27017 --db groupe08_l6_l7 --collection cours --out /tmp/g08-export.ndjson
        if ($LASTEXITCODE -ne 0) { throw 'Export apres reprise echoue' }
        & docker cp g08-mongos:/tmp/g08-export.ndjson (Join-Path $racineProjet 'data/derived/mongodb/export_controle.ndjson')
        if ($LASTEXITCODE -ne 0) { throw 'Copie de controle echouee' }
        & python -X utf8 (Join-Path $PSScriptRoot 'verifier_catalogue_mongodb.py')
        if ($LASTEXITCODE -ne 0) { throw 'Ecart de contenu apres reprise' }
    }
}
