# Inicio, carpetas, menús, buscador y edición.
from ensayo import *
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'
INI = os.path.expanduser('~/.config/libilos/inicio.json')
def dis(): return json.load(open(INI))
def centro(t): r = pide(lee=True); return r
abrir(espera=2.5); ve('Reloj', 'Notas', 'Archivos')
larga('Notas'); ve('Quitar del inicio', 'Información de la app'); foto('02-menu-app')
tecla(0x01000000); punto(200, 30)
evento(t='volver'); 
# arrastrar Reloj sobre Notas crea una carpeta
if any('Quitar del inicio' in x for x in textos()): punto(200, 60)
arr = lambda a, b: (pide(p=[[a[0], a[1]]] * 34 + [[a[0] + (b[0]-a[0])*i/14, a[1] + (b[1]-a[1])*i/14] for i in range(15)] + [list(b)] * 6, ms=16), time.sleep(1.6))
arr((60, 330), (155, 330)); foto('03-carpeta-hecha'); ve('Listo'); igual([x['k'] for x in dis()['paginas'][0]].count('carpeta'), 1, 'carpeta')
toca('Listo'); punto(60, 330); foto('04-carpeta'); ve('Reloj', 'Notas'); punto(200, 60)
larga('Carpeta'); toca('Cambiar nombre'); foto('05-nombre'); teclas('diario'); toca('Guardar'); ve('diario'); igual([x.get('n') for x in dis()['paginas'][0] if x['k'] == 'carpeta'], ['Diario'], 'nombre'); print('nombre', [x.get('n') for x in dis()['paginas'][0] if x['k'] == 'carpeta'])
# hueco vacío: edición
larga2 = pide(p=[[350, 572]], fin=700); time.sleep(1.1); ve('Agregar'); foto('06-edicion')
toca('Agregar', 0); ve('Widget', 'Contacto'); foto('07-agregar'); toca('Widget', 0); foto('08-widgets'); 
toca('Batería'); time.sleep(.5); foto('09-con-widget'); igual(sum(x['k'] == 'widget' for x in dis()['paginas'][0]), 3, 'widgets')
toca('Agregar', 0); toca('Página web'); teclas('debian.org'); toca('Agregar', None); time.sleep(.4); foto('10-web'); ve('debian.org'); toca('Listo')
fin()
