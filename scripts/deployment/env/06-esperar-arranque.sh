#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
FMT='{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}'
for i in $(seq 1 60); do
    estado=$(docker inspect -f "$FMT" "$CONT_NAME")
    if [ "$estado" = "healthy" ]; then break; fi
    sleep 5
done
docker logs "$CONT_NAME" 2>&1
