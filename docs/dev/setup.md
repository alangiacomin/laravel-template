# Setup e primo avvio

Questa pagina raccoglie le istruzioni minime per iniziare a usare il template in locale.

## Requisiti

- PHP `^8.4`
- Composer
- Bun (consigliato) oppure npm
- un database locale: SQLite, MySQL o PostgreSQL

## Alternativa: sviluppo con Docker Compose

Sono necessari Docker e Docker Compose. Dalla radice del progetto, avvia e
prepara il container (i comandi seguenti usano SQLite):

```bash
docker compose up -d --build
docker compose exec app composer install
test -f .env || cp .env.example .env
test -f database/database.sqlite || touch database/database.sqlite
docker compose exec app php artisan key:generate
docker compose exec app php artisan migrate
docker compose exec app bun install
docker compose exec app composer run dev
```

Genera la chiave solo al primo avvio: cambiarla su un'installazione esistente
può rendere illeggibili i dati cifrati. Se `.env` esiste già, verifica che sia
configurato per SQLite prima di eseguire le migration. Interrompi `composer run
dev` con Ctrl+C; per fermare il container usa `docker compose down`.

Compose espone Laravel sulla porta `8000`, Reverb sulla `9000` e Vite sulla
`5173`. Il codice è montato dal progetto locale; le cache di Composer e Bun
usano volumi Docker. L'utente nel container usa UID e GID `1000`, fissati negli
argomenti di build di `compose.yaml`: se quelli dell'host sono diversi, adatta
gli argomenti e ricostruisci l'immagine per evitare problemi di permessi.

### Test frontend nel container

Con l'immagine Docker esistente, il pool predefinito di Vitest avviato da Bun
può fallire con `child.channel?.unref is not a function`. Usa il pool basato su
thread, senza cambiare la configurazione del progetto:

```bash
docker compose exec app bun run test --pool=threads
```

Questa alternativa riguarda il comando dei test: `bun run check` continua a
usare il pool predefinito. Il risultato dipende dalle versioni di Bun e Vitest.

### Driver PDO opzionali per MySQL e PostgreSQL

L'immagine predefinita include PDO SQLite, ma non `pdo_mysql` o `pdo_pgsql`.
Chi usa MySQL può aggiungere al proprio `Dockerfile`, prima di `USER sviluppatore`:

```dockerfile
RUN docker-php-ext-install -j"$(nproc)" pdo_mysql
```

Per PostgreSQL serve anche la libreria di sviluppo:

```dockerfile
RUN apt-get update && apt-get install -y --no-install-recommends libpq-dev \
    && docker-php-ext-install -j"$(nproc)" pdo_pgsql \
    && rm -rf /var/lib/apt/lists/*
```

Ricostruisci quindi con `docker compose up -d --build` e verifica i driver con
`docker compose exec app php -r 'print_r(PDO::getAvailableDrivers());'`.
Occorre inoltre un server database raggiungibile e configurare `DB_CONNECTION`
e le altre variabili `DB_*` in `.env`: Compose non avvia MySQL o PostgreSQL e
`127.0.0.1` nel container indica il container stesso, non l'host.

## 1) Installare le dipendenze PHP

```bash
composer install
```

## 2) Configurare l'ambiente

```bash
cp .env.example .env
php artisan key:generate
```

Apri poi il file `.env` e imposta almeno:

- la connessione al database (`DB_*`)
- i driver per cache, sessione e queue se diversi dal default
- eventuali variabili specifiche del progetto

## 3) Preparare il database

```bash
php artisan migrate
```

Se vuoi caricare i seed:

```bash
php artisan db:seed
```

## 4) Installare le dipendenze frontend

Con Bun:

```bash
bun install
```

Con npm:

```bash
npm install
```

## 5) Preparare i file frontend

Con Bun:

```bash
bun run build
```

Con npm:

```bash
npm run build
```

## 6) Avviare l'applicazione

Modalità semplice:

```bash
php artisan serve
```

Modalità completa (server web, queue, Reverb e Vite):

```bash
composer run dev
```

## 7) Verifica iniziale

Apri nel browser l'URL mostrato da `php artisan serve` (di solito `http://127.0.0.1:8000`) e verifica che la homepage sia raggiungibile.

Il template usa un locale singolo (default `it`), definito in `config/app.php`, e non aggiunge prefissi di lingua alle URL.

## Risoluzione rapida dei problemi

- errore di application key: esegui `php artisan key:generate`
- asset mancanti: esegui `bun run build` oppure `npm run build`
- problemi di cache/configurazione: `php artisan optimize:clear`
- problemi di database: controlla `.env` e poi `php artisan migrate`

## Come funzionano le route nel template

Le route sono registrate direttamente nei file di routing Laravel:

- `routes/web.php`: frontend principale e fallback
- `routes/web_auth.php`: autenticazione
- `routes/web_admin.php`: amministrazione

Esempio:

```php
Route::get('/example.page', [ExamplePageController::class, 'index'])
    ->name('example.page');

Route::get('/admin.roles', [RoleController::class, 'index'])
    ->name('admin.roles');
```

Non esiste un file `config/routes.php` e non vengono usati prefissi per locale. Per generare URL nel frontend si usano i nomi route con `route('...')` o `route('admin.roles')` in Ziggy.

## File principali da conoscere

- `routes/web.php`: route del frontend principale
- `routes/web_auth.php`: route di autenticazione
- `routes/web_admin.php`: route di admin
- `config/app.php`: locale attivo e fallback
- `lang/`: file di traduzione

Questi file sono i punti di partenza per aggiungere pagine nuove o nuove funzionalità al template.
