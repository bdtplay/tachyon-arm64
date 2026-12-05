# Tachyon 2.0 + Tachyon Core (ARM64) для MikroTik RouterOS v7

Автономный Docker-образ на базе **Alpine Linux (`linux/arm64`)** с предустановленным **Tachyon 2.0** и ядром **Tachyon Core**, адаптированный для работы в режиме прозрачного шлюза (`TUN`) и прокси-сервера внутри контейнеров MikroTik RouterOS v7.

### Требования к оборудованию
* **Архитектура:** ARM64 (**hAP ax³, RB5009, L009, Chateau LTE12/5G, CCR2004/2116** и др.).
* **Накопитель:** внешний USB-накопитель, microSD или NVMe (размер распакованного контейнера на диске составляет **~65 МБ**).
* **ОЗУ:** от 512 МБ.

---

## ✨ Особенности сборки
* **Прозрачная маршрутизация (`TUN` + Policy-Based Routing):** транзитный трафик, приходящий от MikroTik, автоматически направляется в интерфейс `tun0` ядра Tachyon Core, в то время как веб-панель управления и локальные подсети (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) остаются полностью доступными.
* **Безопасный старт без потери связи:** при первом запуске отключаются агрессивный захват интерфейса (`tun_auto_route`), `tun_kill_switch` и вход по OpenWrt LuCI.
* **Универсальный редирект:** на 80-м порту работает `darkhttpd`, который автоматически перенаправляет запросы с `http://<IP_или_домен>` на веб-панель `:1680`.

---

## 🚀 Установка на MikroTik (RouterOS v7)

### 1. Подготовка сети и DNS
Создайте виртуальный интерфейс `veth` в бридже контейнеров (`Bridge-Docker`) и добавьте локальную DNS-запись:

```routeros
/interface/veth/add name=tachyon address=192.168.254.5/24 gateway=192.168.254.1
/interface/bridge/port/add bridge=Bridge-Docker interface=tachyon
/ip/dns/static/add name=tachyon.lan address=192.168.254.5
```

### 2. Загрузка и запуск контейнера
Укажите реестр `ghcr.io` и скачайте образ:

```routeros
/container/config/set registry-url=https://ghcr.io tmpdir=/usb1/pull
/container/add remote-image=ghcr.io/bdtplay/tachyon-arm64:latest interface=tachyon root-dir=/usb1/docker/tachyon start-on-boot=yes logging=no
```

Дождитесь окончания распаковки (`stopped`) и запустите контейнер (подставьте его номер из `/container/print`):
```routeros
/container/start 0
```

---

## 🌐 Доступ к панели и настройка пароля
Откройте в браузере из локальной сети:
* `http://tachyon.lan` или `http://192.168.254.5` *(автоматически перенаправит на порт `:1680`)*

При первом входе пароль отключён. Чтобы включить авторизацию и задать свои учётные данные:
1. Нажмите в панели **`Ctrl + K`** (глобальный поиск) и введите слово **`пароль`**.
2. Включите запрос пароля при входе, задайте логин и пароль и сохраните настройки.

---

## 🔀 Заворот трафика с MikroTik в контейнер
Чтобы направить трафик определённых устройств или списков адресов (`Address Lists`) через Tachyon:

```routeros
/routing/table/add name=to-tachyon fib
/ip/route/add dst-address=0.0.0.0/0 gateway=192.168.254.5 routing-table=to-tachyon
/ip/firewall/mangle/add chain=prerouting src-address=192.168.88.0/24 dst-address-list=blocked_sites action=mark-routing new-routing-mark=to-tachyon passthrough=no
```
