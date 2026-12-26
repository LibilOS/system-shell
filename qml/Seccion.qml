import QtQuick
import "."
Hoja {
    id: p
    titulo: sh ? sh.seccion : ""
    readonly property string s: titulo
    readonly property var bat: sh && sh.estado.bateria || ({})
    Grupo { visible: p.s === "Datos móviles"
        Fila { titulo: "Datos móviles"; icono: Tema.trazo("datos"); interruptor: true; valor: !!p.sh.red.datos; onToque: nucleo.orden({ o: "datos", v: !p.sh.red.datos }) }
        Fila { titulo: "Operador"; fin: p.sh.modem.operador || "Sin señal" } Fila { titulo: "Red"; fin: p.sh.modem.tec || "Ninguna" } Fila { titulo: "Señal"; fin: (p.sh.modem.senal || 0) + " %" } }
    Grupo { visible: p.s === "Bluetooth"; Fila { titulo: "Bluetooth"; icono: Tema.trazo("bt"); interruptor: true; valor: !!p.sh.red.bt; onToque: nucleo.orden({ o: "bt", v: !p.sh.red.bt }) } }
    Texto { visible: p.s === "Bluetooth"; width: parent.width; t: 16; color: Tema.suave; text: "Vincular dispositivos llegará en otra versión." }
    Deslizador { visible: p.s === "Pantalla"; width: parent.width; nombre: "Brillo"; icono: Tema.trazo("Pantalla"); valor: p.sh.estado.brillo || 0; onCambio: v => nucleo.orden({ o: "brillo", v: v }) }
    Deslizador { visible: p.s === "Sonido"; width: parent.width; nombre: "Volumen"; icono: Tema.trazo("Sonido y vibración"); valor: Math.max(0, p.sh.estado.volumen || 0); onCambio: v => nucleo.orden({ o: "volumen", v: v }) }
    Grupo { visible: p.s === "Sonido"; Fila { titulo: "No molestar"; detalle: "Las notificaciones llegan sin mostrarse encima"; icono: Tema.trazo("nm"); interruptor: true; valor: p.sh.noMolestar; onToque: p.sh.noMolestar = !p.sh.noMolestar } }
    Grupo { visible: p.s === "Batería"; Fila { titulo: "Carga"; fin: p.bat.nivel >= 0 ? p.bat.nivel + " %" : "Desconocida" } Fila { titulo: "Estado"; fin: !p.bat.conocido ? "Sin dato" : p.bat.carga ? "Cargando" : "En uso" } }
    Texto { visible: p.s === "Batería" && !p.bat.conocido; width: parent.width; t: 16; color: Tema.suave; text: "El controlador de este teléfono todavía no informa si está cargando." }
    readonly property bool seg: s === "Bloqueo y seguridad"
    readonly property bool propio: seg && nucleo.base === "debian"
    readonly property string tc: sh ? sh.candadoTipo : ""
    Texto { visible: p.seg; width: parent.width; t: 18; text: nucleo.base !== "debian" ? "En esta demo, el bloqueo y su clave son los del sistema de pruebas." : p.tc ? "Se pide al encender el teléfono, al apagar la pantalla y tras dos minutos sin usarlo. Puedes contestar llamadas sin desbloquear." : "El teléfono no tiene bloqueo: cualquiera que lo tome puede usarlo. Elige un PIN o una contraseña." }
    Grupo { visible: p.propio && p.tc
        Fila { titulo: "Bloqueo"; fin: p.tc === "pin" ? "PIN" : "Contraseña"; icono: Tema.trazo("Bloqueo y seguridad") }
        Fila { titulo: p.tc === "pin" ? "Cambiar el PIN" : "Cambiar la contraseña"; flecha: true; onToque: p.sh.ponerClave(p.tc) }
        Fila { titulo: p.tc === "pin" ? "Usar contraseña" : "Usar PIN"; detalle: "Sustituye al actual"; flecha: true; onToque: p.sh.ponerClave(p.tc === "pin" ? "clave" : "pin") }
        Fila { titulo: "Quitar el bloqueo"; flecha: true; onToque: p.sh.ponerClave(p.tc, true) } }
    Boton { visible: p.propio && p.tc; width: parent.width; texto: "Bloquear ahora"; onToque: nucleo.orden({ o: "bloquear" }) }
    Boton { visible: p.propio && !p.tc; width: parent.width; texto: "Crear un PIN"; onToque: p.sh.ponerClave("pin") }
    Boton { visible: p.propio && !p.tc; width: parent.width; texto: "Usar contraseña"; color: Tema.campo; tinta: Tema.texto; onToque: p.sh.ponerClave("clave") }
    Texto { visible: p.propio; width: parent.width; t: 16; color: Tema.suave; text: "El bloqueo protege la pantalla. Los datos guardados todavía no están cifrados." }
    Boton { visible: p.s === "Bloqueo y seguridad" && nucleo.base !== "debian"; width: parent.width; texto: "Bloquear ahora"; onToque: nucleo.orden({ o: "bloquear" }) }
    Grupo { visible: p.s === "Sistema"; Fila { titulo: "LibilOS"; fin: "Demo 0.1" } Fila { titulo: "Equipo"; fin: "Redmi Note 9 Pro" } Fila { titulo: nucleo.base === "debian" ? "Base" : "Base de pruebas"; fin: nucleo.base === "debian" ? "Debian 13" : "Nura" } }
    Texto { visible: p.s === "Sistema" && nucleo.base !== "debian"; width: parent.width; t: 16; color: Tema.suave; text: "Al salir verás la interfaz del sistema de pruebas. Para volver, abre LibilOS desde sus apps." }
    Boton { visible: p.s === "Sistema" && nucleo.base !== "debian"; width: parent.width; texto: "Salir de la demo"; color: Tema.campo; tinta: Tema.texto; onToque: nucleo.orden({ o: "salir" }) }
    Boton { visible: p.s === "Sistema" && nucleo.base === "debian"; width: parent.width; texto: "Reiniciar"; color: Tema.campo; tinta: Tema.texto; onToque: nucleo.orden({ o: "reiniciar" }) }
    Boton { visible: p.s === "Sistema" && nucleo.base === "debian"; width: parent.width; texto: "Apagar"; color: Tema.campo; tinta: Tema.texto; onToque: nucleo.orden({ o: "apagar" }) }
}
