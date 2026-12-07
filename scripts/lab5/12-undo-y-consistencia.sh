#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/12-undo-y-consistencia.sql "$EVID_LAB5/script/$(ts)_12-undo-y-consistencia.script.log"
