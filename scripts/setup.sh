#!/bin/sh
set -eu

cd /var/www/laravel

SETUP_LOCK_FILE="/var/www/laravel/storage/app/.lk_setup_done"

if [ -f "$SETUP_LOCK_FILE" ]; then
  echo "Setup previously completed. Skipping."
  exit 0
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
