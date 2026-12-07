#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
bash scripts/ops/sysdba.sh scripts/lab5/02-anatomia-btree.sql "$EVID_LAB5/script/$(ts)_02-anatomia-btree.script.log"
