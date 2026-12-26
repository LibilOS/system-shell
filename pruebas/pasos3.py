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
S={"t":"prueba","ir":"seccion","seccion":"Bloqueo y seguridad"}; F2=t(100,235)
m(S); m(*[t(196,220)],e=.6); m(*pin("280519",Y)); m(*pin("280519",Y),e=1.2); print('1 pin:',cl({'o':'estado'})['tipo'])
m(t(100,350),e=.6); foto('01-actual'); m(*pin("280518",Y),e=1); foto('02-actual-mal'); m(*pin("280519",Y),e=1); foto('03-nueva')
m(F2,e=.5); m(*kb("qwertyuio"),L,e=.6); m(F2,e=.5); m(*kb("qwertyuio"),L,e=1.3); print('2 a contraseña:',cl({'o':'estado'})['tipo'])
m(t(100,427),e=.6); foto('04-quitar'); m(F2,e=.5); m(*kb("qwertyuio"),L,e=1.6); foto('05-sin'); print('3 quitada:',repr(cl({'o':'estado'})['tipo']))
# Sin clave, apagar no bloquea; con clave y una llamada previa, la llamada sigue visible.
m(t(196,220),e=.6); m(*pin("280519",Y)); m(*pin("280519",Y),e=1.2)
m({"t":"llamada","v":{"numero":"5550100","entrante":True,"estado":"entrante","segundos":0}},e=.5); foto('06-aviso-abierto')
m({"t":"candado","v":True,"tipo":"pin","fallos":0,"espera":0},e=.6); foto('07-bloquea-timbrando')
m(t(196,826),e=.6); foto('08-salir-sin-colgar')
m({"t":"candado","v":True,"tipo":"pin","fallos":7,"espera":300},{"t":"llamada","v":None},e=4); foto('09-espera')
