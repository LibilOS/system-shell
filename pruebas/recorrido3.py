# Bloqueo, alarma y llamada, con un servicio de clave de prueba.
from ensayo import *
sistema()
def cl(**m):
    s = socket.socket(socket.AF_UNIX); s.settimeout(8); s.connect(E + '/clave/zocalo'); s.sendall((json.dumps(m) + '\n').encode()); return json.loads(s.makefile().readline())
print(cl(o='estado')); print(cl(o='poner', tipo='pin', clave='', nueva='246810')); print(cl(o='estado'))
abrir(espera=2.5); foto('40-portada'); ve('Desliza hacia arriba')
avisa('Mensajes', 'org.libilos.Mensajes', 'Ana', 'Nos vemos a las 5'); foto('41-aviso-app'); nove('Nos vemos')
tema(avisos='todo'); foto('42-aviso-todo'); ve('Nos vemos'); tema(avisos='cuenta'); foto('43-aviso-cuenta'); ve('1 notificación'); tema(reloj='apilado'); foto('44-apilado'); tema(reloj='lateral', contraste='si', texto='enorme'); foto('45-enorme'); tema(iniciado='si')
arrastra((200, 700), (200, 300)); time.sleep(.4); foto('46-clave'); ve('Escribe tu PIN')
for d in '111111': toca(d, e=.15)
time.sleep(1.2); foto('47-mal')
evento(t='alarma', v=dict(titulo='Despertar', posponer=10, sonido='amanecer')); foto('48-alarma'); ve('Posponer 10 min'); evento(t='alarma', v=None)
for d in '246810': toca(d, e=.15)
time.sleep(1.5); foto('49-abierto'); ve('Reloj')
evento(t='contactos', v=[dict(id=1, nombre='Ana Ruiz', favorito=True, numeros=[['55 0000 0001', '5500000001']])])
evento(t='llamada', v=dict(estado='entrante', numero='+525500000001', id='x')); time.sleep(.6); foto('50-llamada')
fin()
