#!/bin/bash
set -euo pipefail

CERT_DIR="$(dirname "$0")/../infrastructure/certs"
KEY_FILE="${CERT_DIR}/sienna.key"
CERT_FILE="${CERT_DIR}/sienna.crt"
GATEWAY_CONTAINER="proyecto-sienna-gateway-1"

mkdir -p "$CERT_DIR"

echo "[$(date)] Renovando certificado TLS autofirmado (RSA 2048, 365 dias)..."
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout "$KEY_FILE" \
  -out "$CERT_FILE" \
  -subj "/C=CL/ST=Maule/L=Talca/O=PremiosSienna/CN=3.80.113.133"

chmod 640 "$KEY_FILE"
chmod 644 "$CERT_FILE"

echo "[$(date)] Recargando Nginx en ${GATEWAY_CONTAINER}..."
docker exec "$GATEWAY_CONTAINER" nginx -s reload
echo "[$(date)] Renovacion completada."
