FROM php:8.5-cli-bookworm

# Dipendenze necessarie per compilare le estensioni PHP
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    unzip \
    libfreetype6-dev \
    libicu-dev \
    libjpeg62-turbo-dev \
    libpng-dev \
    libzip-dev \
    && rm -rf /var/lib/apt/lists/*

# Configurazione dell'estensione GD
RUN docker-php-ext-configure gd --with-freetype --with-jpeg

# Installazione delle sole estensioni non già incluse in PHP 8.5
RUN docker-php-ext-install -j"$(nproc)" \
    bcmath \
    exif \
    gd \
    intl \
    pcntl \
    sockets \
    zip

# Composer e Bun dalle rispettive immagini ufficiali
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
COPY --from=oven/bun:1 /usr/local/bin/bun /usr/local/bin/bun

# Collegamento per rendere disponibile bunx
RUN ln -s /usr/local/bin/bun /usr/local/bin/bunx

# Compatibilità con gli strumenti che richiedono npx
RUN printf '#!/bin/sh\nexec bunx "$@"\n' > /usr/local/bin/npx \
    && chmod +x /usr/local/bin/npx

# Creazione dell'utente con UID e GID del sistema host
ARG UID=1000
ARG GID=1000

RUN groupadd --gid "${GID}" sviluppatore \
    && useradd --uid "${UID}" --gid "${GID}" \
       --create-home --shell /bin/bash sviluppatore \
    && mkdir -p /var/www/html /home/sviluppatore/.composer /home/sviluppatore/.bun \
    && chown -R "${UID}:${GID}" /home/sviluppatore /var/www/html

WORKDIR /var/www/html

USER sviluppatore

CMD ["sleep", "infinity"]
