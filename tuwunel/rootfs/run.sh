#!/bin/sh
# Startet Admin-Oberfläche + Ingress-Proxy im Hintergrund und Tuwunel im Vordergrund.
set -e
mkdir -p /data/admin /data/ntfy /tmp/nginx

cat > /data/admin/config.toml <<CONF
[server]
bind = "127.0.0.1:8009"

[matrix]
homeservers = ["http://127.0.0.1:8008"]
allow_any_server = false
admin_bot = ""
admin_room_alias = "#admins:homeszim2.duckdns.org"
device_id = "tuwunel-admin"
device_display_name = "Home Assistant Admin"
CONF

# Admin-Oberfläche: stürzt sie ab, startet sie neu - der Chat läuft unabhängig weiter
(
  cd /data/admin
  while true; do
    tuwunel-admin --config /data/admin/config.toml || true
    echo "[admin] Oberfläche beendet, Neustart in 10 s"
    sleep 10
  done
) &

# --- ntfy: Push-Gateway für Benachrichtigungen (UnifiedPush) ---
cat > /data/ntfy/server.yml <<NTFYCONF
base-url: "https://homeszim2.duckdns.org:8443"
listen-http: ":8010"
behind-proxy: true
cache-file: "/data/ntfy/cache.db"
cache-duration: "12h"
web-root: "disable"
NTFYCONF

(
  while true; do
    ntfy serve --config /data/ntfy/server.yml || true
    echo "[ntfy] beendet, Neustart in 10 s"
    sleep 10
  done
) &

# Von außen erreichbar machen: einmalig in die NGINX-Konfiguration eintragen
NGX=/share/nginx_proxy_default_matrix.conf
if [ -f "$NGX" ] && ! grep -q 'BEGIN ntfy' "$NGX"; then
  cp "$NGX" "$NGX.bak-ntfy"
  cat >> "$NGX" <<'NGXCONF'

# BEGIN ntfy (eingetragen von der Tuwunel-App)
location ^~ /_matrix/push/ {
    resolver 172.30.32.3 valid=30s;
    set $ntfy_upstream 36daac7b-tuwunel:8010;
    proxy_pass http://$ntfy_upstream;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
}
location ~ ^/up[A-Za-z0-9]+(/|$) {
    resolver 172.30.32.3 valid=30s;
    set $ntfy_upstream 36daac7b-tuwunel:8010;
    proxy_pass http://$ntfy_upstream;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_buffering off;
    proxy_read_timeout 86400s;
    proxy_send_timeout 86400s;
}
# END ntfy
NGXCONF
  echo "[ntfy] NGINX-Konfiguration ergänzt - NGINX-App bitte neu starten."
fi

nginx -c /etc/nginx/ingress.conf || echo "[admin] NGINX für die Oberfläche konnte nicht starten"

echo "[tuwunel] Starte Tuwunel"
exec /usr/local/bin/tuwunel
