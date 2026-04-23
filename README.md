# Vaultwarden — Self-Hosted Password Manager

A production-ready, self-hosted Bitwarden-compatible password manager. Deploys with Docker Compose, uses Postgres for storage, includes automated encrypted backups.

Compatible with all official Bitwarden client apps (browser, iOS, Android, desktop).

## What's included

- **Vaultwarden** — lightweight Bitwarden server implementation (Rust)
- **PostgreSQL** — database backend
- **Caddy** — reverse proxy with automatic TLS (production)
- **Backup script** — daily encrypted database and volume backups

## Quick start

```bash
git clone https://github.com/YOUR_USERNAME/vaultwarden.git
cd vaultwarden
cp .env.example .env
```

Edit `.env`:
- Set `DOMAIN` to your domain
- Set `VAULTWARDEN_ADMIN_TOKEN` to a long random string
- Set `POSTGRES_PASSWORD` to a strong password
- Set `BACKUP_ENCRYPTION_KEY` to a long random passphrase
- Optionally configure SMTP for email notifications

**Development** (local testing):

```bash
docker compose -f docker-compose.yml -f docker-compose.dev.yml up -d
```

Web vault available at http://localhost:8080

**Production** (with TLS):

1. Point your domain's DNS A record at the server's IP
2. Set `DOMAIN` in `.env`
3. Run:

```bash
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

## Initial setup

1. Open the web vault and create your first account
2. Access the admin panel at `/admin` using the token from `.env`
3. Set `SIGNUPS_ALLOWED=false` in `.env` to lock down registration
4. Restart: `docker compose -f docker-compose.yml -f docker-compose.<dev|prod>.yml up -d`

## Backups

Create the backup directory:

```bash
sudo mkdir -p /opt/backups/vaultwarden
sudo chown $(whoami) /opt/backups/vaultwarden
```

Run manually:

```bash
./backup/backup.sh
```

Set up a daily cron job:
```bash
0 3 * * * /path/to/backup.sh
```

Backups are compressed and encrypted with AES-256. Old backups are removed after 30 days.

**Important:** Store the encryption passphrase separately from the server. If the server is lost and the passphrase was only in `.env` on that server, the backups cannot be decrypted.

To restore from backup:

```bash
gpg --batch --passphrase "your-passphrase" \
  --decrypt backup_file.tar.gz.gpg > restore.tar.gz
tar xzf restore.tar.gz
psql -U vaultwarden -d vaultwarden < vaultwarden_*_db.sql
```

## Client apps

Users install the standard Bitwarden app and set the server URL to your domain:

- Browser: Bitwarden extension → Settings → Self-hosted → Server URL
- iOS/Android: Bitwarden app → Settings → Self-hosted
- Desktop: Bitwarden app → Settings → Self-hosted

## Features available out of the box

- End-to-end encryption (server admin cannot read vault contents)
- Two-factor authentication (TOTP, WebAuthn/FIDO2, email)
- Password sharing via organizations
- Password generator
- File attachments
- Admin panel for user management

## Security notes

- Set `SIGNUPS_ALLOWED=false` after creating initial accounts
- Use a strong, unique `VAULTWARDEN_ADMIN_TOKEN`
- In production, only ports 80/443 are exposed via Caddy
- All vault data is encrypted client-side before reaching the server
- Configure SMTP to enable email-based 2FA and account recovery
