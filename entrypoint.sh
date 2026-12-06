#!/bin/sh

export PATH="/opt/sbin:/opt/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export TACHYON_ROOT="/opt"
export TACHYON_DATA_DIR="/opt/etc/tachyon"

mkdir -p /opt/etc/tachyon /opt/etc/tachyon-core /var/www /tmp/tachyon-rs /tmp/tachyon-core

# Создаём /dev/net/tun при каждом запуске контейнера
if [ ! -c /dev/net/tun ]; then
    mkdir -p /dev/net
    mknod /dev/net/tun c 10 200 2>/dev/null || true
    chmod 666 /dev/net/tun 2>/dev/null || true
fi

# Универсальный редирект с 80-го порта на :1680 по текущему IP или домену
cat << 'HTML' > /var/www/index.html
<!DOCTYPE html>
<html>
<head>
<script>location.replace("http://" + location.hostname + ":1680/");</script>
</head>
<body></body>
</html>
HTML

# Системные параметры ядра и NAT только для подсети туннеля
sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
sysctl -w net.ipv4.conf.all.rp_filter=0 >/dev/null 2>&1 || true
sysctl -w net.ipv4.conf.default.rp_filter=0 >/dev/null 2>&1 || true

iptables -t nat -C POSTROUTING -s 172.19.0.0/30 -j MASQUERADE 2>/dev/null || \
iptables -t nat -A POSTROUTING -s 172.19.0.0/30 -j MASQUERADE 2>/dev/null || true

darkhttpd /var/www --port 80 --daemon >/dev/null 2>&1 || true

# Первичная инициализация при самом первом запуске контейнера
if [ ! -f /opt/etc/tachyon/tachyon.json ]; then
    /opt/etc/init.d/S99tachyon start
    for i in 1 2 3 4 5 6 7 8 9 10; do
        [ -f /opt/etc/tachyon/tachyon.json ] && break
        sleep 1
    done
    if [ -f /opt/etc/tachyon/tachyon.json ]; then
        /opt/etc/init.d/S99tachyon stop
        jq '.settings.source_network_interfaces = [] | .settings.tun_auto_route = false | .settings.tun_kill_switch = false | .settings.proxy_mode = "tun" | .settings.panel_auth_enabled = false' \
            /opt/etc/tachyon/tachyon.json > /tmp/tachyon.json.tmp && \
            mv /tmp/tachyon.json.tmp /opt/etc/tachyon/tachyon.json
    fi
fi

# Запуск службы Tachyon 2.0
/opt/etc/init.d/S99tachyon start

# Ждём поднятия виртуального интерфейса tun0 при старте
for i in 1 2 3 4 5 6 7 8 9 10; do
    ip link show tun0 >/dev/null 2>&1 && break
    sleep 1
done

# Настройка правил перехвата транзитного трафика в таблицу 100 (tun0)
ip route replace default dev tun0 table 100 2>/dev/null || true
ip rule del fwmark 1 lookup 100 2>/dev/null || true
ip rule add fwmark 1 lookup 100 pref 50 2>/dev/null || true

iptables -t mangle -F PREROUTING 2>/dev/null || true
iptables -t mangle -A PREROUTING -i tun0 -j RETURN 2>/dev/null || true
iptables -t mangle -A PREROUTING -d 10.0.0.0/8 -j RETURN 2>/dev/null || true
iptables -t mangle -A PREROUTING -d 172.16.0.0/12 -j RETURN 2>/dev/null || true
iptables -t mangle -A PREROUTING -d 192.168.0.0/16 -j RETURN 2>/dev/null || true
iptables -t mangle -A PREROUTING -j MARK --set-mark 1 2>/dev/null || true

# Корректное завершение при остановке контейнера в RouterOS
RUNNING=1
trap 'RUNNING=0; /opt/etc/init.d/S99tachyon stop 2>/dev/null; killall -TERM darkhttpd 2>/dev/null; exit 0' TERM INT

# Фоновый контроль: если режим переключили в TUN без рестарта контейнера, маршрут в tun0 подхватится сам
while [ "$RUNNING" -eq 1 ]; do
    if ip link show tun0 >/dev/null 2>&1; then
        ip route show table 100 | grep -q "dev tun0" || ip route replace default dev tun0 table 100 2>/dev/null || true
    fi
    sleep 5
done
