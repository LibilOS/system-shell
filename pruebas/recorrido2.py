# Todas las apps, buscador, panel, recientes y avisos.
from ensayo import *
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'
abrir(espera=2.5)
arrastra((200, 560), (200, 300)); ve('Todas las apps', 'Consola'); foto('20-apps')
toca('Apps, contactos y ajustes'); teclas('no'); time.sleep(.4); foto('21-buscar'); ve('Notas', 'Notificaciones')
evento(t='volver'); punto(200, 802); time.sleep(.5)
avisa('Notas', 'org.libilos.Notas', 'Recordatorio', 'Comprar café'); foto('22-aviso')
arrastra((200, 10), (200, 300)); ve('Notificaciones', 'Comprar café'); foto('23-panel')
toca('Editar'); foto('24-panel-edita'); ve('Disponibles'); toca('Modo oscuro'); toca('Listo'); ve('Modo oscuro'); toca('Modo oscuro'); time.sleep(.5); foto('25-panel-oscuro')
toca('Modo oscuro'); arrastra((200, 780), (200, 400)); time.sleep(.5)
for a in ('Notas', 'Calculadora', 'Reloj'): toca(a); time.sleep(3.2); foto('26-' + a.lower()); pide(p=[[200, 14], [200, 4]], w='abajo'); time.sleep(1.2)
foto('27-inicio')
pide(p=[[200, 802], [200, 700], [200, 600]] + [[200, 600]] * 30, ms=16); time.sleep(1.2); foto('28-recientes')
fin()
