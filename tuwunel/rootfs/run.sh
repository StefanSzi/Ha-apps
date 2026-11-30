#!/bin/sh
# Startet Admin-Oberfläche + Ingress-Proxy im Hintergrund und Tuwunel im Vordergrund.
set -e
mkdir -p /data/admin /tmp/nginx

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

nginx -c /etc/nginx/ingress.conf || echo "[admin] NGINX für die Oberfläche konnte nicht starten"

echo "[tuwunel] Starte Tuwunel"
exec /usr/local/bin/tuwunel
