FROM php:8.4-apache-bookworm AS php-extensions
RUN apt-get update \
    && apt-get install -y --no-install-recommends libicu-dev libzip-dev \
    && docker-php-ext-install -j"$(nproc)" bcmath intl opcache pdo_mysql zip

FROM php:8.4-apache-bookworm AS php-base
RUN apt-get update \
    && apt-get install -y --no-install-recommends libicu72 libzip4 \
    && cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
    && rm -rf /var/lib/apt/lists/*
COPY --from=php-extensions /usr/local/lib/php/extensions/ /usr/local/lib/php/extensions/
COPY --from=php-extensions /usr/local/etc/php/conf.d/ /usr/local/etc/php/conf.d/
WORKDIR /var/www/html

FROM php-base AS composer-build
RUN apt-get update \
    && apt-get install -y --no-install-recommends unzip \
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
COPY composer.json composer.lock ./
RUN COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --prefer-dist --no-interaction --no-scripts --no-autoloader
COPY app app
COPY bootstrap bootstrap
COPY config config
COPY database database
COPY routes routes
COPY artisan ./
RUN mkdir -p bootstrap/cache storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs \
    && COMPOSER_ALLOW_SUPERUSER=1 composer dump-autoload --no-dev --optimize --no-interaction \
    && composer check-platform-reqs --no-dev

FROM node:24-bookworm-slim AS vite-build
WORKDIR /build
COPY package.json package-lock.json ./
RUN npm ci --include=dev
COPY vite.config.js postcss.config.js tailwind.config.js ./
COPY resources resources
COPY --from=composer-build /var/www/html/vendor/laravel/framework/src/Illuminate/Pagination/resources/views vendor/laravel/framework/src/Illuminate/Pagination/resources/views
RUN npm run build && test -s public/build/manifest.json

FROM php-base
COPY --from=composer-build /var/www/html ./
COPY resources/views resources/views
COPY public public
COPY --from=vite-build /build/public/build public/build
COPY deploy/apache.conf /etc/apache2/sites-available/000-default.conf
COPY --chmod=755 deploy/start-web /usr/local/bin/start-web
RUN printf 'Listen 0.0.0.0:${PORT}\n' > /etc/apache2/ports.conf \
    && mkdir -p bootstrap/cache storage/app/private storage/app/public storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs \
    && chown -R www-data:www-data storage bootstrap/cache
CMD ["/usr/local/bin/start-web"]
