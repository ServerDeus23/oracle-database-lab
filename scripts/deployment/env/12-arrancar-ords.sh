#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh

echo "== Arrancando ORDS en puerto $PORT_ORDS =="
export ORDS_CONFIG=/opt/oracle/ords-config
pkill -f "ords.*serve" 2>/dev/null || true
nohup ords --config /opt/oracle/ords-config serve --port "$PORT_ORDS" > /tmp/ords-serve.log 2>&1 &

echo "== Esperando a que ORDS responda en http://localhost:$PORT_ORDS/ords/ =="
for i in $(seq 1 30); do
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$PORT_ORDS/ords/alumno/_sdw/" || true)
  if [ "$code" = "200" ] || [ "$code" = "302" ]; then
    echo "OK: ORDS activo y respondiendo HTTP $code"
    break
  fi
  sleep 3
done
curl -I -s "http://localhost:$PORT_ORDS/ords/alumno/_sdw/" | head -n 5
