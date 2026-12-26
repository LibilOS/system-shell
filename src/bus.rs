//! Ayudas para hablar por D-Bus.
use std::collections::HashMap;
use std::sync::OnceLock;
use zbus::blocking::{Connection, Proxy};
use zbus::zvariant::{OwnedObjectPath, OwnedValue, Value};

pub type Props = HashMap<String, OwnedValue>;
pub type Objetos = HashMap<OwnedObjectPath, HashMap<String, Props>>;

/// Conexión compartida; si el bus no está, se vuelve a intentar en la próxima llamada.
fn una(celda: &'static OnceLock<Connection>, f: fn() -> zbus::Result<Connection>) -> Result<Connection, String> {
    if let Some(c) = celda.get() {
        return Ok(c.clone());
    }
    let c = f().map_err(|e| e.to_string())?;
    Ok(celda.get_or_init(|| c).clone())
}
pub fn sistema() -> Result<Connection, String> {
    static C: OnceLock<Connection> = OnceLock::new();
    una(&C, Connection::system)
}
pub fn sesion() -> Result<Connection, String> {
    static C: OnceLock<Connection> = OnceLock::new();
    una(&C, Connection::session)
}

pub fn proxy(c: &Connection, d: &str, p: &str, i: &str) -> Result<Proxy<'static>, String> {
    Proxy::new(c, d.to_string(), p.to_string(), i.to_string()).map_err(|e| e.to_string())
}

/// Lee las propiedades sin caché: el estado mostrado debe ser el actual.
pub fn props(c: &Connection, d: &str, p: &str, i: &str) -> Result<Props, String> {
    proxy(c, d, p, "org.freedesktop.DBus.Properties")?.call("GetAll", &(i,)).map_err(|e| e.to_string())
}
pub fn poner(c: &Connection, d: &str, p: &str, i: &str, n: &str, v: Value<'_>) -> Result<(), String> {
    proxy(c, d, p, "org.freedesktop.DBus.Properties")?.call("Set", &(i, n, v)).map_err(|e| e.to_string())
}
pub fn objetos(c: &Connection, d: &str, p: &str) -> Result<Objetos, String> {
    proxy(c, d, p, "org.freedesktop.DBus.ObjectManager")?.call("GetManagedObjects", &()).map_err(|e| e.to_string())
}

pub fn texto(p: &Props, k: &str) -> String {
    p.get(k).and_then(|v| v.downcast_ref::<&str>().ok().map(String::from)).unwrap_or_default()
}
pub fn si(p: &Props, k: &str) -> bool {
    p.get(k).and_then(|v| v.downcast_ref::<bool>().ok()).unwrap_or(false)
}
pub fn u32_(p: &Props, k: &str) -> u32 {
    p.get(k).and_then(|v| v.downcast_ref::<u32>().ok()).unwrap_or(0)
}
pub fn i32_(p: &Props, k: &str) -> i32 {
    p.get(k).and_then(|v| v.downcast_ref::<i32>().ok()).unwrap_or(0)
}
pub fn ruta(p: &Props, k: &str) -> String {
    p.get(k).and_then(|v| v.downcast_ref::<zbus::zvariant::ObjectPath>().ok().map(|x| x.to_string())).unwrap_or_default()
}

/// Convierte un error técnico en algo que se entienda.
pub fn explicar(e: &str) -> String {
    let m = e.to_lowercase();
    if m.contains("notauthorized") || m.contains("not authorized") || m.contains("accessdenied") || m.contains("permission") {
        "El sistema no permite este cambio.".into()
    } else if m.contains("serviceunknown") || m.contains("no such file") {
        "Esta función no está disponible en el equipo.".into()
    } else if m.starts_with("orden desconocida") || m.contains("org.freedesktop") || m.contains("os error") {
        "No se pudo completar. Inténtalo de nuevo.".into()
    } else {
        e.into()
    }
}
