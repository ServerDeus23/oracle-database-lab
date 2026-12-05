#!/usr/bin/env bash
set -euo pipefail
source scripts/deployment/env/00-config.sh
set -a; source config/.env; set +a

echo "== Descargando e instalando ORDS en Ubuntu (/opt/oracle/ords) =="
sudo mkdir -p /opt/oracle/ords /opt/oracle/ords-config
if [ ! -x /opt/oracle/ords/bin/ords ]; then
  curl -sSL https://download.oracle.com/otn_software/java/ords/ords-latest.zip -o /tmp/ords.zip
  sudo unzip -q /tmp/ords.zip -d /opt/oracle/ords
  rm -f /tmp/ords.zip
  sudo ln -sf /opt/oracle/ords/bin/ords /usr/local/bin/ords
fi
sudo chown -R "$USER":"$USER" /opt/oracle/ords /opt/oracle/ords-config

echo "== Configurando ORDS contra localhost:$PORT_DB/$SERVICE_PDB =="
export ORDS_CONFIG=/opt/oracle/ords-config
printf '%s\n%s\n' "$ORACLE_PWD" "$ORACLE_PWD" | ords --config /opt/oracle/ords-config install \
  --admin-user SYS \
  --db-hostname localhost \
  --db-port "$PORT_DB" \
  --db-servicename "$SERVICE_PDB" \
  --feature-sdw true \
  --gateway-mode disabled \
  --password-stdin
