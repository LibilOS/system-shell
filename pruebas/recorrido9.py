# En una llamada por el auricular, la pantalla se apaga junto a la oreja, no se bloquea y vuelve al separarla o al colgar.
from ensayo import *
import atexit, glob
sistema()
open(E + '/sensor.py', 'w').write('''
import dbus, dbus.service, dbus.mainloop.glib, json, os
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True); b = dbus.SessionBus(); S = "net.hadess.SensorProxy"; n = dbus.service.BusName(S, b)
def nota(x): open(os.environ["E"] + "/pedidos", "a").write(x + " ")
class O(dbus.service.Object):
    @dbus.service.method(S)
    def ClaimProximity(s): nota("pide")
    @dbus.service.method(S)
    def ReleaseProximity(s): nota("suelta")
    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="s", out_signature="a{sv}")
    def GetAll(s, i): return {"HasProximity": True, "ProximityNear": os.path.exists(os.environ["E"] + "/cerca")}
V = "org.libilos.Voz"; nv = dbus.service.BusName(V, b)
class Voz(dbus.service.Object):
    v = False
    @dbus.service.method(V, in_signature="b")
    def Altavoz(s, v): s.v = bool(v); nota("altavoz" if v else "auricular")
    @dbus.service.method(V, out_signature="b")
    def EsAltavoz(s): return s.v
Voz(b, "/org/libilos/Voz")
O(b, "/net/hadess/SensorProxy"); GLib.MainLoop().run()
''')
os.environ['DBUS_SYSTEM_BUS_ADDRESS'] = os.environ['DBUS_SESSION_BUS_ADDRESS']
L = [subprocess.Popen([sys.executable, f], stderr=open(E + '/falsos.log', 'a')) for f in (E + '/sensor.py', E + '/modem-falso.py')]; atexit.register(lambda: [x.kill() for x in L])
def cl(**m):
    s = socket.socket(socket.AF_UNIX); s.settimeout(8); s.connect(E + '/clave/zocalo'); s.sendall((json.dumps(m) + '\n').encode()); return json.loads(s.makefile().readline())
def luce():
    """Encendida o no. El compositor propio no entrega copias con la pantalla apagada."""
    z = glob.glob(os.environ['XDG_RUNTIME_DIR'] + '/sway-ipc*')
    if not z: return subprocess.run(['timeout', '4', 'grim', E + '/luce.png'], capture_output=True).returncode == 0
    return json.loads(subprocess.run(['swaymsg', '-s', z[0], '-t', 'get_outputs'], capture_output=True, text=True).stdout)[0]['power']
def oreja(v): open(E + '/cerca', 'w').close() if v else os.remove(E + '/cerca'); time.sleep(1)
def falso(m, *a): import dbus; return dbus.SessionBus().get_object('org.freedesktop.ModemManager1', '/org/freedesktop/ModemManager1/Modem/0').get_dbus_method(m, 'org.libilos.ModemFalso')(*a)
def pedidos(): return open(E + '/pedidos').read().split() if os.path.exists(E + '/pedidos') else []
cl(o='poner', tipo='pin', clave='', nueva='246810'); abrir(espera=2.5)
arrastra((200, 700), (200, 300)); time.sleep(.4)
for d in '246810': toca(d, e=.15)
time.sleep(1.5); nove('Desliza hacia arriba')
oreja(True); igual(luce(), True, 'sin llamada no se apaga'); igual(pedidos(), [], 'sin llamada no se enciende el sensor'); oreja(False)
falso('Entra', '+525500000001'); time.sleep(1.5); oreja(True); igual(luce(), True, 'timbrando no se apaga'); oreja(False)
__import__('dbus').SessionBus().get_object('org.freedesktop.ModemManager1', '/org/freedesktop/ModemManager1/Call/1').Accept(dbus_interface='org.freedesktop.ModemManager1.Call'); time.sleep(2); igual(pedidos(), ['pide'], 'pide el sensor al hablar'); foto('1-hablando')
oreja(True); igual(luce(), False, 'junto a la oreja se apaga')
oreja(False); igual(luce(), True, 'al separarla vuelve'); nove('Desliza hacia arriba'); foto('2-separada')
toca('Altavoz', e=1.5); igual(pedidos(), ['pide', 'altavoz', 'suelta'], 'Altavoz cambia la salida y suelta el sensor'); foto('2b-altavoz')
oreja(True); igual(luce(), True, 'con altavoz no se apaga'); oreja(False)
toca('Altavoz', e=1.5); igual(pedidos()[3:], ['auricular', 'pide'], 'otro toque vuelve al auricular')
oreja(True); igual(luce(), False, 'se apaga otra vez'); falso('Cuelga'); time.sleep(2); igual(luce(), True, 'al colgar vuelve'); nove('Desliza hacia arriba'); igual(pedidos()[5:], ['suelta'], 'suelta el sensor al colgar'); foto('3-colgada')
fin()
