# Primer encendido: saluda una vez y nunca más.
from ensayo import *
os.environ['LIBILOS_NUEVO'] = '1'; sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'; abrir(espera=6); foto('1-saludo')
igual('org.libilos.Ajustes' in subprocess.run(['swaymsg', '-t', 'get_tree'], capture_output=True, text=True, env=dict(os.environ, SWAYSOCK=__import__('glob').glob(os.environ['XDG_RUNTIME_DIR'] + '/sway-ipc*')[0])).stdout, True, 'abre la bienvenida'); fin()
