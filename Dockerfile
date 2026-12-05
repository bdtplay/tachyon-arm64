FROM --platform=linux/arm64 alpine:latest

ARG TACHYON_VER=v2.0.0
ARG CORE_VER=v0.7.1

ENV PATH="/opt/sbin:/opt/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV TACHYON_ROOT="/opt"
ENV TACHYON_DATA_DIR="/opt/etc/tachyon"

RUN apk add --no-cache bash curl tar iptables ip6tables ipset iproute2 ca-certificates darkhttpd jq && \
    mkdir -p /opt/bin /opt/etc/init.d /opt/etc/tachyon /opt/etc/tachyon-core /opt/share/tachyon/hooks /var/www /tmp/tachyon && \
    curl -fsSL "https://github.com{TACHYON_VER}/tachyon-entware-aarch64-${TACHYON_VER}.tar.gz" -o /tmp/tachyon/tachyon.tar.gz && \
    curl -fsSL "https://github.com{TACHYON_VER}/SHA256SUMS" -o /tmp/tachyon/SHA256SUMS && \
    cd /tmp/tachyon && grep "tachyon-entware-aarch64-${TACHYON_VER}.tar.gz" SHA256SUMS | sed "s/tachyon-entware-aarch64-${TACHYON_VER}.tar.gz/tachyon.tar.gz/" | sha256sum -c - && \
    tar -xzf /tmp/tachyon/tachyon.tar.gz -C /opt && \
    curl -fsSL "https://github.com{CORE_VER}/tachyon-core-aarch64-${CORE_VER}.tar.gz" -o /tmp/tachyon/core.tar.gz && \
    curl -fsSL "https://github.com{CORE_VER}/SHA256SUMS" -o /tmp/tachyon/CORE_SHA256SUMS && \
    cd /tmp/tachyon && grep "tachyon-core-aarch64-${CORE_VER}.tar.gz" CORE_SHA256SUMS | sed "s/tachyon-core-aarch64-${CORE_VER}.tar.gz/core.tar.gz/" | sha256sum -c - && \
    tar -xzf /tmp/tachyon/core.tar.gz -C /tmp/tachyon && \
    CORE_BIN=$(find /tmp/tachyon -type f -name "tachyon-core*" | head -n 1) && \
    cp "$CORE_BIN" /opt/bin/tachyon-core && \
    chmod +x /opt/bin/tachyon /opt/bin/tachyon-core /opt/etc/init.d/S99tachyon && \
    rm -rf /var/cache/apk/* /tmp/*

COPY entrypoint.sh /entrypoint.sh
RUN sed -i 's/\r$//' /entrypoint.sh && chmod +x /entrypoint.sh

EXPOSE 80/tcp 1680/tcp 1080/tcp 1053/udp 1053/tcp

ENTRYPOINT ["/entrypoint.sh"]
