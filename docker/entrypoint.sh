#!/bin/sh
set -eu

cd /var/www/html

# Render injects environment variables at runtime. Do not bake secrets into the image.
mkdir -p \
  storage/framework/cache/data \
  storage/framework/sessions \
  storage/framework/views \
  storage/logs \
  storage/app/private \
  storage/app/public \
  bootstrap/cache

chown -R www-data:www-data storage bootstrap/cache || true
chmod -R ug+rwX storage bootstrap/cache || true

# Cache configuration only after runtime environment variables are available.
php artisan config:clear || true
php artisan config:cache

# Optional for a disposable testing database. Enable explicitly in Render only
# after confirming the database target and reviewing pending migrations.
if [ "${RUN_MIGRATIONS:-false}" = "true" ]; then
  php artisan migrate --force
fi

exec "$@"
