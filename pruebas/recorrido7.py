# Primer encendido: saluda una vez y nunca más.
from ensayo import *
os.environ['LIBILOS_NUEVO'] = '1'; sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'; abrir(espera=6); foto('1-saludo')
# La lista de ventanas del compositor la publica la propia Shell; aquí basta con ver el proceso.
l = subprocess.run(["pgrep", "-af", "libilos-app"], capture_output=True, text=True).stdout; print("  ", l); igual("bienvenida" in l, True, "abre la bienvenida"); fin()
