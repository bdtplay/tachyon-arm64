# Tachyon 2.0 + Tachyon Core (ARM64) для MikroTik RouterOS v7

Автономный Docker-образ на базе **Alpine Linux (`linux/arm64`)** с предустановленным **Tachyon 2.0** и ядром **Tachyon Core**, адаптированный для работы в изолированных контейнерах MikroTik RouterOS v7.

### Требования к оборудованию
* **Архитектура:** ARM64 (**hAP ax³, RB5009, L009, Chateau LTE12/5G, CCR2004/2116** и др.).
* **Накопитель:** внешний USB-накопитель, microSD или NVMe (размер распакованного контейнера на диске составляет **~65 МБ**, модели без внешнего порта расширения памяти, такие как *hAP ax²*, не подходят).
* **ОЗУ:** от 512 МБ.

---

## ✨ Особенности сборки
* **Готов к работе в контейнере RouterOS:** при запуске автоматически отключаются `tun_auto_route`, `tun_kill_switch` и привязка к LAN-интерфейсу, чтобы контейнер не терял связь со шлюзом MikroTik.
* **Авторедирект по короткому имени:** на 80-м порту работает `darkhttpd`, который перенаправляет запросы с `http://tachyon.lan` на веб-панель `http://tachyon.lan`.
* **Универсальный NAT и автоматический `/dev/net/tun`:** устройство туннеля и правила маскарадинга создаются автоматически при каждом старте контейнера независимо от имени интерфейса `veth`.

---

## 🚀 Установка на MikroTik (RouterOS v7)

### 1. Подготовка сети и DNS
Создайте виртуальный интерфейс `veth` (в примере используется подсеть `192.168.254.0/24` в бридже `Bridge-Docker`) и статическую DNS-запись:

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

Дождитесь окончания распаковки (`stopped`) и запустите контейнер:
```routeros
/container/start 0
```

---

## 🌐 Доступ к веб-панели
Откройте в браузере из локальной сети:
* **Короткий адрес:** `http://tachyon.lan` *(автоматически перенаправит на `:1680`)*
* **Прямой адрес:** `http://192.168.254.5`

*(При первом входе авторизация отключена — сразу перейдите в настройки панели через поиск `Ctrl + K` -> «пароль» и задайте свои учётные данные).*
