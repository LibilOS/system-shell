# En el teléfono, sin instalar: Shell bloqueable sobre phoc, en pantalla virtual, con la Calculadora detrás.
D=$(mktemp -d); dpkg-deb -x ~/bloqueo-1/paquetes/libilos-shell_0.3.0_arm64.deb $D/p; export XDG_RUNTIME_DIR=/run/user/$(id -u) LANG=es_MX.UTF-8 XDG_CURRENT_DESKTOP=LibilOS:GNOME
mkdir $D/c; export LIBILOS_CLAVE_ZOCALO=$D/zocalo; STATE_DIRECTORY=$D/c LIBILOS_USUARIO=$(id -u) $D/p/usr/lib/libilos/libilos-clave & K=$!
sed 's/DSI-1/HEADLESS-1/' $D/p/etc/libilos/phoc.ini > $D/phoc.ini; echo 'mode = 1080x2400' >> $D/phoc.ini
cat > $D/s <<X
#!/bin/sh
echo \$WAYLAND_DISPLAY > $D/wl
LIBILOS_BASE=debian LIBILOS_BLOQUEO=1 LIBILOS_PRUEBA=$D/prueba $D/p/usr/bin/libilos-shell &
echo \$! > $D/pid; while [ ! -e $D/otra ]; do sleep .2; done; kill -9 \$(cat $D/pid)
LIBILOS_BASE=debian LIBILOS_BLOQUEO=1 LIBILOS_PRUEBA=$D/prueba $D/p/usr/bin/libilos-shell &
sleep 14
X
chmod +x $D/s; WLR_BACKENDS=headless timeout 34 dbus-run-session phoc -C $D/phoc.ini -E $D/s > $D/log 2>&1 &
sleep 5; export WAYLAND_DISPLAY=$(cat $D/wl)
python3 - $D <<'P'
import socket,sys,time,json,subprocess
D=sys.argv[1]
def m(*l,e=.5):
    s=socket.socket(socket.AF_UNIX); s.connect(D+'/prueba')
    for x in l: s.sendall((json.dumps(x)+'\n').encode()); time.sleep(.13)
    time.sleep(e); s.close()
def t(x,y): return {"w":"principal","p":[[x,y]]}
def cl(o): s=socket.socket(socket.AF_UNIX); s.connect(D+'/zocalo'); s.sendall((json.dumps(o)+'\n').encode()); return json.loads(s.makefile().readline())
def foto(n): subprocess.run(['grim','-s','0.8',f'{D}/{n}.png'])
def pin(p,y0): return [t(82.5+114*((int(c)-1)%3 if c!='0' else 1), y0+80*((int(c)-1)//3 if c!='0' else 3)) for c in p]
cl({"o":"poner","tipo":"pin","nueva":"280519"})
m(t(150,642),e=3); foto('1')
open(D+'/otra','w').close(); time.sleep(4); foto('2')
m(*pin("280510",514),e=1); foto('3'); print(cl({"o":"estado"}),file=sys.stderr)
m(t(150,642),e=.3); m(t(310,754),e=.3); m(*pin("280519",514),e=1.2); foto('4'); print(cl({"o":"estado"}),file=sys.stderr)
P
kill $K; wait; grep -iE "qml|error" $D/log | cut -c1-160 | sort | uniq -c | head -8 >&2; rm -f $XDG_RUNTIME_DIR/libilos-cerrado; tar -C $D -cf - 1.png 2.png 3.png 4.png; rm -r $D
