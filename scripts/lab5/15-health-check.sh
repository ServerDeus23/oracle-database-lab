#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/15-health-check.sql "$EVID_LAB5/script/$(ts)_15-health-check.script.log"
