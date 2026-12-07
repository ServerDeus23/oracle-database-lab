#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
set -a; source config/.env; set +a

DEST_EVID="${MIG_EVID:-$EVID/spool}"
PARTE="${MIG_PARTE:-08}"
mkdir -p "$DEST_EVID"

if [ "$#" -gt 0 ]; then
  MIGS=("$@")
else
  MIGS=(V000_setup_entornos_negocio V001_create_esquemas_negocio)
fi

CONN="sys/$ORACLE_PWD@localhost:1521/$SERVICE_PDB"
for MIG in "${MIGS[@]}"; do
  LOG="$DEST_EVID/$(ts)_${PARTE}-${MIG}.spool.log"
  docker exec -i "$CONT_NAME" sqlplus -s "$CONN" as sysdba < "database/migrations/${MIG}.sql" | tee "$LOG"
done
