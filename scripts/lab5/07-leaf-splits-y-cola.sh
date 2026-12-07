#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/07-leaf-splits-y-cola.sql "$EVID_LAB5/script/$(ts)_07-leaf-splits-y-cola.script.log"
