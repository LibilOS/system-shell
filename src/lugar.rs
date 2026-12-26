//! Permiso de ubicación. Sin esta pieza GeoClue no da la posición a nadie. El interruptor general vale para todas;
//! app por app, GeoClue solo pregunta por las aisladas (Flathub): las propias lo revisan en `libilos_kit::ubicacion`.
use crate::{ajustes, bus};
use std::sync::atomic::{AtomicU32, Ordering};
use std::sync::OnceLock;
use zbus::blocking::{connection::Builder, Connection};

const G: &str = "org.freedesktop.GeoClue2";
const RUTA: &str = "/org/freedesktop/GeoClue2/Agent";
/// El nombre debe estar en la lista de `50-libilos-ubicacion.conf`.
const NOMBRE: &str = "org.libilos.Shell";
const EXACTA: u32 = 8;
static CON: OnceLock<Connection> = OnceLock::new();
static DICHO: AtomicU32 = AtomicU32::new(0);

fn nivel() -> u32 {
    if ajustes::leer()["ubicacion"] == true { EXACTA } else { 0 }
}
fn permitida(app: &str) -> bool {
    let p = libilos_kit::leer_json(&libilos_kit::datos().join("permisos.json"));
    p[format!("{}.desktop", app.trim_end_matches(".desktop"))]["ubicacion"] == true
}
struct Agente;
#[zbus::interface(name = "org.freedesktop.GeoClue2.Agent")]
impl Agente {
    fn authorize_app(&self, app: &str, pide: u32) -> (bool, u32) {
        let si = nivel() > 0 && permitida(app);
        (si, if si { pide.min(EXACTA) } else { 0 })
    }
    #[zbus(property)]
    fn max_accuracy_level(&self) -> u32 {
        nivel()
    }
}
/// Avisa a GeoClue cuando la persona enciende o apaga la ubicación: al apagarla, corta a las apps que la estén usando.
pub fn revisar() {
    let (Some(c), n) = (CON.get(), nivel()) else { return };
    if DICHO.swap(n, Ordering::SeqCst) != n {
        if let Ok(i) = c.object_server().interface::<_, Agente>(RUTA) {
            let _ = zbus::block_on(i.get().max_accuracy_level_changed(i.signal_emitter()));
        }
    }
}
pub fn vigilar() {
    if let Err(e) = atender() {
        eprintln!("libilos: sin permiso de ubicación: {e}");
    }
}
fn atender() -> Result<(), Box<dyn std::error::Error>> {
    let c = Builder::system()?.serve_at(RUTA, Agente)?.build()?;
    DICHO.store(nivel(), Ordering::SeqCst);
    let c = CON.get_or_init(|| c);
    let bus_ = zbus::blocking::fdo::DBusProxy::new(c)?;
    // GeoClue se cierra cuando nadie lo usa: hay que presentarse cada vez que vuelve.
    let cambios = bus_.receive_name_owner_changed_with_args(&[(0, G)])?;
    if bus_.name_has_owner(G.try_into()?)? {
        presentar(c);
    }
    for x in cambios {
        if x.args().is_ok_and(|a| a.new_owner().is_some()) {
            presentar(c);
        }
    }
    Ok(())
}
fn presentar(c: &Connection) {
    let r = bus::proxy(c, G, "/org/freedesktop/GeoClue2/Manager", "org.freedesktop.GeoClue2.Manager").and_then(|m| m.call::<_, _, ()>("AddAgent", &(NOMBRE,)).map_err(|e| e.to_string()));
    if let Err(e) = r {
        eprintln!("libilos: el servicio de ubicación no aceptó a LibilOS: {e}");
    }
}
