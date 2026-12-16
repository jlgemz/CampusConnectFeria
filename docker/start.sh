#!/usr/bin/env bash
set -e

PORT="${PORT:-8000}"
sed "s/__PORT__/${PORT}/g" /etc/nginx/templates/default.conf.template > /etc/nginx/conf.d/default.conf

cd /var/www/html

# Ensure .env exists for artisan commands
if [ ! -f .env ]; then
    cp .env.example .env
fi

# Map Railway MYSQL_URL to DB_URL if DB_URL is not explicitly set
if [ -z "${DB_URL:-}" ] && [ -n "${MYSQL_URL:-}" ]; then
    export DB_URL="${MYSQL_URL}"
fi

# Fallback to SQLite if no MySQL host/URL is configured
if [ -z "${DB_URL:-}" ] && [ -z "${DB_HOST:-}" ] && [ -z "${MYSQLHOST:-}" ]; then
    export DB_CONNECTION="${DB_CONNECTION:-sqlite}"
    export DB_DATABASE="${DB_DATABASE:-/var/www/html/database/database.sqlite}"
    mkdir -p /var/www/html/database
    touch "${DB_DATABASE}"
    chown -R www-data:www-data /var/www/html/database
fi

# Generate APP_KEY if missing
if [ -z "${APP_KEY:-}" ]; then
    php artisan key:generate --force
fi

php artisan config:cache
php artisan route:cache
php artisan view:cache

php artisan migrate --force

if [ "${SEED_DATABASE:-false}" = "true" ]; then
    php artisan db:seed --force
fi

chown -R www-data:www-data storage bootstrap/cache

php-fpm -D
exec nginx -g "daemon off;"
