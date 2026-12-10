#!/bin/bash
set -euo pipefail

CONTAINER_NAME="proyecto-sienna-database-1"
DB_USER="sienna_user"
DB_NAME="pedro_sienna_db"

BACKUP_DIR="$(dirname "$0")/backups"
KEY_FILE="/etc/sienna-backup.key"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
OUTPUT_FILE="${BACKUP_DIR}/backup_${DB_NAME}_${TIMESTAMP}.sql.gz.enc"

mkdir -p "$BACKUP_DIR"

echo "[$(date)] Iniciando respaldo cifrado de ${DB_NAME}..."

docker exec -t "$CONTAINER_NAME" pg_dump -U "$DB_USER" "$DB_NAME" \
  | gzip \
  | sudo openssl enc -aes-256-cbc -salt -pbkdf2 -pass file:"$KEY_FILE" -out "$OUTPUT_FILE"

sudo chown ubuntu:ubuntu "$OUTPUT_FILE"
chmod 600 "$OUTPUT_FILE"
echo "[$(date)] Respaldo cifrado completado: ${OUTPUT_FILE}"
