ARG TUWUNEL_VERSION=v2.1.0
FROM jevolk/tuwunel:${TUWUNEL_VERSION} AS tuwunel

FROM alpine:3.22
ARG TUWUNEL_ADMIN_VERSION=v0.1.0
ARG NTFY_VERSION=v2.38.2
RUN apk add --no-cache nginx ca-certificates curl

# Tuwunel-Programm aus dem offiziellen Image übernehmen (statisch gelinkt)
COPY --from=tuwunel / /opt/tuwunel-root/
RUN set -e; \
    BIN=$(find /opt/tuwunel-root -type f -name tuwunel | head -n1); \
    test -n "$BIN"; \
    cp "$BIN" /usr/local/bin/tuwunel; chmod +x /usr/local/bin/tuwunel; \
    rm -rf /opt/tuwunel-root; \
    /usr/local/bin/tuwunel --version

# Admin-Oberfläche (knadh/tuwunel-admin, fertiges ARM-Programm)
RUN set -e; v="${TUWUNEL_ADMIN_VERSION#v}"; mkdir -p /tmp/ta; \
    curl -fsSL "https://github.com/knadh/tuwunel-admin/releases/download/${TUWUNEL_ADMIN_VERSION}/tuwunel-admin_${v}_aarch64-unknown-linux-musl.tar.gz" | tar -xz -C /tmp/ta; \
    find /tmp/ta -type f -name tuwunel-admin -exec cp {} /usr/local/bin/tuwunel-admin \; ; \
    chmod +x /usr/local/bin/tuwunel-admin; rm -rf /tmp/ta; \
    test -x /usr/local/bin/tuwunel-admin

# ntfy (Push-Gateway für Matrix/UnifiedPush, fertiges ARM-Programm)
RUN set -e; v="${NTFY_VERSION#v}"; mkdir -p /tmp/ntfy; \
    curl -fsSL "https://github.com/binwiederhier/ntfy/releases/download/${NTFY_VERSION}/ntfy_${v}_linux_arm64.tar.gz" | tar -xz -C /tmp/ntfy; \
    find /tmp/ntfy -type f -name ntfy -exec cp {} /usr/local/bin/ntfy \; ; \
    chmod +x /usr/local/bin/ntfy; rm -rf /tmp/ntfy; \
    /usr/local/bin/ntfy --help >/dev/null

COPY rootfs /
RUN chmod +x /run.sh
ENTRYPOINT ["/run.sh"]
