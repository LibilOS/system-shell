#!/bin/bash
# En la VM: recorre el bloqueo con toques simulados. El PIN es solo de este ensayo.
R=~/limpia/raiz; F=/trabajo/shell/debian/fotos-bloqueo; mkdir -p $F; rm -f $F/*
sudo mkdir -p $R/run/user/10000 $R/tmp/clave; sudo rm -rf $R/tmp/clave/*; sudo chroot $R chown libil:libil /run/user/10000; sudo chroot $R chown 65534 /tmp/clave; sudo chmod 755 $R/tmp/clave
sudo chroot $R setpriv --reuid 65534 --clear-groups env STATE_DIRECTORY=/tmp/clave LIBILOS_CLAVE_ZOCALO=/tmp/clave/zocalo /usr/lib/libilos/libilos-clave > /tmp/clave.log 2>&1 &
cat > /tmp/dentro2.sh <<'X'
rm -f /run/user/10000/wayland-* /run/user/10000/prueba /run/user/10000/*.png
export XDG_RUNTIME_DIR=/run/user/10000 HOME=/home/libil LANG=es_MX.UTF-8 XDG_CURRENT_DESKTOP=LibilOS:GNOME LIBILOS_DEPURA=1 LIBILOS_PRUEBA=/run/user/10000/prueba LIBILOS_CLAVE_ZOCALO=/tmp/clave/zocalo
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 LIBGL_ALWAYS_SOFTWARE=1; cd ~
printf 'output HEADLESS-1 resolution 1080x2400 scale 2.666667\nxwayland disable\nexec /usr/lib/libilos/sesion; exit\n' > /run/user/10000/sway.conf
timeout ${T:-65} dbus-run-session sh -c 'echo $DBUS_SESSION_BUS_ADDRESS > /run/user/10000/bus.txt; exec sway -c /run/user/10000/sway.conf' > /run/user/10000/log 2>&1 &
for i in $(seq 1 20); do [ -S /run/user/10000/prueba ] && break; sleep 0.5; done; sleep 3
export WAYLAND_DISPLAY=$(ls /run/user/10000 | grep -E '^wayland-[0-9]+$' | head -1)
export DBUS_SESSION_BUS_ADDRESS=$(cat /run/user/10000/bus.txt); python3 /tmp/pasos.py; pkill -u libil -x sway; wait
grep -vE "\{\"t\"|^qml: " /run/user/10000/log | sort | uniq -c | sort -rn | cut -c1-200 | head -20
X
sudo cp /tmp/dentro2.sh $R/tmp/; sudo cp /trabajo/shell/debian/${1:-pasos1.py} $R/tmp/pasos.py ; sudo cp /trabajo/shell/debian/comun.py $R/tmp/
sudo chroot $R runuser -u libil -- bash /tmp/dentro2.sh
sudo pkill -x libilos-clave; cat /tmp/clave.log
sudo bash -c "cp $R/run/user/10000/*.png $F/"; ls $F
