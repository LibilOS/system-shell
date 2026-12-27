# Abrir desde una carpeta, orden de Recientes, menú de apagado y nivel de la linterna.
from ensayo import *
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'
B = E + '/foco'; os.makedirs(B, exist_ok=True); open(B + '/max_brightness', 'w').write('255'); open(B + '/brightness', 'w').write('0'); os.environ['LIBILOS_LINTERNA'] = B + '/brightness'
foco = lambda: int(open(B + '/brightness').read())
corre = lambda n: subprocess.run(['pgrep', '-f', 'libilos-app .*/' + n], capture_output=True).returncode == 0
def primera(n):
    """Toca la tarjeta y dice si era la primera: la segunda queda fuera del centro."""
    r = pide(toca=n, n=0); time.sleep(1.5); print('  ', n, r); return 100 < r.get('x', 0) < 300
def recientes(n): pide(p=[[200, 802], [200, 700], [200, 600]] + [[200, 600]] * 30, ms=16); time.sleep(1.4); foto(n); ve('Apps abiertas')
def inicio(): pide(p=[[200, 804 - i * 25] for i in range(8)], ms=12); time.sleep(1.2)
abrir(espera=2.5); ve('Reloj', 'Notas', 'Archivos')
arr = lambda a, b: (pide(p=[[a[0], a[1]]] * 34 + [[a[0] + (b[0]-a[0])*i/14, a[1] + (b[1]-a[1])*i/14] for i in range(15)] + [list(b)] * 6, ms=16), time.sleep(1.6))
# Carpeta: la app tocada se abre y la carpeta se cierra.
arr((60, 330), (155, 330)); toca('Listo'); punto(60, 330); foto('1-carpeta'); ve('Música', 'Galería')
igual(corre('music'), False, 'todavía cerrada'); toca('Música'); time.sleep(3); foto('2-musica'); igual(corre('music'), True, 'abre desde la carpeta')
if fallos: fin()
# Recientes: primero la última usada, también al volver a una ya abierta.
def casa(): pide(p=[[200, 16]] * 12 + [[200, 6], [200, -20], [200, -60]], w='abajo'); time.sleep(1.3)
casa(); toca('Notas'); time.sleep(3); igual(corre('notes'), True, 'abre la segunda'); casa()
recientes('3-recientes'); igual(primera('Música'), False, 'la última abierta va primero'); casa()
recientes('4-recientes-vuelta'); igual(primera('Música'), True, 'volver a una app la pone primero'); casa()
# Linterna: el nivel sale solo encendida, se aplica al momento y se recuerda.
arrastra((200, 10), (200, 300)); ve('Notificaciones'); igual(foco(), 0, 'apagada'); toca('Linterna'); time.sleep(1); foto('5-linterna'); igual(foco(), 85, 'un tercio al principio')
punto(340, 492); time.sleep(.8); alta = foco(); foto('6-linterna-alta'); igual(alta > 200, True, 'sube'); igual(json.load(open(CFG)).get('linterna', 0) > 80, True, 'se guarda')
toca('Linterna', 0); time.sleep(1); igual(foco(), 0, 'se apaga'); toca('Linterna', 0); time.sleep(1); igual(foco(), alta, 'recuerda el nivel')
arrastra((200, 760), (200, 300)); nove('Notificaciones')
# Menú del botón de encendido: también bloqueado, donde no ofrece bloquear.
evento(t='energia'); foto('7-menu'); ve('Apagar', 'Reiniciar', 'Cancelar'); toca('Cancelar'); nove('Reiniciar')
evento(t='energia'); evento(t='pantalla', v=False); evento(t='pantalla', v=True); nove('Reiniciar')
evento(t='candado', v=True, tipo='pin'); evento(t='energia'); foto('8-menu-bloqueado'); ve('Apagar'); igual('Bloquear' in textos(), False, 'bloqueado no ofrece bloquear'); toca('Cancelar'); nove('Reiniciar')
evento(t='candado', v=False, tipo='pin'); evento(t='energia'); time.sleep(.5); foto('9-menu-con-clave'); igual('Bloquear' in textos(), True, 'con clave ofrece bloquear'); toca('Cancelar')
fin()
