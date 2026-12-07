#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/04-clustering-y-equilibrio.sql "$EVID_LAB5/script/$(ts)_04-clustering-y-equilibrio.script.log"
