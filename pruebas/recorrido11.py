# Etiquetas NFC con un lector simulado: solo se piden cuando toca, y nada se abre sin tocarlo.
from ensayo import *
import atexit
sistema(); os.makedirs(E + '/nfc/nfc0'); os.environ['LIBILOS_NFC'] = E + '/nfc'
open(E + '/lector.py', 'w').write('''
import dbus, dbus.service, dbus.mainloop.glib, os
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True); b = dbus.SessionBus(); N = "org.libilos.Nfc"; n = dbus.service.BusName(N, b); E = os.environ["E"]; quien = []
class O(dbus.service.Object):
    @dbus.service.method(N, in_signature="b", sender_keyword="de")
    def Buscar(s, v, de): quien[:] = [de] if v else []; open(E + "/pedidos", "a").write("si " if v else "no ")
    @dbus.service.method("prueba.Nfc", in_signature="s")
    def Acerca(s, t):
        m = dbus.lowlevel.SignalMessage("/org/libilos/Nfc", N, "Etiqueta"); m.append(t); m.set_destination(quien[0]); b.send_message(m)
O(b, "/org/libilos/Nfc"); GLib.MainLoop().run()
''')
for n in ('gio', 'wl-copy'): open(E + '/bin/' + n, 'w').write('#!/bin/sh\necho "' + n + ' $*" >> $E/hecho; [ ' + n + ' = gio ] || { cat; echo; } >> $E/hecho\n'); os.chmod(E + '/bin/' + n, 0o755)
os.environ['DBUS_SYSTEM_BUS_ADDRESS'] = os.environ['DBUS_SESSION_BUS_ADDRESS']
l = subprocess.Popen([sys.executable, E + '/lector.py'], stderr=open(E + '/falsos.log', 'a')); atexit.register(l.kill)
def cl(**m): s = socket.socket(socket.AF_UNIX); s.settimeout(8); s.connect(E + '/clave/zocalo'); s.sendall((json.dumps(m) + '\n').encode()); return json.loads(s.makefile().readline())
def acerca(**k): import dbus; dbus.SessionBus().get_object('org.libilos.Nfc', '/org/libilos/Nfc').Acerca(json.dumps(k), dbus_interface='prueba.Nfc'); time.sleep(.8)
def lee(f): f = E + '/' + f; return open(f).read().split('\n') if os.path.exists(f) else []
def pedidos(): return (lee('pedidos') or [''])[0].split()
def pon(**k): d = json.load(open(CFG)); d.update(k); open(CFG + 't', 'w').write(json.dumps(d)); os.rename(CFG + 't', CFG); time.sleep(1.7)
cl(o='poner', tipo='pin', clave='', nueva='246810'); abrir(espera=2.5); pon(nfc=True); igual(pedidos(), [], 'bloqueado no busca')
arrastra((200, 700), (200, 300)); time.sleep(.4)
for d in '246810': toca(d, e=.15)
time.sleep(2); igual(pedidos(), ['si'], 'al desbloquear, sí')
acerca(t='enlace', v='https://banco.mx@malo.com/entrar'); ve('Enlace a malo.com', 'https://banco.mx@malo.com/entrar', 'Abrir', 'Copiar'); foto('enlace'); igual(lee('hecho'), [], 'nada se abre solo')
toca('Abrir'); time.sleep(.6); igual(lee('hecho')[:1], ['gio open https://banco.mx@malo.com/entrar'], 'al tocar, se abre'); nove('Enlace a malo.com')
acerca(t='enlace', v='file:///etc/passwd'); ve('Dirección en la etiqueta', 'Copiar'); nove('Abrir'); toca('Copiar'); time.sleep(.6); igual(lee('hecho')[1:3], ['wl-copy ', 'file:///etc/passwd'], 'un archivo solo se copia')
acerca(t='wifi', red='Casa', clave='secreta99', seguridad='psk'); ve('Red Wi-Fi Casa', 'La contraseña viene en la etiqueta.', 'Conectar'); nove('secreta99'); foto('wifi')
acerca(t='contacto', v='BEGIN:VCARD\nFN:Ana Ruiz\nEND:VCARD'); nove('Red Wi-Fi Casa'); ve('Ana Ruiz'); toca('Ver contacto'); time.sleep(.6); igual([x for x in lee('hecho') if 'vcf' in x][0].endswith('libilos-contacto.vcf'), True, 'el contacto va a Teléfono')
acerca(t='ajena'); ve('Tarjeta detectada'); acerca(t='vacia'); ve('Etiqueta vacía')
igual(set(pedidos()), {'si'}, 'mientras, sigue buscando'); pon(nfc=False); igual(pedidos()[-1], 'no', 'apagarlo deja de buscar')
n = len(pedidos()); arrastra((200, 4), (200, 500)); foto('panel')
fin()
