#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/05-sargabilidad.sql "$EVID_LAB5/script/$(ts)_05-sargabilidad.script.log"
