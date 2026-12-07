#!/usr/bin/env bash
# scripts/lab5/11-backup-rman.sh -- configura RMAN y realiza backup completo en caliente en la FRA
set -euo pipefail
source scripts/deployment/env/00-config.sh

LOG="$EVID_LAB5/script/$(ts)_11-backup-rman.script.log"

docker exec -i "$CONT_NAME" rman target / <<'RMAN' | tee "$LOG"
CONFIGURE RETENTION POLICY TO RECOVERY WINDOW OF 7 DAYS;
CONFIGURE CONTROLFILE AUTOBACKUP ON;
SHOW ALL;
BACKUP AS COMPRESSED BACKUPSET DATABASE PLUS ARCHIVELOG DELETE INPUT;
LIST BACKUP SUMMARY;
REPORT OBSOLETE;
EXIT;
RMAN
