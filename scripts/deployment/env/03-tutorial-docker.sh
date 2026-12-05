#!/usr/bin/env bash
# scripts/deployment/env/03-tutorial-docker.sh
echo "== 1. Descargar una imagen ligera =="
docker pull alpine:3.20
echo
echo "== 2. Listar imagenes locales =="
docker images
echo
echo "== 3. Contenedor efimero (--rm) =="
docker run --rm alpine:3.20 uname -a
echo
echo "== 4. Contenedor en segundo plano con nombre =="
docker rm -f prueba-nginx 2>/dev/null || true
docker run -d --name prueba-nginx nginx:alpine
docker ps --filter "name=prueba-nginx"
echo
echo "== 5. Ver logs y limpiar el contenedor de prueba =="
docker logs --tail 5 prueba-nginx
docker rm -f prueba-nginx
docker ps -a --filter "name=prueba-nginx"
