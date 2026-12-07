#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh

docker exec -i "$CONT_NAME" bash -lc '
mkdir -p /opt/oracle/oradata/FREE/fra
MODE=$(sqlplus -s / as sysdba <<SQL
SET HEADING OFF FEEDBACK OFF PAGESIZE 0
SELECT TRIM(log_mode) FROM v\$database;
EXIT
SQL
)
if [ "$MODE" != "ARCHIVELOG" ]; then
  sqlplus -s / as sysdba <<SQL
ALTER SYSTEM SET db_recovery_file_dest_size = 4G SCOPE=BOTH;
ALTER SYSTEM SET db_recovery_file_dest = '\''/opt/oracle/oradata/FREE/fra'\'' SCOPE=BOTH;
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;
ALTER PLUGGABLE DATABASE ALL OPEN;
EXIT
SQL
fi
'

bash scripts/ops/sysdba.sh scripts/lab5/10-archivelog-y-fra.sql "$EVID_LAB5/script/$(ts)_10-archivelog-y-fra.script.log"
