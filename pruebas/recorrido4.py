# Recientes en sus cuatro vistas, fijar, capturas y grabación de pantalla.
from ensayo import *
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'
sonido()
def tema2(**v): c = json.load(open(CFG)) if os.path.exists(CFG) else {}; c.update(v); tema(**c)
abrir(espera=2.5)
def barra(ps, ms=16): pide(p=ps, w='abajo', ms=ms)
for a in ('Notas', 'Calculadora', 'Reloj'):
    toca(a); time.sleep(3); barra([[200, 16]] * 12 + [[200, 6], [200, -20], [200, -60]]); time.sleep(1.3)
print(subprocess.run('ls -la $XDG_RUNTIME_DIR/libilos-previas', shell=True, capture_output=True, text=True).stdout)
def rec(): pide(p=[[200, 802], [200, 700], [200, 600]] + [[200, 600]] * 30, ms=16); time.sleep(1.3)
rec(); foto('60-horizontal'); ve('Apps abiertas', 'Cerrar todas')
for v in ('vertical', 'pila', 'cuadricula'): tema2(recientes=v); time.sleep(.6); foto('61-' + v)
larga('Notas', 0); foto('62-menu'); toca('Fijar'); time.sleep(.3); ve('Cerrar las no fijadas'); toca('Cerrar las no fijadas'); time.sleep(1.5); foto('63-fijada'); l = textos(); igual('Reloj' in l, False, 'cerradas'); ve('Notas')
pide(p=[[200, 802], [200, 700]]); time.sleep(.6); toca('Archivos'); time.sleep(3)
evento(t='volver'); pide(t='nada')
D = os.path.expanduser('~')
barra([[200, 16]] * 3 + [[200, -60]]); time.sleep(1); arrastra((200, 10), (200, 300)); toca('Editar'); toca('Captura'); toca('Listo'); toca('Captura'); time.sleep(1.6); foto('64-captura')
fs = subprocess.run(['find', D, '-name', 'Captura*.png'], capture_output=True, text=True).stdout; print(fs); igual(len(fs.split('\n')), 2, 'captura')
arrastra((200, 10), (200, 300)); toca('Editar'); toca('Grabar pantalla'); toca('Listo'); toca('Grabar pantalla'); time.sleep(4); foto('65-grabando'); toca('Detener'); time.sleep(3)
fs = subprocess.run(['find', D, '-name', 'Pantalla*.mp4', '-size', '+2k'], capture_output=True, text=True).stdout; print(fs); igual(len(fs.split('\n')), 2, 'grabación')
fin()
