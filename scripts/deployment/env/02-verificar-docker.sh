#!/usr/bin/env bash
# scripts/deployment/env/02-verificar-docker.sh
echo "== Versiones =="
docker --version
docker compose version
echo
echo "== Motor Docker activo =="
docker info --format 'ServerVersion={{.ServerVersion}} OS={{.OperatingSystem}} MemTotal={{.MemTotal}}'
echo
echo "== Prueba de ejecucion con contenedor minimo =="
docker run --rm hello-world
