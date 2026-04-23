#!/bin/bash
set -euo pipefail

# ============================================
# Vaultwarden Backup Script
# ============================================
# Run daily via cron. Creates a timestamped,
# encrypted backup of the database and data volume.
#
# Usage:  ./backup.sh
# Cron:   0 3 * * * /path/to/vaultwarden/backup/backup.sh
# ============================================

# --- Configuration ---
BACKUP_DIR="/opt/backups/vaultwarden"
RETENTION_DAYS=30
DATE=$(date +%Y-%m-%d_%H-%M-%S)
BACKUP_NAME="vaultwarden_${DATE}"
SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

# Load .env
set -a
source "${SCRIPT_DIR}/.env"
set +a

# --- Create backup directory ---
mkdir -p "${BACKUP_DIR}"

# --- Dump database ---
echo "Dumping database..."
docker compose -f "${SCRIPT_DIR}/docker-compose.yml" exec -T db \
  pg_dump -U "${POSTGRES_USER}" -d "${POSTGRES_DB}" \
  > "${BACKUP_DIR}/${BACKUP_NAME}_db.sql"

# --- Copy data volume ---
echo "Backing up data volume..."
docker compose -f "${SCRIPT_DIR}/docker-compose.yml" exec -T vaultwarden \
  tar cf - /data \
  > "${BACKUP_DIR}/${BACKUP_NAME}_data.tar"

# --- Compress ---
echo "Compressing..."
tar czf "${BACKUP_DIR}/${BACKUP_NAME}.tar.gz" \
  -C "${BACKUP_DIR}" \
  "${BACKUP_NAME}_db.sql" \
  "${BACKUP_NAME}_data.tar"

# --- Encrypt ---
echo "Encrypting..."
gpg --batch --yes --symmetric --cipher-algo AES256 \
  --passphrase "${BACKUP_ENCRYPTION_KEY}" \
  --output "${BACKUP_DIR}/${BACKUP_NAME}.tar.gz.gpg" \
  "${BACKUP_DIR}/${BACKUP_NAME}.tar.gz"

# --- Clean up uncompressed files ---
rm "${BACKUP_DIR}/${BACKUP_NAME}_db.sql"
rm "${BACKUP_DIR}/${BACKUP_NAME}_data.tar"
rm "${BACKUP_DIR}/${BACKUP_NAME}.tar.gz"

# --- Remove old backups ---
echo "Removing backups older than ${RETENTION_DAYS} days..."
find "${BACKUP_DIR}" -name "vaultwarden_*.tar.gz.gpg" -mtime +${RETENTION_DAYS} -delete

echo "Backup complete: ${BACKUP_DIR}/${BACKUP_NAME}.tar.gz.gpg"
