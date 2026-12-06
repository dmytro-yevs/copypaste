# Run your own CopyPaste relay

Paired devices sync directly when they are on the same network. A relay lets
them sync when they are not: it introduces the devices so they can connect to
each other, and it forwards their encrypted traffic when a direct connection is
impossible. It stores nothing. The project does not run a public relay, so you
run your own; this guide takes about ten minutes.

How the relay works and all of its settings are described in
[the relay README](../../crates/copypaste-relay/README.md).

## What you need

- A 64-bit Linux machine that the internet can reach: a small VPS, or a
  Raspberry Pi 3, 4 or 5 with the 64-bit Raspberry Pi OS. The image is built
  for x86_64 (amd64) and ARM64; 32-bit systems are not supported.
- Debian 12 or newer, Ubuntu 22.04 or newer, or Raspberry Pi OS. The install
  script installs Docker if it is missing (Docker Engine 25 or newer works).
- These ports open towards the machine:
  - TCP 80 and 443, for HTTPS and its certificate;
  - UDP 3478, which helps devices connect to each other directly.
- A domain name pointing to the machine, or no domain at all (see
  [No domain](#no-domain-the-sslipio-option)).

### Resources

The relay is one small process; Caddy, which handles HTTPS, is another. The
relay enforces these limits by default: 1024 connections, 32 per IP address,
256 MiB per relayed session and 4 MiB/s per direction. The compose file caps
each container at 256 MiB of memory. Actual memory use was not measured for
this guide. Bandwidth is used only while the relay forwards a session; devices
that manage to connect directly send their traffic past it.

## Option A: a small VPS

1. Create a VPS with Debian or Ubuntu at any provider. The smallest plan is
   enough. Note its public IP address.
2. Optional: in your domain's DNS settings, add an `A` record such as
   `relay.example.com` pointing to that address.
3. In the provider's firewall, allow TCP 80, TCP 443 and UDP 3478.
4. Connect with SSH and run:

   ```bash
   curl -fsSLO https://raw.githubusercontent.com/dmytro-yevs/copypaste/main/packaging/relay/install.sh
   sudo sh install.sh
   ```

5. Enter your domain, or leave it empty to use a name built from the server's
   IP address.
6. The script starts the relay, waits for the certificate and prints:
   - the relay address, for example `wss://relay.example.com/?token=…`;
   - an app link, `copypaste://relay/v1?address=…`;
   - a QR code of that link, if you let it install `qrencode`.
7. On one device, open CopyPaste: **Settings → Sync → Away from home → Your own
   relay**. Paste the address, press **Test**, then **Save**. On Android you can
   scan the QR code instead, and on any device you can open the link.
8. Devices already paired with that one offer to use the same relay the next
   time they sync with it: press **Use relay** there. You configure the relay
   once.

To install without questions:

```bash
sudo sh install.sh --domain relay.example.com --yes
sudo sh install.sh --ip-hostname --yes
```

## Option B: a Raspberry Pi at home

1. Install the 64-bit Raspberry Pi OS (Lite is enough) and connect the Pi to
   your router. In the router, reserve a fixed local address for the Pi.
2. In the router, forward TCP 80, TCP 443 and UDP 3478 to that local address.
3. Pick a name. Home IP addresses usually change, so use a free dynamic DNS
   name such as `yourname.duckdns.org` and keep it updated with DuckDNS's
   instructions or your router's dynamic DNS setting. The no-domain option
   works only until your public IP address changes; after that every device
   needs the new address.
4. Run the commands from Option A, step 4, on the Pi.

If the WAN address shown by your router is in `100.64.0.0/10`, or differs from
the address websites see, your provider uses carrier-grade NAT and port
forwarding cannot work. Use a VPS instead.

Some routers cannot reach their own public address from inside the network.
Devices at home then fail to reach the relay by name, but they sync over the
local network anyway.

## Option C: a server with its own reverse proxy

Run only the relay and let your proxy terminate TLS.

With Docker:

```bash
docker run -d --name copypaste-relay --restart unless-stopped \
  --read-only --cap-drop ALL --security-opt no-new-privileges:true \
  -p 127.0.0.1:8080:8080 -p 3478:3478/udp \
  -e COPYPASTE_RELAY_TOKEN="$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')" \
  ghcr.io/dmytro-yevs/copypaste-relay:latest
docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' copypaste-relay | grep TOKEN
```

Without Docker, download `copypaste-relay-v<version>-linux-x86_64.tar.gz` or
`…-linux-aarch64.tar.gz` from the
[releases page](https://github.com/dmytro-yevs/copypaste/releases). Each archive
has a `.sha256` file, and its build provenance can be checked with
`gh attestation verify <archive> --repo dmytro-yevs/copypaste`. The archive
holds a static binary, a hardened `copypaste-relay.service` unit and
`relay.env.example`; the unit's header lists the install commands. The service
listens on `127.0.0.1:8080`.

Forward WebSocket upgrades to the relay. Caddy:

```
relay.example.com {
	reverse_proxy 127.0.0.1:8080
}
```

nginx, inside the `server` block that has the certificate for the name:

```nginx
location / {
    proxy_pass http://127.0.0.1:8080;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    # Devices ping once a minute; the default 60 s can cut them off.
    proxy_read_timeout 300s;
    proxy_send_timeout 300s;
}
```

The relay may also sit under a path, such as `location /copypaste/`; the app
address then carries the same path: `wss://example.com/copypaste/?token=…`.

UDP 3478 cannot pass through an HTTP proxy: publish it directly. If devices
reach the proxy under a name that does not lead to this host's UDP port, for
example because a CDN proxies the name, start the relay with
`COPYPASTE_RELAY_UDP_PUBLIC=<host or IP>:3478`.

## The address and its token

The app needs `wss://<name>/?token=<token>`. The install script keeps both
values in `/opt/copypaste-relay/.env` and prints the address again with:

```bash
sudo sh install.sh address
```

The app link is the same address, percent-encoded, after
`copypaste://relay/v1?address=`.

The token decides who may use your relay's bandwidth. It does not let anyone
read or join your sync: clipboard content is encrypted end to end, and pairing
keys never leave the devices. Paired devices pass the address, token
included, to each other inside their encrypted sync, so a device you remove
still knows it: change the token after removing one. To change it, edit
`RELAY_TOKEN` in `.env`, run
`cd /opt/copypaste-relay && sudo docker compose up -d`, and save the new
address on your devices.

The app accepts plain `ws://` only for local addresses: loopback, private and
link-local IP addresses, `localhost`, `.local` and `.home.arpa` names, and
single-label names such as `raspberrypi`. Anything on the internet needs
`wss://`.

## What the relay can and cannot see

Devices run the same end-to-end encrypted session through the relay that they
use on the local network, so the relay forwards opaque frames only. It never
receives clipboard content, item metadata, device names, pairing keys or the
sync passphrase, and it keeps nothing on disk: a restart forgets everything.

The relay does see:

- device IP addresses and ports;
- when devices are online;
- how many pairings each device has, as ids derived from the pairing keys;
- how many bytes each session moves, and when;
- the access token.

The relay logs only that it started and stopped; it logs no addresses, ids,
tokens or traffic. Caddy as configured here keeps no access log; it logs
certificate renewals. Docker keeps both logs, see `docker logs copypaste-relay`.

## Update

```bash
sudo sh install.sh update
```

This pulls the newest relay and Caddy images and restarts both. Nothing updates
by itself. The `latest` tag follows the newest CopyPaste release; to stay on
one version, set `RELAY_IMAGE_TAG=0.1.8` (for example) in `.env` and run the
update again. Relays and apps of different versions work together.

## Uninstall

```bash
sudo sh install.sh uninstall
```

The script stops and removes the containers, then asks whether to delete the
certificates and settings as well. Keep them if you may reinstall: Let's
Encrypt issues at most five certificates for the same name per week.

## Troubleshooting

**Test** in the app checks the address, the certificate and the token:

- The relay works: save the address.
- The token is refused: the token in the address differs from `RELAY_TOKEN`
  in `.env`. Print the address again and paste it whole.
- The relay can't be reached: check that the name points to the server, that
  TCP 80 and 443 are open, that the certificate was issued
  (`docker logs copypaste-relay-caddy`), and that the relay is healthy
  (`docker inspect --format '{{.State.Health.Status}}' copypaste-relay`).
- The address is refused as not secure: it starts with `ws://` and is not
  local. Use the `wss://` address the script printed.

If devices sync but always through the relay, UDP 3478 is closed, or both
networks block direct connections. Sync still works; open the port to save the
relay's bandwidth.

## No domain: the sslip.io option

Leaving the domain empty makes the script use a name such as
`203-0-113-7.sslip.io`, which the free sslip.io DNS service resolves to
`203.0.113.7`. Caddy then gets an ordinary Let's Encrypt certificate for it.

It saves buying a domain, with these trade-offs:

- It depends on sslip.io, a free service run by volunteers with no uptime
  guarantee. If it is down, devices cannot find the relay until it returns or
  you switch to your own name.
- The name contains your IP address. When the address changes, the name
  changes, and every device needs the new address.
- sslip.io is not on the Public Suffix List, so all of its users share one Let's
  Encrypt allowance. Its operators report that Let's Encrypt raised that
  allowance from 50 to 250,000 certificates a week, so this rarely matters.

A domain of your own, or a dynamic DNS name such as DuckDNS (which is on the
Public Suffix List), avoids all three. Let's Encrypt also issues certificates
for bare IP addresses, but only six-day ones; this setup does not use them.
