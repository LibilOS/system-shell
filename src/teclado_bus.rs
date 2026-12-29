//! Cliente D-Bus hacia el servicio independiente del teclado (`org.libilos.Teclado`).
use crate::{bus, emitir};
use serde_json::json;
use std::thread::sleep;
use std::time::Duration;

const SERVICIO: (&str, &str) = ("org.libilos.Teclado", "/org/libilos/Teclado");

fn publicar(activo: bool, visible: bool) {
    emitir(json!({"t": "teclado_estado", "activo": activo, "visible": visible}));
}

pub fn vigilar() {
    loop {
        let r = || -> Result<(), String> {
            let c = bus::sesion()?;
            let p = bus::proxy(&c, SERVICIO.0, SERVICIO.1, SERVICIO.0)?;
            let s = p.receive_signal("EstadoCambiado").map_err(|e| e.to_string())?;
            if let Ok(pr) = bus::props(&c, SERVICIO.0, SERVICIO.1, SERVICIO.0) {
                publicar(bus::si(&pr, "Activo"), bus::si(&pr, "Visible"));
            }
            for m in s {
                if let Ok((activo, visible)) = m.body().deserialize::<(bool, bool)>() {
                    publicar(activo, visible);
                }
            }
            Ok(())
        };
        let _ = r();
        publicar(false, false);
        sleep(Duration::from_secs(2));
    }
}

fn llamar<B: serde::Serialize + zbus::zvariant::DynamicType>(metodo: &str, args: &B) -> Result<(), String> {
    let Ok(c) = bus::sesion() else { return Ok(()) };
    let Ok(p) = bus::proxy(&c, SERVICIO.0, SERVICIO.1, SERVICIO.0) else { return Ok(()) };
    let _ = p.call::<_, _, ()>(metodo, args);
    Ok(())
}

pub fn mostrar() -> Result<(), String> {
    llamar("Mostrar", &())
}
pub fn ocultar() -> Result<(), String> {
    llamar("Ocultar", &())
}
pub fn fijar_bloqueo(v: bool) -> Result<(), String> {
    llamar("FijarBloqueo", &(v,))
}
pub fn fijar_suprimido(v: bool) -> Result<(), String> {
    llamar("FijarSuprimido", &(v,))
}
pub fn olvidar_palabras() -> Result<(), String> {
    llamar("OlvidarPalabras", &())
}
