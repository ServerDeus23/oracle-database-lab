#!/usr/bin/env bash
# scripts/lab5/14c-simulacro-redo.sh -- Escenario C: perdida de un miembro de Online Redo Log multiplexado (RPO=0)
set -euo pipefail
source scripts/deployment/env/00-config.sh

LOG="$EVID_LAB5/script/$(ts)_14c-simulacro-redo.script.log"

{
  echo "===== ESCENARIO C: Perdida de un miembro de Online Redo Log multiplexado (RPO=0) ====="
  REDO_INFO=$(docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 LINESIZE 200
SELECT l.group# || '|' || f.member
FROM v$log l JOIN v$logfile f ON l.group# = f.group#
WHERE l.status = 'INACTIVE' AND f.member LIKE '%redo%b.log'
FETCH FIRST 1 ROWS ONLY;
EXIT
SQL
)
  REDO_INFO=$(echo "$REDO_INFO" | tr -d '[:space:]')
  GRP="${REDO_INFO%%|*}"
  MEMBER="${REDO_INFO#*|}"
  echo "Grupo INACTIVE objetivo: $GRP | Miembro a eliminar: $MEMBER"

  echo "1. Simulando perdida fisica del miembro multiplexado $MEMBER..."
  docker exec "$CONT_NAME" rm -f "$MEMBER"
  docker exec "$CONT_NAME" bash -c "ls -la '$MEMBER' || echo 'CONFIRMADO: miembro redo ausente en disco'"

  echo "2. Forzando LOG SWITCH para que Oracle detecte el miembro ausente (INVALID)..."
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
ALTER SYSTEM SWITCH LOGFILE;
SELECT group#, status, member FROM v$logfile ORDER BY group#, member;
EXIT
SQL

  T0=$(date +%s)
  echo "3. Volcando checkpoint (ACTIVE -> INACTIVE) y regenerando miembro con ALTER DATABASE CLEAR LOGFILE GROUP $GRP..."
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<SQL
WHENEVER SQLERROR EXIT FAILURE
ALTER SYSTEM CHECKPOINT;
ALTER DATABASE CLEAR LOGFILE GROUP ${GRP};
SELECT group#, status, member FROM v\$logfile ORDER BY group#, member;
EXIT
SQL
  T1=$(date +%s)
  RTO=$((T1 - T0))

  echo "RESULTADO ESCENARIO C: RTO=${RTO}s | RPO=0 (la instancia nunca cayo gracias al miembro multiplexado superviviente)"
} | tee "$LOG"
