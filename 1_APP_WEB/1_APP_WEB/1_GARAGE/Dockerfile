FROM thecodingmachine/php:8.2-v4-apache
ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
# Activation instantanée (0 compilation)
ENV PHP_EXTENSION_GRPC=1 \
    PHP_EXTENSION_BCMATH=1 \
    PHP_EXTENSION_GD=1 \
    PHP_EXTENSION_EXIF=1

USER root

# Dépendances système
RUN apt-get update && apt-get install -y mariadb-client && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html

# 1. On pré-installe les dépendances vendor (pour le cache)
COPY --chown=docker:docker composer.json composer.lock ./
RUN composer install --optimize-autoloader --no-dev --no-scripts

# 2. On copie tout le code (ceci peut écraser les permissions)
COPY --chown=docker:docker . .

# 3. CORRECTIF CRITIQUE : On force les dossiers et les droits APRES le COPY
RUN mkdir -p storage/framework/sessions \
             storage/framework/views \
             storage/framework/cache \
             bootstrap/cache \
    && chown -R docker:docker /var/www/html/storage /var/www/html/bootstrap/cache \
    && chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

# 4. Maintenant on peut finaliser composer
RUN composer install --optimize-autoloader --no-dev

# 5. Laravel Setup
COPY --chown=docker:docker .env.docker .env
RUN php artisan key:generate --force || true

USER docker
