#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/03-tipos-indice.sql "$EVID_LAB5/script/$(ts)_03-tipos-indice.script.log"
