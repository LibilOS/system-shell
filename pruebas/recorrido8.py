# Una app que abre otro programa mientras se ve Inicio: no se pone delante ni trae el teclado.
from ensayo import *
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'; abrir(espera=3)
R = '/trabajo/libilos/apps/'; e = dict(os.environ, LIBILOS_NUCLEO=OBJ + 'libilos-console-nucleo'); e.pop('LIBILOS_PRUEBA', None)
a = subprocess.Popen(['/obra/kit/libilos-app', R + 'console'], env=e, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(4); foto('1-inicio'); ve('Galería')
c = subprocess.run(['grim', '-g', '20,560 300x200', '-t', 'ppm', '-'], capture_output=True).stdout; claros = sum(1 for i in range(20, len(c) - 3, 300) if min(c[i:i + 3]) > 200) / (len(c) / 300)
print('  claros', round(claros, 2)); igual(claros < .3, True, 'sin teclado sobre Inicio'); a.kill(); fin()
