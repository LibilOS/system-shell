import QtQuick
import "."
Hoja {
    id: p
    titulo: "Wi-Fi"
    property var elegida: null
    onShChanged: if (sh && sh.red.wifi) nucleo.orden({ o: "buscar_wifi" })
    Connections { target: p.sh; function onConexionChanged() { if (p.sh.conexion.estado === "lista") { p.elegida = null; Teclado.cerrar() } } }
    readonly property bool ocupado: !!p.sh && p.sh.conexion.estado === "conectando"
    function unir(r) { nucleo.orden({ o: "conectar_wifi", ssid: r.ssid, clave: clave.valor, seguridad: r.seguridad }); clave.valor = ""; Teclado.cerrar() }
    Grupo { Fila { titulo: "Wi-Fi"; icono: Tema.trazo("wifi"); interruptor: true; valor: !!p.sh.red.wifi; onToque: { nucleo.orden({ o: "wifi", v: !p.sh.red.wifi }); otra.start() } } }
    Timer { id: otra; interval: 2500; onTriggered: if (p.sh.red.wifi) nucleo.orden({ o: "buscar_wifi" }) }
    Pieza { visible: !!p.elegida; width: parent.width; r: 26; height: cc.height + 32
        Column { id: cc; x: 16; y: 16; width: parent.width - 32; spacing: 12
            Texto { width: parent.width; text: p.elegida ? p.elegida.ssid : ""; t: 20; font.weight: Font.Bold }
            Campo { id: clave; visible: !!p.elegida && !!p.elegida.seguridad && !p.elegida.guardada; width: parent.width; pista: "Contraseña"; secreto: true; onAceptar: if (valor.length >= 8) p.unir(p.elegida) }
            Row { spacing: 10; width: parent.width
                Boton { width: (parent.width - 10) / 2; texto: p.elegida && p.elegida.guardada ? "Olvidar" : "Cancelar"; color: Tema.campo; tinta: Tema.texto; onToque: { if (p.elegida.guardada) nucleo.orden({ o: "olvidar_wifi", ssid: p.elegida.ssid }); clave.valor = ""; Teclado.cerrar(); p.elegida = null } }
                Boton { width: (parent.width - 10) / 2; texto: p.ocupado ? "Conectando" : "Conectar"; enabled: !p.ocupado && !!p.elegida && !p.elegida.activa && (!clave.visible || clave.valor.length >= 8); onToque: p.unir(p.elegida) } } } }
    Texto { width: parent.width; text: !p.sh.red.wifi ? "Enciende el Wi-Fi para ver las redes." : p.sh.buscandoRedes ? "Buscando redes" : p.sh.redes.length ? "Redes cercanas" : "No se encontraron redes."; t: 17; font.weight: Font.DemiBold }
    Grupo { visible: !!p.sh.red.wifi && p.sh.redes.length > 0
        Repeater { model: p.sh ? p.sh.redes : []; Fila { required property var modelData; titulo: modelData.ssid; detalle: modelData.activa ? "Conectada" : modelData.guardada ? "Guardada" : modelData.seguridad ? "Con contraseña" : "Abierta"; icono: Tema.trazo("wifi"); fin: modelData.fuerza + " %"; onToque: { clave.valor = ""; p.elegida = modelData } } } }
    Boton { visible: !!p.sh.red.wifi; width: parent.width; enabled: !p.sh.buscandoRedes; texto: "Buscar de nuevo"; color: Tema.campo; tinta: Tema.texto; onToque: nucleo.orden({ o: "buscar_wifi" }) }
}
