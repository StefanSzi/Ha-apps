# Stefans Home Assistant Apps

App-Repository für Home Assistant.

## Tuwunel Matrix
Matrix-Homeserver [Tuwunel](https://github.com/matrix-construct/tuwunel) als Home-Assistant-App (aarch64).

- Eine GitHub-Aktion prüft täglich, ob es eine neue Tuwunel-Version gibt, und setzt dann die Versionsnummer hoch.
- Home Assistant zeigt das Update an bzw. installiert es automatisch, wenn „Automatisch aktualisieren“ aktiv ist.
- Geheime Einstellungen liegen **nicht** hier, sondern auf dem Home Assistant in `/share/tuwunel/tuwunel.toml`.
