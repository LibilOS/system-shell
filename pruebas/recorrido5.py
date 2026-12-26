# Sensores simulados: el brillo sigue a la luz, aprende de la persona, y las apps giran con el teléfono.
from ensayo import *
import atexit
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'; B = E + '/luz'; os.makedirs(B, exist_ok=True); open(B + '/max_brightness', 'w').write('1000'); open(B + '/brightness', 'w').write('500'); os.environ['LIBILOS_BRILLO'] = B
open(E + '/sensor.py', 'w').write('''
import dbus, dbus.service, dbus.mainloop.glib, json, os
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True); b = dbus.SystemBus(); S = "net.hadess.SensorProxy"; n = dbus.service.BusName(S, b)
class O(dbus.service.Object):
    @dbus.service.method(S)
    def ClaimLight(s): pass
    @dbus.service.method(S)
    def ReleaseLight(s): pass
    @dbus.service.method(S)
    def ClaimAccelerometer(s): pass
    @dbus.service.method(S)
    def ReleaseAccelerometer(s): pass
    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="s", out_signature="a{sv}")
    def GetAll(s, i): return {"HasAmbientLight": True, "HasAccelerometer": True, **{k: (float(v) if k == "LightLevel" else v) for k, v in json.load(open(os.environ["E"] + "/sensor.json")).items()}}
O(b, "/net/hadess/SensorProxy"); GLib.MainLoop().run()
''')
def pon(l, o='normal'): open(E + '/s.tmp', 'w').write(json.dumps({'LightLevel': l, 'AccelerometerOrientation': o})); os.rename(E + '/s.tmp', E + '/sensor.json')
pon(5); bus = subprocess.Popen(['dbus-daemon', '--session', '--nofork', '--print-address'], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True); os.environ['DBUS_SYSTEM_BUS_ADDRESS'] = bus.stdout.readline().strip(); sp = subprocess.Popen([sys.executable, E + '/sensor.py'], stderr=open(E + '/sensor.log', 'w')); atexit.register(lambda: (sp.kill(), bus.kill()))
C = os.path.expanduser('~/.config/libilos/shell.json'); os.makedirs(os.path.dirname(C), exist_ok=True); json.dump({'brilloAuto': 'si', 'girar': True, 'iniciado': 'si'}, open(C, 'w'))
nivel = lambda: int(open(B + '/brightness').read()) / 10
abrir(espera=2.5); time.sleep(6); a = nivel(); pon(20000); time.sleep(8); b = nivel(); print('  oscuro', a, 'sol', b); igual(a < 30 and b > 85, True, 'brillo sigue la luz')
pon(5, 'left-up'); toca('Reloj', 0); time.sleep(5); foto('1-horizontal'); r = subprocess.run(['wlr-randr'], capture_output=True, text=True).stdout; igual('Transform: 90' in r, True, 'giró'); pon(5); time.sleep(3); r = subprocess.run(['wlr-randr'], capture_output=True, text=True).stdout; igual('Transform: normal' in r, True, 'volvió'); foto('2-vertical'); fin()
