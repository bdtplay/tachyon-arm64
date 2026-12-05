FROM --platform=linux/arm64 alpine:latest

ARG HOST=github.com
ARG TACHYON_REPO=Dushnilin/tachyon/releases/download
ARG CORE_REPO=Dushnilin/tachyon-core/releases/download
ARG TACHYON_VER=v2.0.0
ARG CORE_VER=v0.7.1

ENV PATH="/opt/sbin:/opt/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV TACHYON_ROOT="/opt"
ENV TACHYON_DATA_DIR="/opt/etc/tachyon"

RUN apk add --no-cache bash curl tar iptables ip6tables ipset iproute2 ca-certificates darkhttpd jq && \
    mkdir -p /opt/bin /opt/etc/init.d /opt/etc/tachyon /opt/etc/tachyon-core /opt/share/tachyon/hooks /var/www /tmp/tachyon && \
    curl -fL "https://${HOST}/${TACHYON_REPO}/${TACHYON_VER}/tachyon-entware-aarch64-${TACHYON_VER}.tar.gz" -o /tmp/tachyon/tachyon.tar.gz && \
    curl -fL "https://${HOST}/${TACHYON_REPO}/${TACHYON_VER}/SHA256SUMS" -o /tmp/tachyon/SHA256SUMS && \
    EXPECTED_T=$(grep "tachyon-entware-aarch64-${TACHYON_VER}.tar.gz" /tmp/tachyon/SHA256SUMS | awk '{print $1}') && \
    ACTUAL_T=$(sha256sum /tmp/tachyon/tachyon.tar.gz | awk '{print $1}') && \
    [ -n "$EXPECTED_T" ] && [ "$EXPECTED_T" = "$ACTUAL_T" ] && \
    tar -xzf /tmp/tachyon/tachyon.tar.gz -C /opt && \
    curl -fL "https://${HOST}/${CORE_REPO}/${CORE_VER}/tachyon-core-aarch64-${CORE_VER}.tar.gz" -o /tmp/tachyon/core.tar.gz && \
    curl -fL "https://${HOST}/${CORE_REPO}/${CORE_VER}/SHA256SUMS" -o /tmp/tachyon/CORE_SHA256SUMS && \
    EXPECTED_C=$(grep "tachyon-core-aarch64-${CORE_VER}.tar.gz" /tmp/tachyon/CORE_SHA256SUMS | awk '{print $1}') && \
    ACTUAL_C=$(sha256sum /tmp/tachyon/core.tar.gz | awk '{print $1}') && \
    [ -n "$EXPECTED_C" ] && [ "$EXPECTED_C" = "$ACTUAL_C" ] && \
    tar -xzf /tmp/tachyon/core.tar.gz -C /tmp/tachyon && \
    CORE_BIN=$(find /tmp/tachyon -type f -name "tachyon-core*" ! -name "*.tar.gz" | head -n 1) && \
    cp "$CORE_BIN" /opt/bin/tachyon-core && \
    chmod +x /opt/bin/tachyon /opt/bin/tachyon-core /opt/etc/init.d/S99tachyon && \
    rm -rf /var/cache/apk/* /tmp/*

COPY entrypoint.sh /entrypoint.sh
RUN sed -i 's/\r$//' /entrypoint.sh && chmod +x /entrypoint.sh

EXPOSE 80/tcp 1680/tcp 1080/tcp 1053/udp 1053/tcp

ENTRYPOINT ["/entrypoint.sh"]
