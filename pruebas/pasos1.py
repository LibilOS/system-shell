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
Y=300; B=514; P="280519"
m({"t":"prueba","ir":"seccion","seccion":"Bloqueo y seguridad"}); m(t(196,220),e=.6)
m(*pin(P,Y),e=.5); foto('01-repite')
m(*pin("280518",Y),e=.5); foto('02-distinto')
m(*pin(P,Y)); m(*pin(P,Y),e=1.2); foto('03-guardado'); print('creado',cl({"o":"estado"}))
m(t(196,505),e=1.5); foto('04-bloqueado'); print('marca',os.path.exists('/run/user/10000/libilos-cerrado'))
m(*pin("111112",B),e=1); foto('05-fallo'); print(cl({"o":"estado"}))
m({"t":"llamada","v":{"numero":"5550100","entrante":True,"estado":"entrante","segundos":0}},e=.8); foto('06-entrante')
m({"t":"llamada","v":{"numero":"5550100","entrante":True,"estado":"activa","segundos":3}},e=.8); foto('07-hablando')
m({"t":"llamada","v":None},e=.8); foto('08-colgada')
m(t(196,833),e=.6); foto('09-emergencia'); m(t(196,530),e=.6)
for i in range(4): m(*pin("111112",B),e=.7)
foto('10-espera'); print(cl({"o":"estado"})); m(*pin(P,B),e=.6); print('en espera',cl({"o":"estado"}))
