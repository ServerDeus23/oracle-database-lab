#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/13-lgwr-y-dbwn.sql "$EVID_LAB5/script/$(ts)_13-lgwr-y-dbwn.script.log"
