# Ubicación con el GeoClue de verdad y el servicio del GPS con un punto simulado: llega con la ubicación encendida, y apagarla corta a la app y apaga el GPS.
from ensayo import *
import atexit, dbus, glob
os.environ['DBUS_SYSTEM_BUS_ADDRESS'] = os.environ['DBUS_SESSION_BUS_ADDRESS']; vivos = []; atexit.register(lambda: [x.kill() for x in vivos])
os.path.exists('/tmp/libilos-gps-ensayo.sock') and os.remove('/tmp/libilos-gps-ensayo.sock')
def lanza(*a, **k): vivos.append(subprocess.Popen(a, stderr=open(E + '/geo.log', 'a'), **k)); return vivos[-1]
G = 'org.freedesktop.GeoClue2'; P = 'org.freedesktop.DBus.Properties'; b = dbus.SessionBus()
AJ, PE = os.path.expanduser('~/.config/libilos/shell.json'), os.path.expanduser('~/.local/share/libilos/permisos.json')
def pon(f, **k): os.makedirs(os.path.dirname(f), exist_ok=True); d = json.load(open(f)) if os.path.exists(f) else {}; d.update(k); open(f + 't', 'w').write(json.dumps(d)); os.rename(f + 't', f); time.sleep(1.2)
class Cliente:
    def __init__(s, app):
        s.p = dbus.Interface(b.get_object(G, '/org/freedesktop/GeoClue2/Manager'), G + '.Manager').CreateClient(); s.o = b.get_object(G, s.p)
        for k, v in (('DesktopId', app), ('RequestedAccuracyLevel', dbus.UInt32(8))): s.o.Set(G + '.Client', k, v, dbus_interface=P)
    def empieza(s):
        try: s.o.Start(dbus_interface=G + '.Client'); return 'sí'
        except dbus.DBusException as e: return e.get_dbus_name().split('.')[-1]
    def ve(s, k): return s.o.Get(G + '.Client', k, dbus_interface=P)
    def lugar(s, t=12):
        for _ in range(t * 2):
            l = s.ve('Location')
            if len(l) > 1: q = b.get_object(G, l).GetAll(G + '.Location', dbus_interface=P); return round(float(q['Latitude']), 3), round(float(q['Longitude']), 3)
            time.sleep(.5)
def pregunta(n, app='x'):
    try: r = b.call_blocking(n, '/org/freedesktop/GeoClue2/Agent', G + '.Agent', 'AuthorizeApp', 'su', (app, 8), timeout=1); return bool(r[0]), int(r[1])
    except dbus.DBusException: return None
lanza('/obra/objetivo/debug/libilos-gps', '--ensayo', env={**os.environ, 'LIBILOS_GPS_ZOCALO': '/tmp/libilos-gps-ensayo.sock'}, stdout=open(E + '/gps.log', 'w')); lanza('/usr/libexec/geoclue', '-u', '/tmp/libilos-gps-ensayo.sock', env={**os.environ, 'G_MESSAGES_DEBUG': 'Geoclue'}, stdout=open(E + '/geo.log', 'a')); time.sleep(1)
pon(PE, **{'org.libilos.Maps.desktop': {'ubicacion': True}}); abrir(espera=3)
c = Cliente('org.libilos.Maps'); igual(c.empieza(), 'AccessDenied', 'con la ubicación apagada no se da')
pon(AJ, ubicacion=True)
ag = next(n for n in b.list_names() if n.startswith(':') and pregunta(n))
igual(pregunta(ag, 'org.libilos.Maps'), (True, 8), 'el agente autoriza a la app con permiso'); igual(pregunta(ag, 'org.otra.App'), (False, 0), 'y niega a la que no lo tiene')
c = Cliente('org.libilos.Maps'); igual(c.empieza(), 'sí', 'con permiso empieza'); igual(c.lugar(), (19.051, -98.218), 'llega la posición del GPS')
pon(AJ, ubicacion=False); time.sleep(1); igual(bool(c.ve('Active')), False, 'apagarla corta a la app')
time.sleep(1); igual([x for x in open(E + '/gps.log').read().split('\n') if x], ['GPS encendido', 'primera posición', 'GPS apagado'], 'y apaga el GPS')
g = open(E + '/geo.log').read(); igual(['WiFi source: disabled' in g, '3G source: disabled' in g, 'Sending' in g], [True, True, False], 'Wi-Fi y antenas no se consultan')
fin()
