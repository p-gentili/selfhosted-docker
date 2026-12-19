# Immich
Official website: [https://immich.app/](https://immich.app/)

Github: [https://github.com/immich-app/immich](https://github.com/immich-app/immich)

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
