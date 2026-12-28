//! Al conectar el teléfono a una computadora, ofrece pasar archivos. No enciende nada por su cuenta.
use crate::{apps, aviso, avisos, clave, pantalla};
use std::{fs, path::PathBuf, sync::atomic::{AtomicU32, Ordering}, thread::sleep, time::Duration};
static NOTA: AtomicU32 = AtomicU32::new(0);
fn dir(p: &str) -> PathBuf {
    PathBuf::from(std::env::var("LIBILOS_USB").unwrap_or("/".into())).join(p)
}
/// Una computadora, no un cargador: hay alguien en el conector y ya habló con el teléfono.
fn computadora() -> bool {
    let l = |p: &str| fs::read_dir(dir(p)).into_iter().flatten().flatten().map(|x| x.path()).collect::<Vec<_>>();
    l("sys/class/typec").iter().any(|p| p.to_string_lossy().ends_with("-partner")) && l("sys/class/udc").iter().any(|p| fs::read_to_string(p.join("state")).is_ok_and(|t| t.trim() == "configured"))
}
pub fn vigilar() {
    if !dir("sys/class/udc").exists() {
        return;
    }
    // Una vez por conexión. Encender «Pasar archivos» corta el USB un momento: por eso cuenta varias vueltas sin cable.
    let (mut dicho, mut sin) = (false, 0);
    loop {
        sleep(Duration::from_secs(2));
        if computadora() {
            sin = 0;
            if !dicho && pantalla::encendida() && !clave::cerrado() {
                dicho = true;
                if !dir("run/libilos-usb/estado").exists() {
                    let id = avisos::propio(NOTA.load(Ordering::Relaxed), "USB", "Conectado a una computadora", "Puedes pasar archivos por el cable.", &[("archivos", "Pasar archivos")]);
                    NOTA.store(id, Ordering::Relaxed);
                }
            }
        } else {
            sin += 1;
            if sin == 4 {
                dicho = false;
                avisos::quitar(NOTA.swap(0, Ordering::Relaxed));
            }
        }
    }
}
pub fn usar(id: u32, accion: &str) {
    if NOTA.compare_exchange(id, 0, Ordering::Relaxed, Ordering::Relaxed).is_ok() && accion == "archivos" {
        if let Err(e) = apps::abrir_en("org.libilos.Ajustes.desktop", "usb") {
            aviso(&e);
        }
    }
}
