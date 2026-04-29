# lorekeeper-docker

Dockerized Lorekeeper (Laravel) setup with:

- Base image: `laravelfans/laravel:8.83.26`
- External MariaDB/MySQL database
- Internal Redis service
- One-time automated Laravel initialization

## Project Structure

- `Dockerfile`: Builds app image and clones Lorekeeper source.
- `docker-compose.yml`: Defines `app`, `setup`, and `redis` services.
- `development.env`: Runtime environment variables for app/setup.
- `scripts/setup.sh`: One-time bootstrap script.

## Requirements

- Docker Desktop (or Docker Engine + Compose plugin)
- Network access to your external MariaDB/MySQL server

## Quick Start

1. Copy `.env.example` to `.env` and fill with your own values:
   - `ADMIN_EMAIL`
   - `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`
2. Build and start:

```bash
docker compose up --build -d
```

3. Open the app:

- `http://localhost:8000`

## Services

### app

- Runs Lorekeeper on Apache/PHP
- Exposes port `8000 -> 80`
- Waits for:
  - `redis` to be started
  - `setup` to complete successfully

### setup

- Runs one-time initialization via `scripts/setup.sh`
- Executes:
  - `php artisan migrate --force`
  - `php artisan add-site-settings`
  - `php artisan add-text-pages`
  - `php artisan copy-default-images`
  - `php artisan setup-admin-user` (only when admin does not exist)

### redis

- Internal Redis (`redis:7-alpine`)
- Used by app through service name `redis`

## One-Time Setup Behavior

The setup script creates a lock file at:

- `/var/www/laravel/storage/app/.lk_setup_done`

If the file exists, setup exits immediately and does not re-run initialization.
This prevents admin password overwrites on every restart.

## Admin User Automation

- Admin email is read from:
  - `ADMIN_EMAIL`, or
  - `CONTACT_ADDRESS` (fallback)
- A random 32-character alphanumeric password is generated only when the admin user is created.
- Credentials are printed once in setup logs.

To view setup logs:

```bash
docker compose logs setup --tail=200
```

## Email Mode

Current environment is configured to avoid outbound email dependency:

- `MAIL_DRIVER=log`

Emails are written to Laravel logs instead of being sent.

## Useful Commands

Start (detached):

```bash
docker compose up --build -d
```

Stop and remove containers:

```bash
docker compose down --remove-orphans
```

Show running services:

```bash
docker compose ps
```

Show app logs:

```bash
docker compose logs app --tail=200
```

## Re-running Setup Manually (if needed)

If you intentionally want to run setup again:

1. Remove setup lock in app container:

```bash
docker compose exec app rm -f /var/www/laravel/storage/app/.lk_setup_done
```

2. Run setup service once:

```bash
docker compose run --rm setup
```

## Security Notes

- Do not commit real credentials to git.
- Keep `APP_KEY` stable for your environment.
- Use strong DB credentials and private network access to DB host.
