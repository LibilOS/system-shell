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
