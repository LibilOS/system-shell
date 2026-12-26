# En el teléfono, sin instalar: teclado y avisos sobre phoc, en pantalla virtual y con carpeta propia.
D=$(mktemp -d); dpkg-deb -x ~/teclado-1/paquetes/libilos-shell_0.4.0_arm64.deb $D/p; mkdir -m700 $D/r $D/c; ln -s /run/user/$(id -u)/systemd $D/r/systemd; export XDG_RUNTIME_DIR=$D/r LANG=es_MX.UTF-8 XDG_CURRENT_DESKTOP=LibilOS:GNOME; unset DBUS_SESSION_BUS_ADDRESS
export LIBILOS_CLAVE_ZOCALO=$D/zocalo; STATE_DIRECTORY=$D/c LIBILOS_USUARIO=$(id -u) $D/p/usr/lib/libilos/libilos-clave & K=$!
sed 's/DSI-1/HEADLESS-1/' $D/p/etc/libilos/phoc.ini > $D/phoc.ini; echo 'mode = 1080x2400' >> $D/phoc.ini
cat > $D/s <<X
#!/bin/sh
echo \$WAYLAND_DISPLAY > $D/wl; echo \$DBUS_SESSION_BUS_ADDRESS > $D/bus
LIBILOS_DEPURA=1 LIBILOS_BASE=debian LIBILOS_BLOQUEO=1 LIBILOS_PRUEBA=$D/prueba $D/p/usr/bin/libilos-shell &
while [ ! -e $D/fin ]; do sleep .3; done
X
chmod +x $D/s; WLR_BACKENDS=headless timeout 45 dbus-run-session phoc -C $D/phoc.ini -E $D/s > $D/log 2>&1 &
sleep 5; export WAYLAND_DISPLAY=$(cat $D/wl) DBUS_SESSION_BUS_ADDRESS=$(cat $D/bus)
cat > $D/comun.py <<'P'
import socket,sys,time,json,subprocess,os
D=os.environ['D']
def m(*l,e=.5):
    s=socket.socket(socket.AF_UNIX); s.connect(D+'/prueba')
    for x in l: s.sendall((json.dumps(x)+'\n').encode()); time.sleep(.13)
    time.sleep(e); s.close()
def t(x,y,w="principal",**k): return dict({"w":w,"p":[[x,y]]},**k)
def foto(n): subprocess.run(['grim','-s','0.8',f'{D}/{n}.png'])
def nota(app,tit,txt,acc="[]",hints="{}"):
    subprocess.run(['gdbus','call','--session','-d','org.freedesktop.Notifications','-o','/org/freedesktop/Notifications','-m','org.freedesktop.Notifications.Notify','--',app,'0','',tit,txt,acc,hints,'-1'],stdout=sys.stderr)
P
cat > $D/pasos.py
export D; PYTHONPATH=$D timeout 34 python3 $D/pasos.py; touch $D/fin; kill $K; wait
grep -vE '"t":"(estado|apps|redes|registro|ajustes|candado)"' $D/log | cut -c1-210 | tail -25 >&2; cd $D; tar -cf - *.png; cd /; rm -r $D
