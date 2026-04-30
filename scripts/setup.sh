#!/bin/sh
set -eu

cd /var/www/laravel

SETUP_LOCK_FILE="/var/www/laravel/storage/app/.lk_setup_done"
LARAVEL_ENV_FILE="/var/www/laravel/.env"

set_env_value() {
  key="$1"
  value="$2"

  if [ -z "$value" ]; then
    return 0
  fi

  escaped_value="$(printf '%s' "$value" | sed 's/[\\/&]/\\&/g')"

  if grep -q "^${key}=" "$LARAVEL_ENV_FILE"; then
    sed -i "s|^${key}=.*|${key}=${escaped_value}|" "$LARAVEL_ENV_FILE"
  else
    printf '%s=%s\n' "$key" "$value" >> "$LARAVEL_ENV_FILE"
  fi
}

if [ -f "$SETUP_LOCK_FILE" ]; then
  echo "Setup previously completed. Skipping."
  exit 0
fi

git clone https://github.com/lk-arpg/lorekeeper .

composer install --no-interaction --prefer-dist --optimize-autoloader

if [ ! -f "$LARAVEL_ENV_FILE" ] && [ -f .env.example ]; then
  cp .env.example "$LARAVEL_ENV_FILE"
fi

set_env_value APP_NAME "${APP_NAME:-}"
set_env_value APP_ENV "${APP_ENV:-}"
set_env_value APP_DEBUG "${APP_DEBUG:-}"
set_env_value APP_URL "${APP_URL:-}"
set_env_value ADMIN_EMAIL "${ADMIN_EMAIL:-}"
set_env_value CONTACT_ADDRESS "${CONTACT_ADDRESS:-}"
set_env_value DB_CONNECTION "${DB_CONNECTION:-}"
set_env_value DB_HOST "${DB_HOST:-}"
set_env_value DB_PORT "${DB_PORT:-}"
set_env_value DB_DATABASE "${DB_DATABASE:-}"
set_env_value DB_USERNAME "${DB_USERNAME:-}"
set_env_value DB_PASSWORD "${DB_PASSWORD:-}"
set_env_value REDIS_HOST "${REDIS_HOST:-}"
set_env_value REDIS_PORT "${REDIS_PORT:-}"
set_env_value MAIL_DRIVER "${MAIL_DRIVER:-}"
set_env_value MAIL_HOST "${MAIL_HOST:-}"
set_env_value MAIL_PORT "${MAIL_PORT:-}"
set_env_value MAIL_USERNAME "${MAIL_USERNAME:-}"
set_env_value MAIL_PASSWORD "${MAIL_PASSWORD:-}"
set_env_value MAIL_ENCRYPTION "${MAIL_ENCRYPTION:-}"

if ! grep -q '^APP_KEY=base64:' "$LARAVEL_ENV_FILE"; then
  php artisan key:generate --force
fi

php artisan migrate --force
php artisan add-site-settings
php artisan add-text-pages
php artisan copy-default-images

ADMIN_EMAIL_VALUE="${ADMIN_EMAIL:-${CONTACT_ADDRESS:-}}"
if [ -z "$ADMIN_EMAIL_VALUE" ]; then
  echo "Error: ADMIN_EMAIL o CONTACT_ADDRESS variable is not set. Please set one of them to create the admin user."
  exit 1
fi

ADMIN_PASSWORD_VALUE="$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32)"

ADMIN_EXISTS="$(php artisan tinker --execute="\$rank=App\\Models\\Rank\\Rank::orderBy('sort','DESC')->first(); echo (\$rank && App\\Models\\User\\User::where('rank_id', \$rank->id)->exists()) ? '1' : '0';")"

if [ "$ADMIN_EXISTS" = "1" ]; then
  echo "Admin user already exists. Skipping admin creation."
else
  printf "Admin\n%s\n%s\ny\ny\nn\n" "$ADMIN_EMAIL_VALUE" "$ADMIN_PASSWORD_VALUE" | php artisan setup-admin-user
  echo "Admin email: $ADMIN_EMAIL_VALUE"
  echo "Admin password: $ADMIN_PASSWORD_VALUE"
fi

mkdir -p "$(dirname "$SETUP_LOCK_FILE")"
echo "done" > "$SETUP_LOCK_FILE"
echo "Setup completed."
