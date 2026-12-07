#!/bin/sh
# Install, update or remove a CopyPaste relay with automatic HTTPS on a
# Debian, Ubuntu or Raspberry Pi OS host. Run as root:
#
#   sudo sh install.sh            install, then print the address for the app
#   sudo sh install.sh address    print the address, app link and QR code again
#   sudo sh install.sh update     pull the newest images and restart
#   sudo sh install.sh uninstall  stop and remove the relay
#
# Options for install: --domain NAME, --ip-hostname (no domain needed), --yes.
set -eu

DIR=${COPYPASTE_RELAY_DIR:-/opt/copypaste-relay}
REF=${COPYPASTE_RELAY_REF:-main}
SOURCE="https://raw.githubusercontent.com/dmytro-yevs/copypaste/$REF/packaging/relay"
PROJECT=copypaste-relay
ASSUME_YES=no

say() { printf '%s\n' "$*"; }
fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

# Prompts read the terminal, so the script also works when piped into sh.
ask() {
	printf '%s ' "$1" >/dev/tty
	IFS= read -r REPLY </dev/tty || REPLY=
}

confirm() {
	[ "$ASSUME_YES" = yes ] && return 0
	ask "$1 [y/N]"
	case $REPLY in [Yy]*) return 0 ;; *) return 1 ;; esac
}

require_root() {
	[ "$(id -u)" -eq 0 ] || fail "run this script as root, for example: sudo sh $0 ${COMMAND:-}"
}

compose() {
	(cd "$DIR" && docker compose --project-name "$PROJECT" "$@")
}

setting() {
	sed -n "s/^$1=//p" "$DIR/.env" | tail -n 1
}

check_host() {
	[ "$(uname -s)" = Linux ] || fail "the relay runs on Linux"
	case $(uname -m) in
		x86_64 | amd64 | aarch64 | arm64) ;;
		armv7l | armv6l) fail "this is a 32-bit system; install the 64-bit Raspberry Pi OS" ;;
		*) fail "unsupported processor: $(uname -m)" ;;
	esac
}

ensure_packages() {
	missing=
	for tool in "$@"; do
		command -v "$tool" >/dev/null 2>&1 || missing="$missing $tool"
	done
	[ -z "$missing" ] && return 0
	command -v apt-get >/dev/null 2>&1 || fail "install$missing, then run this script again"
	say "Installing$missing..."
	apt-get update -qq
	# shellcheck disable=SC2086 # one package per word
	DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $missing >/dev/null
}

ensure_docker() {
	if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
		return 0
	fi
	say "Docker with the compose plugin is not installed."
	confirm "Install it now with Docker's official script from https://get.docker.com?" \
		|| fail "install Docker Engine and the compose plugin, then run this script again"
	script=$(mktemp)
	curl -fsSL https://get.docker.com -o "$script"
	sh "$script"
	rm -f "$script"
	docker compose version >/dev/null 2>&1 || fail "Docker installed, but 'docker compose' does not work"
}

fetch_files() {
	mkdir -p "$DIR"
	here=$(cd "$(dirname "$0")" 2>/dev/null && pwd) || here=
	for file in docker-compose.yml Caddyfile; do
		# A repository checkout carries its own copies; a lone script fetches them.
		if [ -n "$here" ] && [ -f "$here/install.sh" ] && [ -f "$here/$file" ] && [ "$here" != "$DIR" ]; then
			cp "$here/$file" "$DIR/$file"
		elif [ ! -f "$DIR/$file" ] || [ "${1:-}" = refresh ]; then
			curl -fsSL "$SOURCE/$file" -o "$DIR/$file.new"
			mv "$DIR/$file.new" "$DIR/$file"
		fi
	done
}

# The address other hosts use to reach this one, if this host has a public
# IPv4 address of its own.
public_ipv4() {
	address=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -n 1)
	case $address in
		'' | 10.* | 127.* | 169.254.* | 192.168.* | 172.1[6-9].* | 172.2[0-9].* | 172.3[01].* | 100.6[4-9].* | 100.[7-9][0-9].* | 100.1[01][0-9].* | 100.12[0-7].*)
			return 1 ;;
	esac
	printf '%s\n' "$address"
}

ip_hostname() {
	address=$(public_ipv4) || {
		say "This server is behind a router, so it does not know its public address." >&2
		say "Find it on your router's status page, or open https://api.ipify.org on a device on this network." >&2
		ask "Public IPv4 address:"
		address=$REPLY
	}
	printf '%s\n' "$address" | grep -Eq '^[0-9]{1,3}(\.[0-9]{1,3}){3}$' || fail "not an IPv4 address: $address"
	printf '%s.sslip.io\n' "$(printf '%s' "$address" | tr . -)"
}

choose_domain() {
	case ${DOMAIN_CHOICE:-} in
		ip) DOMAIN=$(ip_hostname); return 0 ;;
		'') ;;
		*) DOMAIN=$DOMAIN_CHOICE; return 0 ;;
	esac
	say "Devices reach the relay by a name with a TLS certificate."
	say "Enter a domain that points to this server, for example relay.example.com,"
	say "or leave it empty to use a free name built from this server's IP address."
	ask "Domain:"
	if [ -z "$REPLY" ]; then
		DOMAIN=$(ip_hostname)
	else
		DOMAIN=$REPLY
	fi
}

check_domain() {
	printf '%s\n' "$DOMAIN" | grep -Eq '^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?)+$' \
		|| fail "not a domain name: $DOMAIN"
	resolved=$(getent ahostsv4 "$DOMAIN" 2>/dev/null | awk 'NR == 1 { print $1 }')
	if [ -z "$resolved" ]; then
		say "Warning: $DOMAIN does not resolve yet. The certificate waits until it does."
	elif own=$(public_ipv4) && [ "$resolved" != "$own" ]; then
		say "Warning: $DOMAIN points to $resolved, but this server is $own."
	fi
}

open_firewall() {
	command -v ufw >/dev/null 2>&1 || return 0
	ufw status 2>/dev/null | grep -q '^Status: active' || return 0
	if confirm "The ufw firewall is on. Open 80/tcp, 443/tcp and 3478/udp?"; then
		ufw allow 80/tcp >/dev/null
		ufw allow 443/tcp >/dev/null
		ufw allow 3478/udp >/dev/null
	fi
}

write_settings() {
	token=$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')
	umask 077
	cat >"$DIR/.env" <<EOF
RELAY_DOMAIN=$DOMAIN
RELAY_TOKEN=$token
RELAY_IMAGE_TAG=latest
EOF
	umask 022
}

wait_until_ready() {
	say "Starting the relay..."
	tries=0
	until [ "$(docker inspect --format '{{.State.Health.Status}}' copypaste-relay 2>/dev/null)" = healthy ]; do
		tries=$((tries + 1))
		[ "$tries" -le 60 ] || fail "the relay did not start; see: docker logs copypaste-relay"
		sleep 2
	done
	say "Waiting for the HTTPS certificate (up to two minutes)..."
	tries=0
	while :; do
		status=$(curl --http1.1 --silent --output /dev/null --max-time 5 --write-out '%{http_code}' \
			--header 'Connection: Upgrade' --header 'Upgrade: websocket' \
			--header 'Sec-WebSocket-Version: 13' --header 'Sec-WebSocket-Key: AAAAAAAAAAAAAAAAAAAAAA==' \
			"https://$DOMAIN/" 2>/dev/null || true)
		[ "$status" = 101 ] && return 0
		tries=$((tries + 1))
		if [ "$tries" -gt 24 ]; then
			say "Warning: https://$DOMAIN is not reachable yet. Check that the name points here"
			say "and that ports 80 and 443 are open, then run: sudo sh $0 address"
			say "Certificate progress: docker logs copypaste-relay-caddy"
			return 0
		fi
		sleep 5
	done
}

percent_encode() {
	printf '%s' "$1" | sed -e 's/%/%25/g' -e 's/:/%3A/g' -e 's#/#%2F#g' -e 's/?/%3F/g' -e 's/=/%3D/g' -e 's/&/%26/g'
}

print_address() {
	[ -f "$DIR/.env" ] || fail "no relay is installed in $DIR"
	address="wss://$(setting RELAY_DOMAIN)/?token=$(setting RELAY_TOKEN)"
	link="copypaste://relay/v1?address=$(percent_encode "$address")"
	say ""
	say "Relay address. In CopyPaste open Settings > Sync > Away from home > Your own relay,"
	say "paste it, press Test, then Save:"
	say ""
	say "  $address"
	say ""
	say "Or open this link on the device:"
	say ""
	say "  $link"
	say ""
	if ! command -v qrencode >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1 \
		&& [ -e /dev/tty ] && confirm "Install qrencode to show a QR code for your phone?"; then
		ensure_packages qrencode
	fi
	if command -v qrencode >/dev/null 2>&1; then
		say "Scan with your phone:"
		qrencode -t ANSIUTF8 "$link"
	fi
	say "Keep the address private: the token in it lets devices use your relay."
}

install_relay() {
	check_host
	ensure_packages curl
	ensure_docker
	if [ -f "$DIR/.env" ]; then
		say "A relay is already installed in $DIR."
		print_address
		return 0
	fi
	choose_domain
	check_domain
	fetch_files
	write_settings
	open_firewall
	compose pull --quiet
	compose up --detach
	wait_until_ready
	print_address
}

update_relay() {
	[ -f "$DIR/.env" ] || fail "no relay is installed in $DIR"
	fetch_files refresh
	compose pull --quiet
	compose up --detach --remove-orphans
	say "The relay runs the newest image. Old images stay on disk until: docker image prune"
}

uninstall_relay() {
	[ -f "$DIR/docker-compose.yml" ] || fail "no relay is installed in $DIR"
	if confirm "Also delete the certificates and the relay settings, including its token?"; then
		compose down --volumes
		rm -rf "$DIR"
		say "The relay and its data are removed."
	else
		compose down
		say "The relay is stopped and removed. Settings and certificates stay in $DIR and its volumes."
	fi
}

COMMAND=install
DOMAIN_CHOICE=
while [ $# -gt 0 ]; do
	case $1 in
		install | update | uninstall | address) COMMAND=$1 ;;
		--domain) [ $# -ge 2 ] || fail "--domain needs a name"; DOMAIN_CHOICE=$2; shift ;;
		--domain=*) DOMAIN_CHOICE=${1#--domain=} ;;
		--ip-hostname) DOMAIN_CHOICE=ip ;;
		--yes | -y) ASSUME_YES=yes ;;
		-h | --help) sed -n '2,10s/^# \{0,1\}//p' "$0"; exit 0 ;;
		*) fail "unknown argument: $1" ;;
	esac
	shift
done

require_root
case $COMMAND in
	install) install_relay ;;
	update) update_relay ;;
	uninstall) uninstall_relay ;;
	address) print_address ;;
esac
