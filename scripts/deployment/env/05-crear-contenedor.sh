#!/usr/bin/env bash
# scripts/deployment/env/05-crear-contenedor.sh — v2 (Lab 4): monta el volumen existente sin exponer 8181 ni secretos
set -euo pipefail
source scripts/deployment/env/00-config.sh
if docker ps -a --format '{{.Names}}' | grep -qx "$CONT_NAME"; then
    echo "El contenedor $CONT_NAME ya existe."
    exit 0
fi
docker run -d --name "$CONT_NAME" -p "$PORT_DB":1521 \
  -v "$VOL_NAME":/opt/oracle/oradata "$IMG"
