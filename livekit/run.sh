#!/bin/sh
# Startskript der LiveKit-App: erzeugt Schlüssel, schreibt die LiveKit-Konfiguration
# und trägt LiveKit einmalig in Tuwunel und NGINX ein. Danach startet LiveKit.
set -eu

DOMAIN="homeszim2.duckdns.org"
PUBLIC_URL="wss://${DOMAIN}:8443/livekit/sfu"
DIR=/share/livekit
CONF="$DIR/livekit.yaml"
KEYFILE="$DIR/keys.env"
TOML=/share/tuwunel/tuwunel.toml
NGINX=/share/nginx_proxy_default_matrix.conf

mkdir -p "$DIR"
chmod 700 "$DIR"

rand() { head -c 96 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c "$1"; }

# 1) Schlüssel einmalig erzeugen (bleiben auf dem Pi)
if [ ! -f "$KEYFILE" ]; then
  printf 'LK_KEY=API%s\nLK_SECRET=%s\n' "$(rand 17)" "$(rand 48)" > "$KEYFILE"
  chmod 600 "$KEYFILE"
  echo "[livekit] Neue Schlüssel erzeugt."
fi
. "$KEYFILE"

# 2) LiveKit-Konfiguration (bei jedem Start neu geschrieben)
cat > "$CONF" <<CONF
port: 7880
rtc:
  tcp_port: 7881
  udp_port: 7882
  use_external_ip: true
  enable_loopback_candidate: false
keys:
  ${LK_KEY}: ${LK_SECRET}
webhook:
  api_key: ${LK_KEY}
  urls:
    - http://36daac7b-tuwunel:8008/_tuwunel/livekit/webhook
logging:
  level: info
CONF
chmod 600 "$CONF"

# 3) Tuwunel einmalig ergänzen (Sicherung: tuwunel.toml.bak-livekit)
if [ -f "$TOML" ] && ! grep -q '^\[global\.livekit\]' "$TOML"; then
  cp "$TOML" "$TOML.bak-livekit"
  cat >> "$TOML" <<TOML

# --- LiveKit (eingetragen von der LiveKit-App) ---
[global.livekit]
url = "${PUBLIC_URL}"
api_key = "${LK_KEY}"
api_secret = "${LK_SECRET}"

[[global.well_known.rtc_transports]]
type = "livekit"
url = "${PUBLIC_URL}"
TOML
  echo "[livekit] tuwunel.toml ergänzt - Tuwunel bitte neu starten."
fi

# 4) NGINX einmalig ergänzen (Sicherung: .bak-livekit)
if [ -f "$NGINX" ] && ! grep -q 'BEGIN livekit' "$NGINX"; then
  cp "$NGINX" "$NGINX.bak-livekit"
  cat >> "$NGINX" <<'NGX'

# BEGIN livekit (eingetragen von der LiveKit-App)
location ^~ /livekit/sfu/ {
    resolver 172.30.32.3 valid=30s;
    set $livekit_upstream 36daac7b-livekit:7880;
    rewrite ^/livekit/sfu/(.*)$ /$1 break;
    proxy_pass http://$livekit_upstream;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_buffering off;
    proxy_read_timeout 300s;
    proxy_send_timeout 300s;
}
# END livekit
NGX
  echo "[livekit] NGINX-Konfiguration ergänzt - NGINX-App bitte neu starten."
fi

echo "[livekit] Starte LiveKit ${PUBLIC_URL}"
exec /livekit-server --config "$CONF"
