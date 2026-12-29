# Minimal production server

What this project actually needs to run, sized for a first launch. Everything here is taken from the code, not from general practice — the constraints below are the ones this app imposes.

---

## What has to run

| Component | Why | Source |
|---|---|---|
| **API** — Node 20, `node dist/main`, port 4455 | the app and the admin both talk to it | `api/Dockerfile` |
| **PostgreSQL 16** | all data; schema via Prisma migrations | `api/docker-compose.yml` |
| **Redis 7** | `ioredis` connects on start | `api/src/redis/redis.service.ts` |
| **Admin panel** — Next.js, `next start` | the only way to approve payments and manage plans | `admin/Dockerfile` |
| **Reverse proxy with TLS** | phones will not talk to plain HTTP, and the project's own security rules require HTTPS | — |

Both `api/` and `admin/` already have working Dockerfiles. `api/docker-compose.yml` already defines Postgres and Redis with volumes and healthchecks — it is a development file and needs the two application services and the proxy added.

## Two constraints that rule things out

**Receipts are written to local disk.** `uploads/receipts/` is a real directory on the API's filesystem. A platform that gives the container a clean filesystem on each deploy loses every merchant's payment document. You need a mounted volume, or object storage instead — and that is a code change, not a configuration one.

**Four jobs run on a schedule.** Currency rates at 09:00, stock alerts at 08:00, loyalty point expiry and subscription expiry overnight. A platform that sleeps the container when idle will skip them, silently. The process has to stay up.

Together these exclude serverless and scale-to-zero hosting. A plain virtual machine is the straightforward answer, and it is also the cheapest.

## Sizing and cost

**1 vCPU, 2 GB RAM, 40 GB SSD** runs all five containers comfortably for a first launch. Node on Alpine is small; Postgres and Redis at this data volume are not the bottleneck. Redis is already capped at 256 MB with an LRU policy in the compose file.

Approximate monthly cost at that size, as a range rather than a quote — check current pricing, these move:

- a VPS from a mainstream European or regional provider: **roughly $5–12/month**
- add a domain: **roughly $10–15/year**
- backups to object storage: **$1–3/month** at this data size

**2 GB rather than 1 GB** because `next build` for the admin panel is the memory peak, and a 1 GB machine can fail the build while running the result fine. If you build images elsewhere and only pull them on the server, 1 GB is viable.

Where to put the machine matters more than the provider: pick a region close to Tajikistan — Frankfurt, Istanbul or Dubai will all behave noticeably better than North America for merchants on mobile networks.

## Environment variables

Every one of these is read by the code. The first four **must** be changed from their development values.

| Variable | Notes |
|---|---|
| `DATABASE_URL` | **change the password.** The compose file ships `dukonpro_secret` |
| `JWT_ACCESS_SECRET` | **generate a new one** — `openssl rand -base64 48` |
| `JWT_REFRESH_SECRET` | **generate a different one** |
| `CORS_ORIGIN` | the admin panel's public URL, not `*` |
| `NODE_ENV` | `production` |
| `PORT` | `4455` |
| `REDIS_URL` | `redis://redis:6379` inside the compose network |
| `JWT_ACCESS_EXPIRATION` | `15m` today |
| `JWT_REFRESH_EXPIRATION` | as in development |
| `THROTTLE_TTL` / `THROTTLE_LIMIT` | `60000` / `100`. **This counts logins** — a shared office IP can hit it |
| `TELEGRAM_BOT_TOKEN` | only if the Telegram integration is in use |
| `RESEND_API_KEY`, `EMAIL_FROM` | needed for password recovery by email; the sender's domain must be confirmed at resend.com |
| `PAYMENT_CARD_NUMBER`, `PAYMENT_RECIPIENT`, `PAYMENT_BANK` | where merchants send the money for a plan; without a card number the app offers only cash |
| `TELEGRAM_WEBHOOK_SECRET` | required if Telegram is reachable from outside |
| `SENTRY_DSN` | optional, recommended |

Keep them in a `.env` beside the compose file, readable only by root (`chmod 600`). Do not commit it — `api/.env` is already gitignored and the production one must stay out too.

## The compose file

Extend `api/docker-compose.yml` into a production one — keep its Postgres and Redis blocks as they are, change the Postgres password, drop the host port mappings for both (nothing outside the machine should reach them), and add:

```yaml
  api:
    build: ./api
    restart: unless-stopped
    env_file: .env
    volumes:
      - receipts:/app/uploads          # the constraint above, made concrete
    depends_on:
      postgres: { condition: service_healthy }
      redis:    { condition: service_healthy }

  admin:
    build: ./admin
    restart: unless-stopped
    env_file: .env
    depends_on:
      - api

  caddy:
    image: caddy:2-alpine
    restart: unless-stopped
    ports: ['80:80', '443:443']
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - caddy_data:/data
    depends_on:
      - api
      - admin

volumes:
  postgres_data:
  redis_data:
  receipts:
  caddy_data:
```

`receipts:` is the volume that keeps payment documents across deploys. Without it the containers restart clean and the files are gone.

## TLS

Caddy obtains and renews certificates by itself. The whole configuration:

```
api.yourdomain.tj {
    reverse_proxy api:4455
}

admin.yourdomain.tj {
    reverse_proxy admin:3000
}
```

Point both names at the machine's IP first — Caddy verifies ownership over port 80 and will fail if DNS has not propagated.

## Deploying

```bash
# first time
docker compose up -d postgres redis
docker compose run --rm api npx prisma migrate deploy
docker compose up -d

# afterwards
git pull
docker compose build api admin
docker compose run --rm api npx prisma migrate deploy
docker compose up -d
```

`migrate deploy`, never `migrate dev` — the latter is interactive and will try to reset. The migration journal was repaired on 2026-10-08, so the history applies cleanly to an empty database.

## Backups

The volume survives deploys. It does not survive the machine being deleted, and that is the failure people actually meet.

```bash
docker compose exec -T postgres pg_dump -U dukonpro dukonpro | gzip > dump-$(date +%F).sql.gz
```

Daily, from host cron, copied off the machine to object storage. **Back up the receipts volume too** — it holds payment documents that exist nowhere else.

And restore one dump somewhere at least once. A backup nobody has restored is a belief, not a backup.

## After deploying, check these

```bash
curl -s -o /dev/null -w "%{http_code}\n" https://api.yourdomain.tj/api/health     # 200
curl -s -o /dev/null -w "%{http_code}\n" http://<ip>:5435                          # refused
curl -s -o /dev/null -w "%{http_code}\n" https://api.yourdomain.tj/uploads/receipts/x.jpg  # 404
```

The second confirms Postgres is not exposed. The third confirms receipts are only reachable through the authenticated route.

Then build the app against the real host and **open it on a physical phone**:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.yourdomain.tj/api
```

Sign in, open Товары, make one sale, open Настройки → Подписка. The emulator cannot catch an address problem, because `10.0.2.2` works there and nowhere else.

## Still required before the app can ship

The Play release lane builds without `--dart-define=API_BASE_URL`, so the bundle currently carries the emulator loopback regardless of where the server lives. That fix is task 2 of `docs/superpowers/plans/2026-10-08-release-readiness.md` and is one line in the Fastfile.

## Not covered here

Scaling beyond one machine, log aggregation, uptime monitoring, staging alongside production, and migrating receipts to object storage. All reasonable next steps; none needed to launch.
