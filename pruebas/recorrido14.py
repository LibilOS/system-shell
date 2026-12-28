# Capturas con los botones y con el panel: el aviso se ve sobre una app, no tapa sus toques, y el volumen no cambia. Con COMPOSITOR=propio.
from ensayo import *
import glob, struct
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'; T = [E + '/enc', E + '/vol']; [os.mkfifo(t) for t in T]; os.environ['LIBILOS_BOTONES'] = ':'.join(T)
# Un pactl de mentira que recuerda el volumen y cuenta los cambios.
open(E + '/bin/pactl', 'w').write('#!/bin/sh\ncase "$1" in set-sink-volume) echo "$3" >> ' + E + '/vol.txt;; get-sink-volume) echo "Volume: front-left: 26214 / $(tail -1 ' + E + '/vol.txt | tr -d %)% / -20 dB";; esac\n'); os.chmod(E + '/bin/pactl', 0o755); open(E + '/vol.txt', 'w').write('50%\n')
abrir(espera=4); F = [open(t, 'wb', buffering=0) for t in T]; r = Raton()
def b(k, v, e=.06): F[0 if k == 116 else 1].write(b'\0' * 16 + struct.pack('=HHi', 1, k, v)); time.sleep(e)
def vols(): return open(E + '/vol.txt').read().split()
def fotos(): return sorted(glob.glob(os.path.expanduser('~/Im*genes/Capturas/*.png')))
def dedo(x, y): r.ir(x, y); time.sleep(.05); r.boton(1); time.sleep(.05); r.boton(0)
toca('Calculadora'); time.sleep(4); foto('1-app')
# 1. Primero volumen y luego encendido, sobre una app.
b(114, 1); b(116, 1); b(114, 0); b(116, 0); time.sleep(1.5); foto('2-aviso'); igual(len(fotos()), 1, 'una captura'); igual(vols(), ['50%'], 'el volumen no cambia'); nove('Apagar')
# 2. La segunda no trae el aviso de la primera: son iguales, píxel a píxel, en la zona del aviso.
b(116, 1); b(114, 1); b(114, 0); b(116, 0); time.sleep(1.5); l = fotos(); igual(len(l), 2, 'dos capturas')
if len(l) == 2:
    q = [subprocess.run(['gst-launch-1.0', '-q', 'filesrc', 'location=' + x, '!', 'pngdec', '!', 'videoconvert', '!', 'video/x-raw,format=RGB', '!', 'fdsink'], capture_output=True).stdout for x in l]; z = len(q[0]) // 2160 if q[0] else 0
    igual(bool(z) and q[0][z * 110:z * 460] == q[1][z * 110:z * 460], True, 'el aviso no sale en la captura')
# 3. Fuera del aviso, la app sigue recibiendo los toques; el aviso se va solo.
dedo(60, 640); time.sleep(.5); foto('3-toque-a-la-app'); time.sleep(6); foto('4-sin-aviso')
# 4. Solo volumen: baja, un poco después.
b(114, 1); b(114, 0); time.sleep(.6); igual(vols()[-1], '45%', 'bajar solo sí baja')
# 5. Borrar la manda a la papelera; Ver la abre en Galería.
b(116, 1); b(114, 1); b(114, 0); b(116, 0); time.sleep(1.5); dedo(305, 120); time.sleep(1.2); igual(len(fotos()), 2, 'se borró'); igual(len(glob.glob(os.path.expanduser('~/.local/share/Trash/files/*.png'))), 1, 'está en la papelera')
b(116, 1); b(114, 1); b(114, 0); b(116, 0); time.sleep(1.5); dedo(158, 120); time.sleep(4); foto('5-en-galeria'); igual(bool(subprocess.run(['pgrep', '-f', 'apps/gallery file://.*Captura'], capture_output=True).stdout), True, 'Galería la abre'); fin()
