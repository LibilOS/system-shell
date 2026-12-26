import socket,time,subprocess,json,os
def m(*l,e=.5):
    s=socket.socket(socket.AF_UNIX); s.connect('/run/user/10000/prueba')
    for x in l: s.sendall((json.dumps(x)+'\n').encode()); time.sleep(.13)
    time.sleep(e); s.close()
def t(x,y): return {"w":"principal","p":[[x,y]]}
def foto(n): subprocess.run(['grim','-s','1','/run/user/10000/%s.png'%n])
def cl(o):
    s=socket.socket(socket.AF_UNIX); s.connect('/tmp/clave/zocalo'); s.sendall((json.dumps(o)+'\n').encode()); return json.loads(s.makefile().readline())
def pin(p,y0): return [t(82.5+114*((int(c)-1)%3 if c!='0' else 1), y0+80*((int(c)-1)//3 if c!='0' else 3)) for c in p]
def kb(s): 
    F=["qwertyuiop","asdfghjklñ"]; return [t(4+38.5*(r.index(c)+.5),632+54*i) for c in s for i,r in enumerate(F) if c in r]
L=t(350,794); Y=305; B=514
def vivo(): return subprocess.run(['pgrep','-x','-u','libil','libilos-shell'],capture_output=True,text=True).stdout.split()
m({"t":"prueba","ir":"seccion","seccion":"Bloqueo y seguridad"}); m(t(196,290),e=.6)
m(t(100,235),e=.6); m(*kb("qwertyuio"),e=.3); foto('01-contra'); m(L,e=.6); foto('02-repite')
m(t(100,235),e=.5); m(*kb("qwertyuio"),L,e=1.3); print('creada',cl({"o":"estado"})['tipo'])
m(t(196,505),e=1); foto('03-bloqueo')
m({"t":"llamada","v":{"numero":"5550100","entrante":True,"estado":"entrante","segundos":0}},{"t":"llamada","v":None},e=.4); foto('04-aviso')
m(t(100,282),e=.6); foto('05-teclado'); m(*kb("asdfghjk"),L,e=1.2); foto('06-mal')
m(t(100,295),e=.5); m(*kb("qwertyuio"),L,e=1.5); foto('07-dentro'); print('abierto, marca:',os.path.exists('/run/user/10000/libilos-cerrado'))
a=vivo()
# Caída sin bloquear: vuelve sola, y pide la clave.
subprocess.run(['pkill','-9','-x','libilos-shell']); time.sleep(4); b=vivo(); print('caida abierta: antes',a,'despues',b); foto('08-tras-caida'); print('marca',os.path.exists('/run/user/10000/libilos-cerrado'))
m(t(100,282),e=.5); m(*kb('qwertyuio'),L,e=1.5); m({'t':'prueba','ir':'seccion','seccion':'Bloqueo y seguridad'}); m(t(100,427),e=.7); foto('09-quitar'); m(t(100,235),e=.5); m(*kb('qwertyuio'),L,e=1.8); print('quitada:',cl({'o':'estado'})); foto('10-sin')
m(t(196,290),e=.6); m(t(100,235),e=.5); m(*kb('qwertyuio'),L,e=.5); m(t(100,235),e=.5); m(*kb('qwertyuio'),L,e=1.3); m(t(196,505),e=1); print('de nuevo',os.path.exists('/run/user/10000/libilos-cerrado'))
# Caída bloqueado: la sesión no la reabre sobre las apps.
subprocess.run(['pkill','-9','-x','libilos-shell']); time.sleep(3); print('caida bloqueada, interfaz:',vivo(),'sesion:',subprocess.run(['pgrep','-f','libilos/sesion'],capture_output=True,text=True).stdout.split())
