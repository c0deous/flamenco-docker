# Flamenco Manager for TrueNAS SCALE (or any Docker host)
FROM debian:bookworm-slim

ARG FLAMENCO_VERSION=3.9.3
ARG FLAMENCO_SHA256=c3cf18daac34cbfc34e87c8aee883da351c0d31fedd498f445b815698cf504f2

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl tini gosu \
 && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    tarball="flamenco-${FLAMENCO_VERSION}-linux-amd64.tar.gz"; \
    curl -fsSLo "/tmp/${tarball}" "https://flamenco.blender.org/downloads/${tarball}"; \
    echo "${FLAMENCO_SHA256}  /tmp/${tarball}" | sha256sum -c -; \
    mkdir -p /opt/flamenco; \
    tar -xzf "/tmp/${tarball}" -C /opt/flamenco --strip-components=1; \
    rm "/tmp/${tarball}"; \
    rm -f /opt/flamenco/flamenco-worker; \
    /opt/flamenco/flamenco-manager -version || true

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Defaults - override in TrueNAS / docker-compose
ENV PUID=568 \
    PGID=568 \
    FLAMENCO_MANAGER_NAME="Flamenco" \
    FLAMENCO_LISTEN=":8080" \
    FLAMENCO_SHARED_STORAGE="/shared" \
    FLAMENCO_AUTODISCOVERABLE="true" \
    FLAMENCO_BLENDER_LINUX="blender" \
    FLAMENCO_BLENDER_WINDOWS="blender" \
    FLAMENCO_BLENDER_DARWIN="blender" \
    FLAMENCO_SHAMAN_ENABLED="false"

# /data   : config (flamenco-manager.yaml), SQLite database, manager-local storage
# /shared : shared render storage that workers also mount
VOLUME ["/data", "/shared"]
WORKDIR /data
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD curl -fsS "http://127.0.0.1:${FLAMENCO_LISTEN##*:}/api/v3/version" >/dev/null || exit 1

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
CMD ["/opt/flamenco/flamenco-manager"]
