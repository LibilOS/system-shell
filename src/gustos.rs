//! Preferencias que necesitan un programa del sistema: luz cálida, sonido en un canal, avisos.
use crate::{ajustes, llamadas};
use serde_json::Value;
use std::{process::{Child, Command, Stdio}, sync::Mutex};

static LUZ: Mutex<Option<(String, Child)>> = Mutex::new(None);
static MONO: Mutex<Option<String>> = Mutex::new(None);

pub fn sonar(tono: &str, vol: f64, vibra: bool) {
    let p = std::env::var("LIBILOS_SONAR").unwrap_or("/usr/lib/libilos/libilos-sonar".into());
    if let Ok(mut h) = Command::new(p).args([tono, &vol.to_string(), if vibra { "vibra" } else { "" }]).stdout(Stdio::null()).stderr(Stdio::null()).spawn() {
        let _ = h.wait();
    }
}
fn salida() -> String {
    Command::new("pactl").arg("get-default-sink").output().map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string()).unwrap_or_default()
}
/// Qué hace el teléfono con un aviso: (suena, vibra).
pub fn modo(a: &Value, clase: &str) -> (bool, bool) {
    let vibra = a[format!("vibra{clase}")] != "no";
    match a["modoSonido"].as_str().unwrap_or("sonido") {
        "silencio" => (false, false),
        "vibrar" => (false, true),
        _ => (true, vibra),
    }
}
/// Sonido y vibración de una notificación.
pub fn avisar() {
    let a = ajustes::leer();
    let (suena, vibra) = modo(&a, "Aviso");
    let s = salida();
    // Durante una llamada, y mientras no haya salida normal, lo hace el servicio de voz.
    if llamadas::en_curso() || s.is_empty() || s == "auto_null" {
        if suena || vibra {
            llamadas::avisar(suena);
        }
    } else if suena || vibra {
        sonar(a["tonoAviso"].as_str().unwrap_or("gota"), if suena { a["volAviso"].as_f64().unwrap_or(80.0) } else { 0.0 }, vibra);
    }
}
/// Grados de color para una intensidad de 0 a 100: de luz de día a vela.
fn grados(i: f64) -> u32 {
    (6300.0 - i.clamp(0.0, 100.0) * 38.0).round() as u32
}
fn luz(a: &Value) {
    let t = grados(a["calidez"].as_f64().unwrap_or(50.0));
    // wlsunset pide que la luz de día sea mayor que la de noche.
    let args = match a["calida"].as_str() {
        Some("noche") => format!("-S 07:00 -s 20:00 -t {t} -T 6500 -d 900"),
        Some("si") => format!("-S 00:00 -s 00:01 -t {t} -T {} -d 1", t + 1),
        _ => String::new(),
    };
    let mut g = LUZ.lock().unwrap_or_else(|e| e.into_inner());
    if g.as_ref().map_or("", |x| &x.0) == args {
        return;
    }
    if let Some((_, mut h)) = g.take() {
        let _ = h.kill();
        let _ = h.wait();
    }
    if !args.is_empty() {
        *g = Command::new("wlsunset").args(args.split(' ')).stdout(Stdio::null()).stderr(Stdio::null()).spawn().ok().map(|h| (args, h));
    }
}
/// Une los dos canales en una salida intermedia.
fn mono(v: bool) {
    let mut g = MONO.lock().unwrap_or_else(|e| e.into_inner());
    if v && g.is_none() {
        let s = salida();
        if s.is_empty() || s == "auto_null" {
            return;
        }
        let n = Command::new("pactl").args(["load-module", "module-remap-sink", "sink_name=libilos_mono", &format!("master={s}"), "channels=1", "channel_map=mono"]).output().ok().filter(|o| o.status.success()).map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string());
        if n.is_some() {
            let _ = Command::new("pactl").args(["set-default-sink", "libilos_mono"]).status();
        }
        *g = n;
    } else if let (false, Some(n)) = (v, g.take()) {
        let _ = Command::new("pactl").args(["unload-module", &n]).status();
    }
}
pub fn aplicar() {
    let a = ajustes::leer();
    luz(&a);
    mono(a["mono"] == "si");
}
#[cfg(test)]
mod pruebas {
    use super::*;
    use serde_json::json;
    #[test]
    fn modos_de_sonido() {
        assert_eq!(modo(&json!({}), "Aviso"), (true, true));
        assert_eq!(modo(&json!({"vibraAviso": "no"}), "Aviso"), (true, false));
        assert_eq!(modo(&json!({"modoSonido": "vibrar", "vibraAviso": "no"}), "Aviso"), (false, true));
        assert_eq!(modo(&json!({"modoSonido": "silencio"}), "Aviso"), (false, false));
        assert_eq!((grados(0.0), grados(100.0)), (6300, 2500));
    }
}
