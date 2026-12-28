# Memorias USB con el UDisks de verdad y una memoria simulada; lo corre memorias.sh, que la conecta y la quita a pedido.
from ensayo import *
import glob
M = '/tmp/mem'; sistema(); os.environ['DBUS_SYSTEM_BUS_ADDRESS'] = 'unix:path=/tmp/mem/bus'; os.environ['USER'] = 'libil'
def pon(que, e=0):
    open(M + '/orden.n', 'w').write(que); os.rename(M + '/orden.n', M + '/orden')
    for _ in range(100):
        if not os.path.exists(M + '/orden'): break
        time.sleep(.1)
    time.sleep(e)
def montadas(): return [l.split()[1].replace('\\040', ' ') for l in open('/proc/self/mounts') if ' /media/' in l]
def espera(f, s=9):
    for _ in range(int(s * 5)):
        if f(): return True
        time.sleep(.2)
    return False
# 1. Bloqueado no se monta nada; al desbloquear, sí.
s = socket.socket(socket.AF_UNIX); s.connect(E + '/clave/zocalo'); s.sendall((json.dumps(dict(o='poner', tipo='pin', clave='', nueva='246810')) + '\n').encode()); s.makefile().readline(); s.close()
abrir(espera=4); pon('fat', 4); igual(montadas(), [], 'bloqueado no se monta'); nove('Lista para usar'); foto('1-bloqueado')
arrastra((200, 700), (200, 300)); time.sleep(.4); [toca(c, e=.15) for c in '246810']; time.sleep(.5); toca('Entrar') if 'Entrar' in textos() else None; igual(espera(montadas), True, 'se monta al desbloquear'); ve('VIAJE 2026', 'Abrir', 'Expulsar', espera=6); foto('2-aviso')
o = [l for l in open('/proc/self/mounts') if ' /media/' in l][0]; igual(all(x in o for x in ('nosuid', 'nodev', 'noexec')), True, 'sin ejecutar programas'); d = montadas()[0]
igual(open(d + '/año.txt').read(), 'hola\n', 'lee acentos'); open(d + '/nuevo.txt', 'w').write('x' * 3000000)
# 2. Se abre en Archivos desde el aviso.
toca('Abrir'); time.sleep(6); foto('3-archivos'); igual(bool(subprocess.run(['pgrep', '-f', 'apps/files.*VIAJE'], capture_output=True).stdout), True, 'Abrir lleva a la memoria'); subprocess.run(['pkill', '-f', 'apps/files.*VIAJE']); time.sleep(1)
# 3. Quitarla de golpe avisa.
pon('nada'); ve('sin expulsarla', espera=6); foto('4-tiron'); igual(espera(lambda: not montadas()), True, 'no queda montada'); time.sleep(4)
# 4. exFAT, expulsada desde el aviso; al quitarla no regaña.
pon('exfat'); ve('CAMARA', 'Expulsar', espera=9); d = montadas()[0]; open(d + '/foto.bin', 'wb').write(b'y' * 5000000); toca('Expulsar'); ve('Ya puedes retirar la memoria', espera=9); foto('5-expulsada'); igual(montadas(), [], 'expulsada'); time.sleep(3)
pon('nada', 4); nove('sin expulsarla')
# 5. NTFS con una partición de arranque que no debe salir.
pon('ntfs'); ve('RESPALDO', espera=9); time.sleep(.5); igual(len(montadas()), 1, 'la de arranque no se monta'); open(montadas()[0] + '/n.txt', 'w').write('ntfs'); f = open(montadas()[0] + '/n.txt')
toca('Expulsar'); ve('en uso', espera=9); ve('La memoria sigue en uso'); foto('6-en-uso'); f.close(); time.sleep(1); toca('Expulsar'); ve('Ya puedes retirar', espera=9); igual(montadas(), [], 'al segundo intento'); pon('nada', 3)
# 6. Lo que no se puede leer se dice.
pon('basura'); ve('no se puede abrir', espera=9); foto('7-sin-formato'); igual(montadas(), [], 'nada montado'); pon('nada', 3); nove('no se puede abrir')
fin()
