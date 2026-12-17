# Stage 1: Build Flutter Web frontend
FROM ghcr.io/cirruslabs/flutter:stable AS frontend-builder
WORKDIR /app/frontend

COPY ["Campusconnect flutter/pubspec.yaml", "Campusconnect flutter/pubspec.lock", "./"]
RUN flutter pub get

COPY ["Campusconnect flutter/", "./"]
RUN flutter build web --release

# Stage 2: Laravel Backend + Nginx + PHP-FPM
FROM php:8.4-fpm-bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
    nginx \
    git \
    unzip \
    libzip-dev \
    libpng-dev \
    libjpeg62-turbo-dev \
    libfreetype6-dev \
    libonig-dev \
    libxml2-dev \
    libicu-dev \
    libsqlite3-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
        pdo_mysql \
        pdo_sqlite \
        mbstring \
        xml \
        bcmath \
        zip \
        gd \
        intl \
        opcache \
    && rm -f /etc/nginx/sites-enabled/default \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

COPY ["Campusconnect-api/", "./"]
RUN composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader

COPY --from=frontend-builder /app/frontend/build/web ./public/web

COPY docker/nginx.conf /etc/nginx/templates/default.conf.template
COPY docker/start.sh /usr/local/bin/start.sh
RUN sed -i 's/\r$//' /usr/local/bin/start.sh \
    && chmod +x /usr/local/bin/start.sh \
    && mkdir -p storage/framework/sessions storage/framework/views storage/framework/cache storage/logs bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache

ENV PORT=8000
EXPOSE 8000

CMD ["/usr/local/bin/start.sh"]
