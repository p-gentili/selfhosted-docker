# Frigate
Official website: [https://frigate.video/](https://frigate.video/)

Github: [https://github.com/blakeblackshear/frigate](https://github.com/blakeblackshear/frigate)

An NVR for the Tapo C210. It records the 2K stream, spots people on the
640x360 substream using the Intel GPU, and sends what it sees to Home
Assistant over MQTT ([`../mosquitto`](../mosquitto)). The web UI is at
`frigate.DOMAIN`, behind Frigate's own login.

## Network

Frigate answers without a login on port 5000 (full admin access) and port
1984 (camera streams). It therefore stays off `frontend`, where every other app
could reach them, and uses two networks of its own: `cameras`, shared with
Home Assistant and Mosquitto, and `cameras_web`, shared only with Caddy.
Create both before starting any of those stacks (`../init-all.sh` does this
too):

```
docker network create cameras
docker network create cameras_web
```

## Recordings

Recordings, clips and snapshots go to `/media/external/frigate`, outside
`/srv`. They are kept by age (`record:` in `config.yml`): everything for 3
days, motion for 7, and alerts and detections for 30. At 2K the C210 records
roughly 20 GB a day continuously (an estimate; check *System > Storage* in
the UI after a few days). If the external drive ever runs nearly full,
Frigate deletes its oldest recordings first.

## Setup

1. **Camera account.** In the Tapo app, go to the camera's *Settings >
   Advanced Settings > Camera Account* and create a user. Frigate uses it for
   the video and for pan/tilt. Give the camera a fixed IP address in the
   router.
2. **MQTT.** Set up [`../mosquitto`](../mosquitto) first.
3. **Config.** `cp .env.sample .env` and fill in the camera's IP and account,
   and the password of the `frigate` account from `../mosquitto/.env`.
4. **DNS.** Add a record for `frigate.DOMAIN` (already in
   `../caddy/Caddyfile`), then restart Caddy.
5. `./init.sh`. On the first run it copies `config.template.yml` to
   `./config/config.yml`. From then on, that file is the one to edit, or use
   the UI, which edits it in place.
6. Get the admin password from the logs:
   `docker logs frigate 2>&1 | grep -A2 -i password`. Then open
   `https://frigate.DOMAIN`, log in as `admin`, and change it under
   *Settings > Users*. The password is only printed on the very first start,
   and every `init.sh` run recreates the container and its logs. If it's
   gone, add `auth: {reset_admin_password: true}` to `config/config.yml`,
   run `docker restart frigate`, read the new one from the logs, and remove
   the line again.

## Pan/tilt

The C210's ONVIF service on port 2020 gives the live view arrow controls,
using the same camera account. The Tapo app keeps working alongside Frigate.

The camera reports relative pan/tilt (`pt-r` in `/api/c210/ptz/info`), which
is what [autotracking](https://docs.frigate.video/configuration/autotracking)
(following a person) needs. It is off and untested; it needs calibrating
first, and the C210 has no zoom.

## Home Assistant

Frigate's integration is not built into Home Assistant, and the server has no
HACS, so `install-ha-integration.sh` installs it from its GitHub release.

1. In Home Assistant, add the **MQTT** integration (see
   [`../mosquitto`](../mosquitto)).
2. `./install-ha-integration.sh`, then `docker restart homeassistant`.
3. In Home Assistant, go to *Settings > Devices & services > Add integration
   > Frigate*:
   - URL: `http://frigate:8971`
   - Username and password: a Frigate user. Create a separate one for Home
     Assistant under *Settings > Users* in Frigate.

This adds a camera entity for the C210, person-detected sensors, switches
for recording and detection, and the recordings in Home Assistant's media
browser. To upgrade the integration, re-run the script with a newer tag
(`./install-ha-integration.sh v5.16.0`) and restart Home Assistant.

## Backup

`pre-backup.sh` stops Frigate and `post-backup.sh` starts it again, because
`./config` holds a live SQLite database. The recordings live on the external
drive, outside `/srv`, so they are not part of the backup.
