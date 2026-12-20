# Authentik
Github: [https://github.com/goauthentik/authentik](https://github.com/goauthentik/authentik)

OIDC / SSO identity provider for the other services in this repo.

## First-time setup

1. Copy `.env.sample` to `.env` and fill in the secrets:
   ```bash
   cp .env.sample .env
   # Generate strong values:
   openssl rand -base64 36   # PG_PASS
   openssl rand -base64 60   # AUTHENTIK_SECRET_KEY
   openssl rand -base64 32   # AUTHENTIK_BOOTSTRAP_TOKEN
   ```
2. Add the `auth.${DOMAIN}` route in `../caddy/Caddyfile` (already done if you followed the SSO setup).
3. Bring it up:
   ```bash
   ./init.sh
   ```
4. Wait ~30s for migrations, then visit `https://auth.${DOMAIN}`.
   Log in as `akadmin` with `AUTHENTIK_BOOTSTRAP_PASSWORD`. Change the password from
   *Directory > Users > akadmin*.

## Upgrading

`AUTHENTIK_TAG` is a `major.minor` tag (e.g. `2026.11`), so watchtower picks up
patch releases but never moves to the next minor on its own. If authentik
crash-loops with `exec format error`, upstream has pointed the tag at an
arm64-only image (it happened to `2025.2`): pin the last good patch release
until it's fixed.

Moving to a new `major.minor` is manual, and upgrades can't skip versions.
Step through the latest patch of every `major.minor` release in order (see the
tag list on ghcr.io), read each release's notes, and back up the database first:

```bash
docker exec authentik-db pg_dump -U authentik authentik | gzip > ~/backups/authentik-$(date +%F).sql.gz
AUTHENTIK_TAG=<next-version> docker compose up -d server worker   # wait for healthy, repeat
```

Then set the new `major.minor` in `.env` and in the compose default.

## Backup and restore

`pre-backup.sh` dumps the database to `dump.sql.gz`. It holds password hashes and
the client secrets of every SSO app, so only its owner can read it.

`init.sh` **deletes the database**, then restores that dump if there is one. Keep
the same `.env`: Authentik needs its original `AUTHENTIK_SECRET_KEY`.

## Adding a service

In Authentik admin, with `<app>` standing for the service's slug (e.g. `silo`):

1. **Applications > Providers > Create > OAuth2/OpenID Provider**
   - Name: `<app>`
   - Authorization flow: `default-provider-authorization-implicit-consent`
   - Client type: `Confidential`
   - Redirect URIs: the callback URL from the service's own docs or README (strict)
   - Signing Key: `authentik Self-signed Certificate`
   - Save — note the generated **Client ID** and **Client Secret**.
2. **Applications > Applications > Create**
   - Name: the service's display name
   - Slug: `<app>`
   - Provider: the one you just made
3. The OIDC discovery URL will be:
   `https://auth.${DOMAIN}/application/o/<app>/.well-known/openid-configuration`
