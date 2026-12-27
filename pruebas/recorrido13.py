# De la Cámara a la foto y de vuelta: al cerrar una app se vuelve a la que la abrió. Con COMPOSITOR=propio.
from ensayo import *
import shutil
sistema()
# La Shell no pasa sus variables a las apps: el módulo de la cámara sin instalar se indica aquí. Lo que digan va a apps.log.
B = E + '/bin/libilos-app'; t = open(B).read(); open(B, 'w').write(t.replace('unset LIBILOS_PRUEBA;', f'unset LIBILOS_PRUEBA; export QML_IMPORT_PATH=/obra/camara; exec 2>>{E}/apps.log;'))
D = os.path.expanduser('~/Imágenes/Cámara'); os.makedirs(D); shutil.copy('/trabajo/libilos/apps/camera/pruebas/qr.jpg', D + '/IMG_20261227_010203.jpg')
P = os.path.expanduser('~/.local/share/libilos'); os.makedirs(P, exist_ok=True); json.dump({'org.libilos.Camara.desktop': {'camara': True, 'ubicacion': False}}, open(P + '/permisos.json', 'w'))
def vivas(): return sorted(set(x for x in ('camera', 'gallery') if subprocess.run(['pgrep', '-u', str(os.getuid()), '-f', 'libilos-app .*apps/' + x], stdout=subprocess.DEVNULL).returncode == 0))
abrir(espera=3); r = Raton()
def clic(x, y, e=1.5): r.ir(x, y); time.sleep(.05); r.boton(1); time.sleep(.05); r.boton(0); time.sleep(e)
foto('0-inicio'); clic(363, 730, 6); foto('1-camara'); igual(vivas(), ['camera'], 'cámara abierta')
clic(64, 728, 4); foto('2-foto'); igual(vivas(), ['camera', 'gallery'], 'galería abierta')
clic(34, 67, 3); foto('3-de-vuelta'); igual(vivas(), ['camera'], 'un solo Atrás cierra la foto'); nove('Calculadora')
# Otra vez, por si solo valía la primera.
clic(64, 728, 4); foto('4-foto'); clic(34, 67, 3); foto('5-de-vuelta'); igual(vivas(), ['camera'], 'segunda vuelta'); nove('Calculadora')
# Abierta desde Inicio, al cerrarla se vuelve a Inicio.
clic(202, 794, 2); toca('Galería', e=4); foto('6-galeria'); subprocess.run(['wtype', '-k', 'Escape']); time.sleep(3); foto('7-inicio'); igual(vivas(), ['camera'], 'galería cerrada'); ve('Calculadora')
l = [x for x in open(E + '/apps.log') if not any(k in x for k in ('INFO', 'WARN', 'XDG_', 'qt.'))]; print('  apps:', l[:6]); fin()
