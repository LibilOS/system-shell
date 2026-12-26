import sys; sys.path.insert(0,'/tmp')
from comun import *
def tk(x,y,ms=16,fin=30): return {"w":"teclado","p":[[x,y]],"ms":ms,"fin":fin}
F=[(4,"qwertyuiop",0),(4,"asdfghjklñ",54)]
def nota(app,tit,txt,acc="[]",hints="{}",rid=0):
    r=subprocess.run(['gdbus','call','--session','-d','org.freedesktop.Notifications','-o','/org/freedesktop/Notifications','-m','org.freedesktop.Notifications.Notify','--',app,str(rid),'',tit,txt,acc,hints,'-1'],capture_output=True,text=True); print('nota',r.stdout.strip(),r.stderr.strip()[:200])
subprocess.run(['gdbus','call','--session','-d','org.freedesktop.Notifications','-o','/org/freedesktop/Notifications','-m','org.freedesktop.Notifications.GetServerInformation'])
foto('a0'); m({"t":"candado","v":False,"tipo":"","fallos":0,"espera":0},e=.5)
m(t(150,642),e=5); foto('a1')               # Calculadora: teclado abierto
m(tk(23,31),tk(62,31),tk(23+38.5*9,31),e=.5); foto('a2')   # 1 2 0 (o letras si no es numérico)
m(tk(23,193),e=.5); foto('a3')              # cambia letras/símbolos
m(tk(360,139,16,30),e=.5); foto('a4')       # borrar
nota('Reloj','Alarma de prueba','<b>Hora</b> de levantarse <img src="http://x/y.png"/>',"['default','Abrir','posponer','Posponer','parar','Detener']","{'desktop-entry':<'org.gnome.clocks'>}")
time.sleep(1); foto('a5')
m(t(196,858) if False else {"w":"arriba","p":[[196,16]]},e=1); foto('a6')
nota('Otra app','Segundo aviso','Texto normal con 3 < 5 &amp; más'); time.sleep(.5); foto('a7')
