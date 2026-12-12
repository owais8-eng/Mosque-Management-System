# MMS — Render testing deployment

This bundle adds a Docker-based deployment path for a disposable/testing environment.
It does not change application business logic or module code.

## Files added
- `Dockerfile`: PHP 8.4 + Apache runtime, PostgreSQL PDO, required common PHP extensions, Composer dependencies, and Vite build.
- `docker/entrypoint.sh`: creates writable Laravel directories and caches runtime configuration.
- `render.yaml`: Render Blueprint for a free web service and its environment-variable placeholders.
- `.dockerignore`: excludes local dependencies and secrets from the Docker build context.

## Important security note
The original archive contained a `.env` file. It is deliberately excluded from this deployment ZIP.
Do not commit `.env`, API keys, database passwords, JWT secrets, or SMTP credentials to Git.
If the values in the original `.env` were real, rotate/revoke them before deployment.

## Before deployment
1. Create a Neon PostgreSQL database and copy its host, database, username, and password.
2. Create a Brevo account, verify a sender address, and generate an SMTP key.
3. Push this project to a private GitHub repository. Confirm `.env` is not tracked:
   `git status --short` and `git ls-files .env`
4. In Render, create a Blueprint from the repository, or create a Docker Web Service using this repository.
5. Populate the environment variables marked `sync: false` in `render.yaml`:
   - `APP_KEY`: generate locally with `php artisan key:generate --show`
   - `APP_URL`: the Render service URL
   - `DB_HOST`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`
   - `MAIL_USERNAME`, `MAIL_PASSWORD`, `MAIL_FROM_ADDRESS`
6. Keep `RUN_MIGRATIONS=false` for the first deployment. Verify the target database and review migrations first.
7. Once confirmed, set `RUN_MIGRATIONS=true` for the first boot, deploy, and then return it to `false`.
8. Test `GET /up`, authentication, password reset email, and file uploads.

## Current testing trade-offs
- `SESSION_DRIVER=file`, `CACHE_STORE=file`: suitable for a single-instance test service, not durable across ephemeral instances/redeploys.
- `QUEUE_CONNECTION=sync`: mail and jobs run inline. This avoids requiring a worker for the first test, but can slow API requests. Move to a persistent queue worker before production.
- `FILESYSTEM_DISK=local`: only temporary. Render's free filesystem is ephemeral. Configure external object storage before relying on uploaded documents/images.
- Render free web services can sleep when idle. The first request after sleep may be delayed.
- The scheduled task declared in `bootstrap/app.php` will not run automatically just because the web service is deployed. Configure a separate cron process/service if that scheduled task is required during testing.
- This Docker image and Blueprint are prepared from static project inspection; run a real Docker build and smoke test before treating deployment as verified.

## Local Docker build
From the project root:
```bash
docker build -t mms-backend .
docker run --rm -p 8080:80 \
  -e APP_ENV=production \
  -e APP_DEBUG=false \
  -e APP_KEY='base64:REPLACE_WITH_GENERATED_KEY' \
  -e APP_URL=http://localhost:8080 \
  -e DB_CONNECTION=pgsql \
  -e DB_HOST=host.docker.internal \
  -e DB_PORT=5432 \
  -e DB_DATABASE=mms \
  -e DB_USERNAME=mms \
  -e DB_PASSWORD=replace-me \
  -e DB_SSLMODE=require \
  mms-backend
```
The example database values are placeholders. On Linux, `host.docker.internal` may need an explicit host-gateway mapping.
