from comun import *
T=lambda x,y,**k: t(x,y,"teclado",**k)
F={c:(4+38.5*i+19,31+54*f) for f,l in enumerate(["qwertyuiop","asdfghjklñ"]) for i,c in enumerate(l)}
nota('App A','Aviso uno','Este se queda'); nota('App B','Aviso dos','Este se quita')
m(t(150,642),e=3.5); m(t(360,9,"abajo"),e=.6)
s=socket.socket(socket.AF_UNIX); s.connect(D+'/prueba')
for c in "tequieropapa": s.sendall((json.dumps(T(*F[c],ms=5,fin=8))+'\n').encode()); time.sleep(.045)
time.sleep(.7); foto('1')                                # doce letras seguidas, en orden
m(T(360,139,fin=1000),e=1.2); foto('2')                  # borrar mantenido
m(T(196,250),e=.7); foto('3')                            # esconder: queda el botón
m(t(196,16,"arriba"),e=.7); m({"w":"principal","p":[[60,600],[120,600],[200,600],[290,600],[330,600]],"ms":30},e=.7); foto('4')
m(t(196,860),e=.4); m(t(360,9,"abajo"),e=.5)
m({"t":"candado","v":True,"tipo":"pin","fallos":0,"espera":0},e=.8); nota('App C','Secreto','No debe verse'); time.sleep(.6); foto('5')
m({"t":"candado","v":False,"tipo":"","fallos":0,"espera":0},e=.9); foto('6')
