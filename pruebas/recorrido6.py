# Sugerencias, aprendizaje y portapapeles del teclado.
from ensayo import *
sistema(); os.environ['LIBILOS_SIN_BLOQUEO'] = '1'; abrir(espera=2.5)
arrastra((200, 560), (200, 300)); toca('Apps, contactos y ajustes'); teclas('calcu'); time.sleep(.6); foto('1-sugiere'); ve('calculadora'); punto(67, 505); time.sleep(.6); ve('calculadora |'); foto('2-elegida')
subprocess.run(['wl-copy', '--type', 'text/plain', 'Nos vemos en la plaza']); time.sleep(1.5); punto(24, 505); time.sleep(.5); ve('Nos vemos en la plaza'); foto('3-lista'); toca('Nos vemos en la plaza'); time.sleep(.5); ve('calculadora Nos vemos'); foto('4-pegado')
punto(24, 505); toca('Borrar lo copiado'); time.sleep(.6); foto('5-borrado'); nove('Borrar lo copiado')
P = os.path.expanduser('~/.local/share/libilos/palabras.json'); igual(json.load(open(P)), {'calculadora': 1}, 'aprende'); fin()
