#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
set -a; source config/.env; set +a
CONN="sys/$ORACLE_PWD@localhost:1521/$SERVICE_PDB"
for MIG in V000_setup_entornos_negocio V001_create_esquemas_negocio; do
    LOG="$EVID/spool/$(ts)_08-$MIG.spool.log"
    docker exec -i "$CONT_NAME" sqlplus -s "$CONN" as sysdba < "database/migrations/$MIG.sql" | tee "$LOG"
done
