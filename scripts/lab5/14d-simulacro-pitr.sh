#!/usr/bin/env bash
# scripts/lab5/14d-simulacro-pitr.sh -- Escenario D: error logico (DROP TABLE PURGE) y PDB Point-In-Time Recovery (PITR) con RMAN
set -euo pipefail
source scripts/deployment/env/00-config.sh

LOG="$EVID_LAB5/script/$(ts)_14d-simulacro-pitr.script.log"

{
  echo "===== ESCENARIO D: Error logico humano y PDB PITR con RMAN (RPO controlado > 0) ====="

  echo "1. Creando tabla critica TIENDASUR.AUDITORIA_CIERRE (5000 filas) y capturando SCN previo al desastre..."
  SCN_BUENO=$(docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
SET HEADING OFF FEEDBACK OFF PAGESIZE 0
ALTER SESSION SET CONTAINER = FREEPDB1;
BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE tiendasur.auditoria_cierre PURGE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE TABLE tiendasur.auditoria_cierre (
  id_mov NUMBER PRIMARY KEY,
  concepto VARCHAR2(50),
  importe NUMBER(10,2)
) TABLESPACE tbs_tiendasur;
INSERT INTO tiendasur.auditoria_cierre
SELECT LEVEL, 'Cierre ejercicio ' || LEVEL, LEVEL * 12.50 FROM dual CONNECT BY LEVEL <= 5000;
COMMIT;
ALTER SESSION SET CONTAINER = CDB$ROOT;
SELECT TRIM(TO_CHAR(current_scn)) FROM v$database;
EXIT
SQL
)
  SCN_BUENO=$(echo "$SCN_BUENO" | tr -d '[:space:]')
  echo "SCN bueno capturado antes del error humano: $SCN_BUENO"

  echo "2. Simulando error humano irreversible por Flashback Drop: DROP TABLE tiendasur.auditoria_cierre PURGE..."
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
DROP TABLE tiendasur.auditoria_cierre PURGE;
EXIT
SQL

  T0=$(date +%s)
  echo "3. Ejecutando PDB Point-In-Time Recovery (PITR) hasta SCN $SCN_BUENO con RMAN..."
  docker exec -i "$CONT_NAME" rman target / <<RMAN
SQL 'ALTER PLUGGABLE DATABASE FREEPDB1 CLOSE IMMEDIATE';
RUN {
  SET UNTIL SCN ${SCN_BUENO};
  RESTORE PLUGGABLE DATABASE FREEPDB1;
  RECOVER PLUGGABLE DATABASE FREEPDB1 AUXILIARY DESTINATION '/opt/oracle/oradata/FREE/fra';
}
SQL 'ALTER PLUGGABLE DATABASE FREEPDB1 OPEN RESETLOGS';
EXIT;
RMAN
  T1=$(date +%s)
  RTO=$((T1 - T0))

  echo "4. Verificando tabla recuperada (5000 filas) y limpiando tabla temporal de prueba..."
  docker exec -i "$CONT_NAME" sqlplus -s -L / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT 'Filas recuperadas en AUDITORIA_CIERRE=' || COUNT(*) FROM tiendasur.auditoria_cierre;
DROP TABLE tiendasur.auditoria_cierre PURGE;
EXIT
SQL

  echo "5. Respaldo post-RESETLOGS de FREEPDB1 en FRA para mantener cadena de recuperacion valida..."
  docker exec -i "$CONT_NAME" rman target / <<'RMAN'
BACKUP AS COMPRESSED BACKUPSET PLUGGABLE DATABASE FREEPDB1 PLUS ARCHIVELOG DELETE INPUT;
EXIT;
RMAN

  echo "RESULTADO ESCENARIO D: RTO=${RTO}s | RPO=controlado hasta SCN ${SCN_BUENO} (PDB PITR + OPEN RESETLOGS)"
} | tee "$LOG"
