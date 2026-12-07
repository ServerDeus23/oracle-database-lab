#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../deployment/env/00-config.sh"

FAIL=0
pass() { echo "[PASS] $1"; }
fail() { echo "[FAIL] $1"; FAIL=$((FAIL + 1)); }

echo "=== 1. Contenedor e Instancia Oracle ==="
if docker ps --format '{{.Names}}' | grep -qx 'oralab-26ai'; then
  pass "Contenedor oralab-26ai activo"
else
  fail "Contenedor oralab-26ai no está corriendo"
fi

DB_CHECK=$(docker exec -i oralab-26ai sqlplus -s / as sysdba <<'SQL'
SET HEADING OFF FEEDBACK OFF PAGESIZE 0
SELECT status || '|' || log_mode FROM v$database d, v$instance i;
EXIT;
SQL
)
DB_CHECK=$(echo "$DB_CHECK" | tr -d '[:space:]')
if [[ "$DB_CHECK" == "OPEN|ARCHIVELOG" ]]; then
  pass "Instancia OPEN y modo ARCHIVELOG activo ($DB_CHECK)"
else
  fail "Estado de instancia/archivelog inesperado: $DB_CHECK"
fi

PDB_CHECK=$(docker exec -i oralab-26ai sqlplus -s / as sysdba <<'SQL'
SET HEADING OFF FEEDBACK OFF PAGESIZE 0
SELECT open_mode FROM v$pdbs WHERE name = 'FREEPDB1';
EXIT;
SQL
)
PDB_CHECK=$(echo "$PDB_CHECK" | tr -d '[:space:]')
if [[ "$PDB_CHECK" == "READWRITE" ]]; then
  pass "PDB FREEPDB1 en modo READ WRITE"
else
  fail "PDB FREEPDB1 en modo inesperado: $PDB_CHECK"
fi

echo "=== 2. Multiplexación y FRA ==="
MULT_CHECK=$(docker exec -i oralab-26ai sqlplus -s / as sysdba <<'SQL'
SET HEADING OFF FEEDBACK OFF PAGESIZE 0
SELECT (SELECT COUNT(*) FROM v$controlfile) || '|' ||
       (SELECT COUNT(*) FROM v$log) || '|' ||
       (SELECT COUNT(*) FROM v$logfile) || '|' ||
       (SELECT COUNT(*) FROM v$recover_file)
FROM dual;
EXIT;
SQL
)
MULT_CHECK=$(echo "$MULT_CHECK" | tr -d '[:space:]')
CTL_CNT=$(echo "$MULT_CHECK" | cut -d'|' -f1)
LOG_GRP=$(echo "$MULT_CHECK" | cut -d'|' -f2)
LOG_MEM=$(echo "$MULT_CHECK" | cut -d'|' -f3)
REC_CNT=$(echo "$MULT_CHECK" | cut -d'|' -f4)

[[ "$CTL_CNT" -ge 3 ]] && pass "Control files multiplexados: $CTL_CNT" || fail "Control files insuficientes: $CTL_CNT"
[[ "$LOG_GRP" -ge 3 && "$LOG_MEM" -ge 6 ]] && pass "Redo logs multiplexados: $LOG_GRP grupos / $LOG_MEM miembros" || fail "Redo logs insuficientes: $LOG_GRP / $LOG_MEM"
[[ "$REC_CNT" -eq 0 ]] && pass "Sin archivos pendientes de recuperación (v\$recover_file = 0)" || fail "Archivos pendientes en v\$recover_file: $REC_CNT"

echo "=== 3. Migraciones, Índices y Objetos en FREEPDB1 ==="
APP_CHECK=$(docker exec -i oralab-26ai sqlplus -s / as sysdba <<'SQL'
SET ECHO OFF FEEDBACK OFF HEADING OFF PAGESIZE 0 VERIFY OFF
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT (SELECT COUNT(*) FROM tiendasur.schema_version WHERE script_name IN ('V004_carga_masiva_tiendasur.sql','V005_indices_tiendasur.sql')) || '|' ||
       (SELECT COUNT(*) FROM dba_indexes WHERE owner = 'TIENDASUR' AND status <> 'VALID') || '|' ||
       (SELECT COUNT(*) FROM dba_indexes WHERE owner = 'TIENDASUR')
FROM dual;
EXIT;
SQL
)
APP_CHECK=$(echo "$APP_CHECK" | tr -d ' \r\t' | grep -E '^[0-9]+\|[0-9]+\|[0-9]+$' | tail -n 1)
MIG_CNT=$(echo "$APP_CHECK" | cut -d'|' -f1)
INV_IDX=$(echo "$APP_CHECK" | cut -d'|' -f2)
TOT_IDX=$(echo "$APP_CHECK" | cut -d'|' -f3)

[[ "$MIG_CNT" -eq 2 ]] && pass "Migraciones V004 y V005 registradas en schema_version" || fail "Faltan migraciones V004/V005 ($MIG_CNT/2)"
[[ "$INV_IDX" -eq 0 && "$TOT_IDX" -ge 5 ]] && pass "Todos los índices de TIENDASUR están VALID ($TOT_IDX índices)" || fail "Índices inválidos ($INV_IDX) o insuficientes ($TOT_IDX)"

echo "=== 4. Entregables, Evidencias y Auditoría de Seguridad Git ==="
for f in docs/runbooks/perdida-datafile.md docs/bitacora/lab5-respuestas.md scripts/lab5/15-health-check.sh scripts/lab5/15-health-check.sql; do
  [[ -s "$f" ]] && pass "Entregable presente: $f" || fail "Falta entregable: $f"
done

for step in 00 01 02 03 04 05 06 07 08 09 10 11 12 13 14a 14b 14c 14d 15; do
  if ls "$EVID_LAB5/script/"*_"${step}"-*.script.log >/dev/null 2>&1; then
    pass "Evidencia de paso $step presente"
  else
    fail "Falta evidencia de paso $step"
  fi
done

BIN_FILES=$(git ls-files | grep -E '\.(dbf|ctl|log|bkp|arc)$' | grep -Ev '\.(script|spool)\.log$' || true)
if [[ -z "$BIN_FILES" ]]; then
  pass "Cero archivos binarios de base de datos rastreados en Git"
else
  fail "Archivos binarios en Git: $BIN_FILES"
fi

echo "=========================================="
if [[ "$FAIL" -eq 0 ]]; then
  echo "VERIFICACIÓN FINAL LAB 5: TODO EN VERDE (0 fallos)"
  exit 0
else
  echo "VERIFICACIÓN FINAL LAB 5: $FAIL fallo(s) detectado(s)"
  exit 1
fi
