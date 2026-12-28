//! Notificaciones. En Debian las recibe LibilOS; en el banco de pruebas solo se leen. No se guardan.
use crate::emitir;
use serde_json::json;
use std::collections::{BTreeMap, HashMap};
use std::sync::atomic::{AtomicU32, Ordering};
use std::sync::{Mutex, OnceLock};
use zbus::blocking::{connection::Builder, Connection, MessageIterator};
use zbus::message::{Header, Type};
use zbus::zvariant::OwnedValue;

const NOMBRE: &str = "org.freedesktop.Notifications";
const RUTA: &str = "/org/freedesktop/Notifications";
/// Quién envió cada notificación abierta y si sigue tras usarla.
static ABIERTAS: Mutex<BTreeMap<u32, (String, bool)>> = Mutex::new(BTreeMap::new());
static SIGUIENTE: AtomicU32 = AtomicU32::new(1);
static CON: OnceLock<Connection> = OnceLock::new();

/// Texto sin formato y de largo razonable: lo que escribe una app no decide cómo se ve la Shell.
fn limpio(t: &str, max: usize) -> String {
    let mut r = String::new();
    let mut s = t;
    while let Some(i) = s.find('<') {
        r.push_str(&s[..i]);
        s = &s[i..];
        let n = s[1..].trim_start_matches('/');
        let marca = n.split(|c: char| !c.is_ascii_alphabetic()).next().unwrap_or_default().to_ascii_lowercase();
        match s.find('>') {
            Some(f) if ["b", "i", "u", "a", "img", "br"].contains(&marca.as_str()) => {
                if marca == "br" {
                    r.push('\n');
                }
                s = &s[f + 1..];
            }
            _ => {
                r.push('<');
                s = &s[1..];
            }
        }
    }
    r.push_str(s);
    let r = r.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&apos;", "'").replace("&amp;", "&");
    r.trim().chars().filter(|c| *c == '\n' || !c.is_control()).take(max).collect()
}
fn mas(k: &str, h: &HashMap<String, OwnedValue>) -> bool {
    h.get(k).and_then(|v| v.downcast_ref::<bool>().ok()).unwrap_or(false)
}

struct Avisos;
#[zbus::interface(name = "org.freedesktop.Notifications")]
impl Avisos {
    fn get_capabilities(&self) -> Vec<&'static str> {
        vec!["body", "actions", "persistence"]
    }
    fn get_server_information(&self) -> (&'static str, &'static str, &'static str, &'static str) {
        ("LibilOS", "LibilOS", env!("CARGO_PKG_VERSION"), "1.2")
    }
    #[allow(clippy::too_many_arguments)]
    fn notify(&self, #[zbus(header)] h: Header<'_>, app_name: &str, replaces_id: u32, _app_icon: &str, summary: &str, body: &str, actions: Vec<&str>, hints: HashMap<String, OwnedValue>, _expire_timeout: i32) -> u32 {
        let id = if replaces_id > 0 { replaces_id } else { SIGUIENTE.fetch_add(1, Ordering::Relaxed).max(1) };
        let quien = h.sender().map(|s| s.to_string()).unwrap_or_default();
        {
            let mut a = ABIERTAS.lock().unwrap_or_else(|e| e.into_inner());
            a.insert(id, (quien, mas("resident", &hints)));
            while a.len() > 200 {
                a.pop_first();
            }
        }
        let escritorio = hints.get("desktop-entry").and_then(|v| v.downcast_ref::<&str>().ok()).unwrap_or_default();
        let urgencia = hints.get("urgency").and_then(|v| v.downcast_ref::<u8>().ok()).unwrap_or(1);
        let acciones: Vec<_> = actions.chunks_exact(2).take(6).map(|p| json!({"k": p[0], "n": limpio(p[1], 40)})).collect();
        emitir(json!({"t": "notificacion", "id": id, "app": limpio(app_name, 60), "escritorio": escritorio, "titulo": limpio(summary, 160), "texto": limpio(body, 600), "acciones": acciones, "urgencia": urgencia, "pasajera": mas("transient", &hints)}));
        id
    }
    fn close_notification(&self, id: u32) {
        cerrar(id, 3);
    }
}
/// Aviso de la propia Shell. Sin remitente: sus botones los atienden `nfc`, `usb` y `memorias`.
pub fn propio(antes: u32, app: &str, titulo: &str, texto: &str, botones: &[(&str, &str)]) -> u32 {
    let mut a = ABIERTAS.lock().unwrap_or_else(|e| e.into_inner());
    let id = if a.get(&antes).is_some_and(|x| x.0.is_empty()) { antes } else { SIGUIENTE.fetch_add(1, Ordering::Relaxed).max(1) };
    a.insert(id, (String::new(), false));
    drop(a);
    let acciones: Vec<_> = botones.iter().map(|b| json!({"k": b.0, "n": b.1})).collect();
    // `directa`: la persona acaba de pedirlo al acercar la etiqueta, así que se ve también en No molestar. Sin botones no se queda.
    emitir(json!({"t": "notificacion", "id": id, "app": app, "escritorio": "", "titulo": titulo.chars().take(160).collect::<String>(), "texto": texto, "acciones": acciones, "urgencia": 1, "pasajera": botones.is_empty(), "directa": true}));
    id
}
fn senal(quien: &str, n: &str, cuerpo: &(impl serde::Serialize + zbus::zvariant::DynamicType)) {
    if let Some(c) = CON.get().filter(|_| !quien.is_empty()) {
        let _ = c.emit_signal(Some(quien), RUTA, NOMBRE, n, cuerpo);
    }
}
/// Motivo: 2, la quitó la persona; 3, la cerró la app.
fn cerrar(id: u32, motivo: u32) {
    let q = ABIERTAS.lock().unwrap_or_else(|e| e.into_inner()).remove(&id);
    if let Some((q, _)) = q {
        senal(&q, "NotificationClosed", &(id, motivo));
        emitir(json!({"t": "notificacion_fin", "id": id}));
    }
}
/// Retira un aviso propio que ya no viene al caso.
pub fn quitar(id: u32) {
    cerrar(id, 3);
}
/// La persona tocó la notificación, uno de sus botones o la quitó.
pub fn usar(id: u32, accion: &str) {
    let q = ABIERTAS.lock().unwrap_or_else(|e| e.into_inner()).get(&id).cloned();
    let Some((q, sigue)) = q else { return };
    if q.is_empty() {
        cerrar(id, 2);
        crate::usb::usar(id, accion);
        crate::memorias::usar(id, accion);
        return crate::nfc::usar(id, accion);
    }
    if !accion.is_empty() {
        // Si quien avisó ya no está, abre su app la Shell.
        let viva = CON.get().and_then(|c| c.call_method(Some("org.freedesktop.DBus"), "/org/freedesktop/DBus", Some("org.freedesktop.DBus"), "NameHasOwner", &(q.as_str(),)).ok()).and_then(|m| m.body().deserialize::<bool>().ok()).unwrap_or(false);
        if !viva {
            emitir(json!({"t": "nota_sola"}));
        }
        senal(&q, "ActionInvoked", &(id, accion));
    }
    if accion.is_empty() || !sigue {
        cerrar(id, 2);
    }
}

pub fn vigilar() {
    let r = if crate::clave::propio() { recibir() } else { seguir() };
    if let Err(e) = r {
        eprintln!("libilos: sin notificaciones: {e}");
    }
}
fn recibir() -> Result<(), Box<dyn std::error::Error>> {
    let c = Builder::session()?.serve_at(RUTA, Avisos)?.name(NOMBRE)?.build()?;
    let _ = CON.set(c);
    Ok(())
}
fn seguir() -> Result<(), Box<dyn std::error::Error>> {
    let c = Builder::session()?.build()?;
    let reglas = vec!["type='method_call',interface='org.freedesktop.Notifications',member='Notify'"];
    c.call_method(Some("org.freedesktop.DBus"), "/org/freedesktop/DBus", Some("org.freedesktop.DBus.Monitoring"), "BecomeMonitor", &(reglas, 0u32))?;
    for m in MessageIterator::from(c) {
        let m = m?;
        let h = m.header();
        if m.message_type() != Type::MethodCall || h.member().map(|x| x.as_str()) != Some("Notify") {
            continue;
        }
        let cuerpo = m.body();
        let Ok(s) = cuerpo.deserialize::<zbus::zvariant::Structure>() else { continue };
        let t = |i: usize| s.fields().get(i).and_then(|v| v.downcast_ref::<&str>().ok()).unwrap_or_default().to_string();
        let (app, titulo, texto) = (t(0), limpio(&t(3), 160), limpio(&t(4), 600));
        if !titulo.is_empty() || !texto.is_empty() {
            emitir(json!({"t": "notificacion", "id": 0, "app": app, "titulo": titulo, "texto": texto, "acciones": [], "urgencia": 1}));
        }
    }
    Ok(())
}

#[cfg(test)]
mod pruebas {
    use super::limpio;
    #[test]
    fn texto_limpio() {
        assert_eq!(limpio("<b>Hola</b> <img src=\"http://x/y\"/>Ana", 99), "Hola Ana");
        assert_eq!(limpio("3 < 5 y 7 > 2 &amp; ya", 99), "3 < 5 y 7 > 2 & ya");
        assert_eq!(limpio("a<br>b<script>", 99), "a\nb<script>");
        assert_eq!(limpio("&amp;lt;", 99), "&lt;");
        assert_eq!(limpio("ñandú <", 3), "ñan");
        assert_eq!(limpio("\u{1b}[31mx", 99), "[31mx");
    }
}
