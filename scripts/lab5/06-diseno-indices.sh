#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh

bash scripts/ops/sysdba.sh scripts/lab5/06-diseno-indices.sql "$EVID_LAB5/script/$(ts)_06-antes-v005.script.log"
MIG_EVID="$EVID_LAB5/spool" MIG_PARTE=06 bash scripts/deployment/env/08-aplicar-migraciones.sh V005_indices_tiendasur
bash scripts/ops/sysdba.sh scripts/lab5/06-diseno-indices.sql "$EVID_LAB5/script/$(ts)_06-despues-v005.script.log"
