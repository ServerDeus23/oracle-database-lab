#!/usr/bin/env bash
# scripts/deployment/env/02-verificar-docker.sh
<<<<<<< HEAD
echo "== Versiones =="
docker --version
docker compose version
echo
echo "== Motor Docker activo =="
docker info --format 'ServerVersion={{.ServerVersion}} OS={{.OperatingSystem}} MemTotal={{.MemTotal}}'
echo
echo "== Prueba de ejecucion con contenedor minimo =="
=======
echo "== Cliente y servidor de Docker =="
docker version
echo
echo "== Prueba real: crear, ejecutar y eliminar un contenedor =="
>>>>>>> origin/main
docker run --rm hello-world
