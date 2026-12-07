#!/bin/sh
# Container start on Render: cache the configuration from the environment,
# bring the database schema up to date, make sure the invited demo account
# exists, then serve.
set -e

# Render gives every service its own https://<name>.onrender.com address.
export APP_URL="${APP_URL:-$RENDER_EXTERNAL_URL}"

php artisan config:cache
php artisan route:cache
php artisan view:cache

php artisan migrate --force
# Idempotent: updates the demo account rather than adding another.
php artisan db:seed --force

chown -R www-data:www-data storage bootstrap/cache

exec apache2-foreground
