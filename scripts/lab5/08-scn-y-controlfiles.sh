#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/08-scn-y-controlfiles.sql "$EVID_LAB5/script/$(ts)_08-scn-y-controlfiles.script.log"
