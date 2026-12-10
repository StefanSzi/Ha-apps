ARG LIVEKIT_VERSION=v1.14.0
FROM livekit/livekit-server:${LIVEKIT_VERSION}
COPY run.sh /run.sh
RUN chmod +x /run.sh
ENTRYPOINT ["/run.sh"]
