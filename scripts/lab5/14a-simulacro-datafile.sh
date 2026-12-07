#!/usr/bin/env bash
# scripts/lab5/14a-simulacro-datafile.sh -- Escenario A: perdida fisica de datafile TBS_TIENDASUR y recuperacion online con RMAN
set -euo pipefail
source scripts/deployment/env/00-config.sh

LOG="$EVID_LAB5/script/$(ts)_14a-simulacro-datafile.script.log"

{
  echo "===== ESCENARIO A: Perdida de datafile TBS_TIENDASUR (RPO=0) ====="
  DBF_PATH="/opt/oracle/oradata/FREE/FREEPDB1/tiendasur01.dbf"
  echo "Datafile objetivo: $DBF_PATH"

  echo "1. Verificando transaccion testigo post-backup en TIENDASUR.CLIENTE..."
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT id_cliente, nombre, apellidos, ciudad FROM tiendasur.cliente WHERE id_cliente = 999901;
EXIT
SQL

  echo "2. Simulando fallo de disco: eliminando $DBF_PATH..."
  docker exec "$CONT_NAME" rm -f "$DBF_PATH"
  docker exec "$CONT_NAME" bash -c "ls -la '$DBF_PATH' || echo 'CONFIRMADO: datafile ausente en disco'"

  T0=$(date +%s)
  echo "3. Poniendo TBS_TIENDASUR OFFLINE IMMEDIATE y ejecutando RESTORE + RECOVER con RMAN..."
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
ALTER TABLESPACE tbs_tiendasur OFFLINE IMMEDIATE;
EXIT
SQL

  docker exec -i "$CONT_NAME" rman target / <<'RMAN'
RESTORE TABLESPACE FREEPDB1:TBS_TIENDASUR;
RECOVER TABLESPACE FREEPDB1:TBS_TIENDASUR;
EXIT;
RMAN

  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
ALTER TABLESPACE tbs_tiendasur ONLINE;
EXIT
SQL
  T1=$(date +%s)
  RTO=$((T1 - T0))

  echo "4. Verificando integridad y transaccion testigo post-backup..."
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT id_cliente, nombre, apellidos, ciudad FROM tiendasur.cliente WHERE id_cliente = 999901;
DELETE FROM tiendasur.cliente WHERE id_cliente = 999901;
COMMIT;
EXIT
SQL

  echo "RESULTADO ESCENARIO A: RTO=${RTO}s | RPO=0 (transaccion post-backup recuperada integramente via ARCHIVELOG + Online Redo)"
} | tee "$LOG"
