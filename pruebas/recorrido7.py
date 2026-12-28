# Primer encendido con el compositor propio: la bienvenida no se puede abandonar y al terminarla no vuelve. Con COMPOSITOR=propio.
from ensayo import *
os.environ['LIBILOS_NUEVO'] = '1'; sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'
def vivas(): return subprocess.run(['pgrep', '-u', str(os.getuid()), '-f', 'libilos-app .*apps/settings bienvenida'], capture_output=True, text=True).stdout.split()
def una(q):
    igual(len(vivas()), 1, q)
abrir(espera=6); foto('1-saludo'); una('abre la bienvenida'); r = Raton()
def lleva(a, b, e=1.2):
    r.ir(*a); time.sleep(.05); r.boton(1)
    for i in range(1, 9): r.ir(a[0] + (b[0]-a[0])*i/8, a[1] + (b[1]-a[1])*i/8); time.sleep(.016)
    r.boton(0); time.sleep(e)
lleva((202, 803), (202, 600)); foto('2-tras-inicio'); una('Inicio no la quita'); nove('Calculadora')
r.ir(202, 803); r.boton(1); time.sleep(.8); r.boton(0); time.sleep(1); foto('3-tras-recientes'); una('Recientes no la quita')
lleva((202, 8), (202, 400)); r.ir(202, 8); r.boton(1); time.sleep(.05); r.boton(0); time.sleep(1); foto('4-tras-panel'); nove('Linterna')
subprocess.run(['kill', '-9', *vivas()]); time.sleep(7); foto('5-tras-fallo'); una('vuelve si falla')
# Terminarla: Ajustes guarda y se cierra; no debe volver a salir.
C = os.path.expanduser('~/.config/libilos/shell.json'); a = json.load(open(C)); a['iniciado'] = 'si'; open(C + '.t', 'w').write(json.dumps(a)); subprocess.run(['kill', *vivas()]); time.sleep(.3); os.rename(C + '.t', C)
time.sleep(5); foto('6-inicio'); igual(len(vivas()), 0, 'no vuelve'); ve('Calculadora'); lleva((202, 8), (202, 400)); foto('7-libre'); fin()
