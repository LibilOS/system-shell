# Ubicación con el GeoClue de verdad y un GPS simulado: llega con la ubicación encendida, y apagarla corta a la app y apaga el GPS.
from ensayo import *
import atexit, dbus, glob
open(E + '/gps.py', 'w').write('''
import dbus, dbus.service, dbus.mainloop.glib, os, time
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True); b = dbus.SessionBus(); MM = "org.freedesktop.ModemManager1"; R = "/org/freedesktop/ModemManager1"; P = "org.freedesktop.DBus.Properties"; n = dbus.service.BusName(MM, b)
def suma(x):
    c = 0
    for k in x: c ^= ord(k)
    return "$%s*%02X" % (x, c)
def nmea(): return suma("GPGGA,%s,1903.0840,N,09813.0800,W,1,08,1.0,2160.0,M,0.0,M,," % time.strftime("%H%M%S.00", time.gmtime())) + "\\r\\n"
def nota(x): open(os.environ["E"] + "/gps.log", "a").write(x + "\\n")
D = lambda d: dbus.Dictionary(d, signature="sv")
class M(dbus.service.Object):
    en = 0
    def todo(s): return {MM + ".Modem": D({"State": dbus.Int32(8), "Device": "x", "Bearers": dbus.Array([], signature="o")}), MM + ".Modem.Location": D({"Capabilities": dbus.UInt32(7), "Enabled": dbus.UInt32(s.en), "SignalsLocation": False, "GpsRefreshRate": dbus.UInt32(30)})}
    @dbus.service.method(P, in_signature="s", out_signature="a{sv}")
    def GetAll(s, i): return s.todo().get(i, D({}))
    @dbus.service.method(P, in_signature="ss", out_signature="v")
    def Get(s, i, k): return s.todo()[i][k]
    @dbus.service.signal(P, signature="sa{sv}as")
    def PropertiesChanged(s, i, c, v): pass
    @dbus.service.method(MM + ".Modem.Location", in_signature="ub")
    def Setup(s, f, x): s.en = int(f); nota("enciende %d" % f); s.PropertiesChanged(MM + ".Modem.Location", D({"Enabled": dbus.UInt32(f), "SignalsLocation": x}), dbus.Array([], signature="s")); GLib.timeout_add(700, s.sale)
    def sale(s): s.PropertiesChanged(MM + ".Modem.Location", D({"Location": s.GetLocation()}), dbus.Array([], signature="s")); return bool(s.en & 4)
    @dbus.service.method(MM + ".Modem.Location", in_signature="u")
    def SetGpsRefreshRate(s, r): nota("ritmo %d" % r)
    @dbus.service.method(MM + ".Modem.Location", out_signature="a{uv}")
    def GetLocation(s): return dbus.Dictionary({dbus.UInt32(4): nmea()} if s.en & 4 else {}, signature="uv")
m = M(b, R + "/Modem/0")
class Raiz(dbus.service.Object):
    @dbus.service.method("org.freedesktop.DBus.ObjectManager", out_signature="a{oa{sa{sv}}}")
    def GetManagedObjects(s): return dbus.Dictionary({dbus.ObjectPath(R + "/Modem/0"): m.todo()}, signature="oa{sa{sv}}")
Raiz(b, R); GLib.MainLoop().run()
''')
os.environ['DBUS_SYSTEM_BUS_ADDRESS'] = os.environ['DBUS_SESSION_BUS_ADDRESS']; vivos = []; atexit.register(lambda: [x.kill() for x in vivos])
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
lanza(sys.executable, E + '/gps.py'); lanza('/usr/libexec/geoclue', env={**os.environ, 'G_MESSAGES_DEBUG': 'Geoclue'}, stdout=open(E + '/geo.log', 'a')); time.sleep(1)
pon(PE, **{'org.libilos.Maps.desktop': {'ubicacion': True}}); abrir(espera=3)
c = Cliente('org.libilos.Maps'); igual(c.empieza(), 'AccessDenied', 'con la ubicación apagada no se da')
pon(AJ, ubicacion=True)
ag = next(n for n in b.list_names() if n.startswith(':') and pregunta(n))
igual(pregunta(ag, 'org.libilos.Maps'), (True, 8), 'el agente autoriza a la app con permiso'); igual(pregunta(ag, 'org.otra.App'), (False, 0), 'y niega a la que no lo tiene')
c = Cliente('org.libilos.Maps'); igual(c.empieza(), 'sí', 'con permiso empieza'); igual(c.lugar(), (19.051, -98.218), 'llega la posición del GPS')
pon(AJ, ubicacion=False); time.sleep(1); igual(bool(c.ve('Active')), False, 'apagarla corta a la app')
time.sleep(1); igual([x for x in open(E + '/gps.log').read().split('\n') if 'enciende' in x], ['enciende 4', 'enciende 0'], 'y apaga el GPS')
g = open(E + '/geo.log').read(); igual(['WiFi source: disabled' in g, '3G source: disabled' in g, 'Sending' in g], [True, True, False], 'Wi-Fi y antenas no se consultan')
fin()
