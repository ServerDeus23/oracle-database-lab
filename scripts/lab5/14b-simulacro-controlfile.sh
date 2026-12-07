#!/usr/bin/env bash
# scripts/lab5/14b-simulacro-controlfile.sh -- Escenario B: perdida de un control file multiplexado (RPO=0)
set -euo pipefail
source scripts/deployment/env/00-config.sh

LOG="$EVID_LAB5/script/$(ts)_14b-simulacro-controlfile.script.log"

{
  echo "===== ESCENARIO B: Perdida de un control file multiplexado (RPO=0) ====="
  CTL_SURVIVOR="/opt/oracle/oradata/FREE/control01.ctl"
  CTL_LOST="/opt/oracle/oradata/FREE/multiplex_ctl/control03.ctl"

  echo "1. Deteniendo instancia y eliminando $CTL_LOST..."
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
SHUTDOWN IMMEDIATE;
EXIT
SQL
  docker exec "$CONT_NAME" rm -f "$CTL_LOST"
  docker exec "$CONT_NAME" bash -c "ls -la '$CTL_LOST' || echo 'CONFIRMADO: control03.ctl ausente en disco'"

  T0=$(date +%s)
  echo "2. Restaurando copia multiplexada desde $CTL_SURVIVOR y abriendo base de datos..."
  docker exec "$CONT_NAME" cp -p "$CTL_SURVIVOR" "$CTL_LOST"
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
STARTUP;
SELECT name, status FROM v$controlfile ORDER BY name;
SELECT name, open_mode FROM v$pdbs WHERE name = 'FREEPDB1';
EXIT
SQL
  T1=$(date +%s)
  RTO=$((T1 - T0))

  echo "RESULTADO ESCENARIO B: RTO=${RTO}s | RPO=0 (restaurado desde copia multiplexada intacta sin RESETLOGS)"
} | tee "$LOG"
