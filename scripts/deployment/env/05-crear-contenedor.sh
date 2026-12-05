#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
set -a; source config/.env; set +a
if docker ps -a --format '{{.Names}}' | grep -qx "$CONT_NAME"; then
    echo "El contenedor $CONT_NAME ya existe."
    exit 0
fi
docker run -d --name "$CONT_NAME" -p "$PORT_DB":1521 -p "$PORT_ORDS":8181 \
  -e ORACLE_PWD="$ORACLE_PWD" -e APP_USER=alumno -e APP_USER_PASSWORD="$APP_USER_PWD" \
  -v "$VOL_NAME":/opt/oracle/oradata "$IMG"
