# Al conectar una computadora sale un aviso, una vez por conexión; un cargador no lo provoca y el botón abre Ajustes en «Cable USB».
from ensayo import *
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'; S = E + '/sis'; os.environ['LIBILOS_USB'] = S; P = S + '/sys/class/typec/port0-partner'
[os.makedirs(S + x) for x in ('/sys/class/udc/a', '/sys/class/typec/port0', '/run/libilos-usb')]
def estado(v): open(S + '/sys/class/udc/a/state', 'w').write(v + '\n')
estado('configured'); abrir(espera=4); time.sleep(2); nove('Conectado a una computadora')
estado('default'); os.makedirs(P); time.sleep(3); nove('Conectado a una computadora')
estado('configured'); time.sleep(3); ve('Conectado a una computadora', 'Pasar archivos'); foto('1-aviso')
# Un corte breve, como el de encender el servicio, no lo repite.
estado('not attached'); time.sleep(3); estado('configured'); time.sleep(3); igual(sum('Conectado a una computadora' in t for t in textos()) <= 1, True, 'uno solo')
os.rmdir(P); time.sleep(10); nove('Conectado a una computadora'); os.makedirs(P); time.sleep(3); toca('Pasar archivos'); time.sleep(5); foto('2-ajustes')
igual(bool(subprocess.run(['pgrep', '-f', 'apps/settings.* usb$'], capture_output=True).stdout), True, 'abre Ajustes en su página'); fin()
