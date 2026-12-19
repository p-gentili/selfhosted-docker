# Immich
Official website: [https://immich.app/](https://immich.app/)

Github: [https://github.com/immich-app/immich](https://github.com/immich-app/immich)

## Sign-in with Authentik

Immich's OAuth is configured in its admin UI and stored in its database, not in
this repo.

1. **In Authentik:** *Applications > Providers > Create > OAuth2/OpenID
   Provider*:
   - Name: `immich`
   - Authorization flow: `default-provider-authorization-implicit-consent`
   - Client type: `Confidential`
   - Redirect URIs (all Strict, type Authorization):
     - `app.immich:///oauth-callback` (mobile app, three slashes)
     - `https://photos.DOMAIN/auth/login`
     - `https://photos.DOMAIN/user-settings`
   - Signing Key: `authentik Self-signed Certificate`. **This is required.**
     Immich expects RS256, and without a key Authentik signs with HS256.
   - Note the **Client ID** and **Client Secret**.

   Then *Applications > Applications > Create*: Name `Immich`, Slug `immich`,
   Provider `immich`, Launch URL
   `https://photos.DOMAIN/auth/login?autoLaunch=1`.
2. **In Immich:** *Administration > Settings > Authentication Settings >
   OAuth*:
   - Issuer URL: `https://auth.DOMAIN/application/o/immich/` (trailing slash)
   - Client ID / Client Secret: from step 1
   - Scope `openid email profile` and signing algorithm `RS256` (the defaults)
   - Storage Label Claim: `immich_storage_label`. Authentik doesn't send it, so
     existing storage labels (the upload folder names) are left alone. The
     default `preferred_username` would rename them for new users.
   - Role Claim: leave at `immich_role`. Authentik doesn't send it either, so
     admin flags stay as set in Immich.
   - Button Text: `Login with Authentik`; Auto Register: on; Mobile Redirect
     URI Override: off.
   - Keep **Password Login** on as the way in when Authentik is down.

An Authentik login whose email matches an existing Immich user is linked to
that user, so existing accounts keep their library and admin rights. With Auto
Launch on, `/auth/login?autoLaunch=0` still shows the password form.

## Upgrading Postgres to a new major version

The regular database image refuses to start on data from an older major version.
Immich's `-upgrade` image converts it. Going from 14 to 19:

1. Stop everything and keep a cold copy of the data (it is owned by the
   container's `postgres` user, so copy it through a container):

   ```bash
   ./pre-backup.sh
   docker compose down
   docker run --rm -v "$PWD":/w alpine cp -a /w/postgres /w/postgres.pg14
   ```

2. Create `docker-compose.upgrade.yml` (ignored by git):

   ```yaml
   services:
     database:
       image: ghcr.io/immich-app/postgres:19-vectorchord1.5.0-upgrade
   ```

3. Start only the database with it, and wait for `Major upgrade 14 -> 19
   complete` in the log:

   ```bash
   docker compose -f docker-compose.yml -f docker-compose.upgrade.yml up -d database
   docker logs -f immich_postgres
   ```

4. Start the whole stack on the regular image with `docker compose up -d`.
   Immich rebuilds its vector indexes on this start.

The new data lives in `postgres/19` and the old data in `postgres/14.bak`. Once
everything looks good, delete `postgres/14.bak`, `postgres.pg14` and
`docker-compose.upgrade.yml`.

**To roll back:** `docker compose down`, replace `postgres` with
`postgres.pg14`, and go back to the previous database image.
