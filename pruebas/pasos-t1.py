from comun import *
m(t(150,642),e=4); foto('1')
T=lambda x,y,**k: t(x,y,"teclado",**k)
m(T(23,31),T(62,31),T(370,31),e=.6); foto('2')
m(T(360,139),e=.5); foto('3')
m(T(23,193),e=.5); m(T(62,31),e=.5); foto('4')
nota('Reloj','Alarma de prueba','Hora de levantarse',"['default','Abrir','posponer','Posponer','parar','Detener']","{'desktop-entry':<'org.gnome.clocks'>}"); time.sleep(.8); foto('5')
m(t(196,30),e=4); foto('6')
