#!/usr/bin/env bash
set -euo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
cd /tmp/g08sql
root=$PWD
service='//localhost:1521/FREEPDB1'
secret=$ORACLE_PASSWORD

executer() {
    local connexion=$1 script=$2
    shift 2
    local sortie retour=0
    echo ">>> $script"
    sortie=$(
        cd "$root/${script%/*}"
        {
            printf '%s\n' 'whenever oserror exit failure rollback' 'whenever sqlerror exit failure rollback' 'set sqlblanklines on' "@${script##*/}"
            if (($#)); then printf '%s\n' "$@"; fi
            printf '%s\n' 'exit'
        } | sqlplus -L -s "$connexion"
    ) || retour=$?
    if [[ $sortie == *"$secret"* ]]; then
        sortie=${sortie//"$secret"/'[secret]'}
    fi
    printf '%s\n' "$sortie"
    if ((retour)) || grep -Eq '^SP2-[0-9]+:' <<< "$sortie"; then return 1; fi
}

proprietaire="projet_multisite/$secret@$service"
system="system/$secret@$service"
sqlplus -L -s '/ as sysdba' <<SQL
whenever sqlerror exit failure rollback
ALTER SESSION SET CONTAINER = FREEPDB1;
CREATE USER projet_multisite IDENTIFIED BY "$secret" DEFAULT TABLESPACE users QUOTA UNLIMITED ON users;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE PROCEDURE, CREATE TRIGGER TO projet_multisite;
exit
SQL

executer "$proprietaire" 01_schema/create_tables.sql
executer "$proprietaire" 01_schema/constraints.sql
echo 'Chargement des quatre CSV en cours. Les totaux sont affichés après validation.'
import=$(executer "$proprietaire" 02_import/generated/charger_tout.sql) || {
    printf '%s\n' "$import"
    exit 1
}
printf '%s\n' "$import"
lot=$(sed -n 's/^SUCCES : ID_LOT=\([0-9][0-9]*\),.*/\1/p' <<< "$import")
[[ $lot =~ ^[0-9]+$ ]]

for script in 02_import/{verify_import,validate_data} 03_queries/{controles_C1_C9,requetes_metier}; do
    executer "$proprietaire" "$script.sql" "$lot"
done
executer "$proprietaire" 04_denormalisation/operations_a_plat.sql "$lot"
executer "$proprietaire" 04_denormalisation/denormalisation.sql "$lot"
executer "$proprietaire" 04_denormalisation/mesurer_denormalisation.sql "$lot" "$1"

executer "$proprietaire" 05_fiabilite/00_charger_tables_metier.sql "$lot"
for script in 05_fiabilite/0[1-4]_*.sql; do
    executer "$proprietaire" "$script"
done
executer "$proprietaire" 05_fiabilite/05_preparer_concurrence.sql
concurrence() {
    local script=$1 resultat_b=$2
    local journal_a
    journal_a=$(mktemp)
    (
        cd "$root/05_fiabilite"
        {
            printf '%s\n' 'whenever sqlerror exit failure rollback' "@$script" A
            sleep 7
            printf '%s\n' 'commit;' exit
        } | sqlplus -L -s "$proprietaire"
    ) > "$journal_a" &
    local session_a=$!
    for ((essai=0; essai<50; essai++)); do
        if grep -q 'transaction NON VALIDEE' "$journal_a"; then break; fi
        sleep .1
    done
    grep -q 'transaction NON VALIDEE' "$journal_a"
    local sortie_b
    sortie_b=$(executer "$proprietaire" "05_fiabilite/$script" B "$resultat_b")
    wait "$session_a"
    cat "$journal_a"
    rm "$journal_a"
    printf '%s\n' "$sortie_b"
    if [[ $resultat_b == 'rollback;' ]]; then
        grep -q 'refus attendu : ORA-20107' <<< "$sortie_b"
    else
        grep -q 'transaction NON VALIDEE' <<< "$sortie_b"
    fi
}
concurrence 06_concurrence_sans_verrou.sql 'commit;'
executer "$proprietaire" 05_fiabilite/07_reinitialiser_concurrence.sql
concurrence 08_concurrence_avec_verrou.sql 'rollback;'
executer "$proprietaire" 05_fiabilite/09_nettoyer_concurrence.sql

executer '/ as sysdba' 06_performance_securite/00_preparer_acces.sql
for numero in 01 02 07 03 04 05 06 08 09; do
    for script in 06_performance_securite/"${numero}"_*.sql; do
        case "$numero" in
            04|09) executer "$proprietaire" "$script" ;;
            *) executer "$proprietaire" "$script" "$lot" ;;
        esac
    done
done
executer '/ as sysdba' 06_performance_securite/09b_audit_unifie.sql
lecture=$(sed -n 's/^CREATE USER l5_lecture IDENTIFIED BY "\([^"]*\)";.*/\1/p' 06_performance_securite/00_preparer_acces.sql)
executer "l5_lecture/$lecture@$service" 06_performance_securite/10_verifier_securite.sql "$lot"

# SQL*Plus exige un terminal pour HIDE. Écrire les copies dans un dossier
# temporaire accessible au compte Oracle, à côté du répertoire SQL en lecture seule.
scripts_l6=$(mktemp -d)
trap 'rm -rf -- "$scripts_l6"' EXIT
for script in 06_distribution/e2/01_creer_comptes.sql 06_distribution/02_liens_et_vues.sql; do
    sed -E 's/ HIDE[[:space:]]*$//' "$script" > "$scripts_l6/${script##*/}"
done
paris="l6_paris/${secret}Pa@$service"
executer "$system" "../${scripts_l6##*/}/01_creer_comptes.sql" CREER_E2 "${secret}Pa" "${secret}Vi" "${secret}Ve" "${secret}Ly"
executer "$system" 06_distribution/01_fragmenter.sql PROJET_MULTISITE
executer "$paris" "../${scripts_l6##*/}/02_liens_et_vues.sql" "$service" "${secret}Vi" "${secret}Ve" "${secret}Ly"
executer "$paris" 06_distribution/03_verifier_distribution.sql
executer "$system" 06_distribution/04_simuler_panne.sql
if panne=$(executer "$paris" 06_distribution/03_verifier_distribution.sql); then
    printf '%s\n' "$panne"
    echo 'La coupure du lien Villeurbanne aurait dû provoquer ORA-01045.'
    exit 1
fi
printf '%s\n' "$panne"
grep -q 'ORA-01045:' <<< "$panne"
executer "$system" 06_distribution/05_retablir_site.sql
executer "$paris" 06_distribution/03_verifier_distribution.sql
echo "SUCCES du rejeu Oracle, lot $lot."
