```mermaid
graph TD
  subgraph DDNS
    ddns(IP)
  end
  subgraph Router
    portForwarding(Port Forwarding)
  end

  subgraph Local Host
    subgraph Docker Containers
      caddy[Caddy]
      adguard-home[AdGuard Home]
      cloudflare-ddns[CloudFlare DDNS]
      dozzle[Dozzle]
      samba[Samba]
      watchtower[Watchtower]
      subgraph CaddyServices
        jellyfin[Jellyfin]
        silo[Silo]
        transmission[Transmission]
        linkding[Linkding]
        jotty[Jotty]
        ghostfolio[Ghostfolio]
        freshrss[FreshRSS]
        mealie[Mealie]
        changedetection[changedetection.io]
        kosync[KOReader Sync]
        agendav[AgenDAV]
        authentik[Authentik]
        audiobookshelf[Audiobookshelf]
        calibre-web[Calibre-Web Automated]
        gotify[Gotify]
        komga[Komga]
        paperless[Paperless-ngx]
        syncthing[Syncthing]
        wallos[Wallos]
        homeassistant[Home Assistant]
        subgraph Cameras Network
            frigate[Frigate]
            mosquitto[Mosquitto MQTT]
        end
        subgraph OpenCloud Network
            opencloud[OpenCloud]
            opencloud-collaboration[Collaboration WOPI]
            opencloud-collabora[Collabora]
            opencloud-radicale[Radicale CalDAV/CardDAV]
        end
        subgraph Immich Network
            immich[immich]
            immich-redis[Redis]
            immich-db[Database]
            immich-ml[ML]
        end
      end
    end
  end

  WAN --> ddns
  ddns --> portForwarding
  portForwarding --> caddy
  Router --DNS--> adguard-home
  caddy --> jellyfin
  caddy --> silo
  caddy --> opencloud
  caddy --> immich
  caddy --> transmission
  caddy --> linkding
  caddy --> jotty
  caddy --> ghostfolio
  caddy --> freshrss
  caddy --> mealie
  caddy --> changedetection
  caddy --> kosync
  caddy --> agendav
  caddy --> authentik
  caddy --> audiobookshelf
  caddy --> calibre-web
  caddy --> gotify
  caddy --> komga
  caddy --> paperless
  caddy --> syncthing
  caddy --> wallos
  caddy --> homeassistant
  caddy --> frigate
  frigate --MQTT--> mosquitto
  homeassistant --MQTT--> mosquitto
  homeassistant --API--> frigate
  agendav --CalDAV--> opencloud
```

## Install

Each application can be set up by running the `init.sh` script contained in each directory: the script will delete and re-create the containers maintaining the data stored in mount binds and, if present, it will restore the database backup.

For convenience, the user can run `init-all.sh` script to set up every application contained in this repository.

## Backup

Before backing up the whole directory, the user should run `pre-backup-all.sh` script which, depending on the application, will put the containers in the right mode and eventually dump the database.

Once the backup is complete, the user should run `post-backup-all.sh` script to restore the normal functionality.

Stacks that aren't deployed are skipped, and one failing stack doesn't stop the others. `post-backup-all.sh` reports failures to Gotify if there is a `backup.env` (copy `backup.env.sample`). A failed database dump leaves the previous one in place, so check the date of `dump.sql.gz` before relying on it.

