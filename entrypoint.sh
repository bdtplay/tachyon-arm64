#!/bin/sh

export PATH="/opt/sbin:/opt/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export TACHYON_ROOT="/opt"
export TACHYON_DATA_DIR="/opt/etc/tachyon"
PANEL_HOST="${PANEL_HOST:-tachyon.lan}"

mkdir -p /opt/etc/tachyon /opt/etc/tachyon-core /var/www /tmp/tachyon-rs /tmp/tachyon-core

# Создаём /dev/net/tun при каждом запуске контейнера
if [ ! -c /dev/net/tun ]; then
    mkdir -p /dev/net
    mknod /dev/net/tun c 10 200 2>/dev/null || true
    chmod 666 /dev/net/tun 2>/dev/null || true
fi

# Инициализация базовой конфигурации при первом запуске
if [ ! -f /opt/etc/tachyon/tachyon.json ]; then
    /opt/bin/tachyon config_validate >/dev/null 2>&1 || true
fi

# Безопасные параметры для работы в изолированном контейнере MikroTik (без захвата единственного veth и без LuCI-входа)
if [ -f /opt/etc/tachyon/tachyon.json ]; then
    jq '.settings.source_network_interfaces = [] | .settings.tun_auto_route = false | .settings.tun_kill_switch = false | .settings.proxy_mode = "tun" | .settings.panel_auth_enabled = false' \
        /opt/etc/tachyon/tachyon.json > /tmp/tachyon.json.tmp && \
        mv /tmp/tachyon.json.tmp /opt/etc/tachyon/tachyon.json
fi


# Страница редиректа с 80-го порта на порт панели 1680
cat << EOF > /var/www/index.html
<!DOCTYPE html>
<html>
<head>
<meta http-equiv="refresh" content="0; url=http://${PANEL_HOST}:1680/">
</head>
<body><script>location.href="http://"+location.hostname+":1680/";</script></body>
</html>
EOF

# Системные параметры ядра и универсальный NAT без привязки к имени интерфейса veth
sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
sysctl -w net.ipv4.conf.all.rp_filter=0 >/dev/null 2>&1 || true
sysctl -w net.ipv4.conf.default.rp_filter=0 >/dev/null 2>&1 || true

iptables -t nat -C POSTROUTING -s 172.19.0.0/30 -j MASQUERADE 2>/dev/null || \
iptables -t nat -A POSTROUTING -s 172.19.0.0/30 -j MASQUERADE 2>/dev/null || true

# Запуск микро-сервера редиректа и службы Tachyon 2.0
darkhttpd /var/www --port 80 --daemon >/dev/null 2>&1 || true
/opt/etc/init.d/S99tachyon start

# Корректное завершение при остановке контейнера в RouterOS
RUNNING=1
trap 'RUNNING=0; /opt/etc/init.d/S99tachyon stop 2>/dev/null; killall -TERM darkhttpd 2>/dev/null; exit 0' TERM INT

while [ "$RUNNING" -eq 1 ]; do
    sleep 5
done
