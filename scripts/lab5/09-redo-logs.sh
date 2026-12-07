#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
docker exec "$CONT_NAME" mkdir -p /opt/oracle/oradata/FREE/multiplex_redo
bash scripts/ops/sysdba.sh scripts/lab5/09-redo-logs.sql "$EVID_LAB5/script/$(ts)_09-redo-logs.script.log"
