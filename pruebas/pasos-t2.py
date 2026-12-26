from comun import *
T=lambda x,y,**k: t(x,y,"teclado",**k)
m(t(150,642),e=3.5); foto('1')                       # Calculadora: sin teclado, con botón
m(t(360,9,"abajo"),e=.7); m(T(23,85,ms=16,fin=600),e=.4); foto('2')   # sacar teclado y variantes de la a
nota('Otra app','Segundo aviso','Un texto algo largo para ver dos líneas y que se corte bien al final de la tarjeta sin tapar nada')
nota('Reloj','Alarma de prueba','Hora de levantarse',"['default','Abrir','posponer','Posponer','parar','Detener']","{'desktop-entry':<'org.gnome.clocks'>}"); time.sleep(.7); foto('3')
m(t(196,16,"arriba"),e=.8); foto('4')                 # panel con los dos avisos
m({"w":"principal","p":[[60,700],[120,700],[200,700],[290,700],[330,700]],"ms":30},e=.6); foto('5')
m(t(196,860),e=.6)                                    # cerrar panel
nota('Reloj','Otra alarma','Toca para abrir',"['default','Abrir']","{'desktop-entry':<'org.gnome.clocks'>}"); time.sleep(.6)
m(t(196,60),e=4); foto('6')
