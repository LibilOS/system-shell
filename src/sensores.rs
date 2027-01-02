//! Brillo y giro automáticos, y pantalla apagada junto a la oreja. Los sensores los ofrece libilos-sensores.
use crate::{ajustes, bus, clave, emitir, llamadas, pantalla, sistema};
use serde_json::json;
use std::{process::{Command, Stdio}, sync::{atomic::{AtomicBool, Ordering}, Mutex}, thread::sleep, time::{Duration, Instant}};
use zbus::blocking::Connection;

const S: &str = "net.hadess.SensorProxy";
const R: &str = "/net/hadess/SensorProxy";
static APP: AtomicBool = AtomicBool::new(false);
static LUZ: Mutex<Option<f64>> = Mutex::new(None);
static MANO: Mutex<Option<Instant>> = Mutex::new(None);

/// Brillo cómodo para cada luz: la vista responde de forma logarítmica.
fn curva(lux: f64) -> f64 {
    const P: [(f64, f64); 7] = [(0.0, 6.0), (1.0, 12.0), (2.0, 28.0), (2.7, 45.0), (3.3, 65.0), (4.0, 90.0), (4.5, 100.0)];
    let x = lux.max(1.0).log10().min(4.5);
    P.windows(2).find(|w| x <= w[1].0).map_or(100.0, |w| w[0].1 + (w[1].1 - w[0].1) * (x - w[0].0) / (w[1].0 - w[0].0))
}
/// Mientras se mueve el control, el brillo automático espera.
pub fn a_mano() {
    *MANO.lock().unwrap_or_else(|e| e.into_inner()) = Some(Instant::now());
}
/// Quien mueve el control enseña cuánto prefiere: se recuerda la diferencia.
pub fn recuerda(v: f64) {
    if ajustes::leer()["brilloAuto"] != "si" {
        return;
    }
    if let Some(l) = *LUZ.lock().unwrap_or_else(|e| e.into_inner()) {
        let _ = ajustes::poner(&json!({"brilloAjuste": (v - curva(l)).round().clamp(-60.0, 60.0)}));
    }
}
static TAPADA: AtomicBool = AtomicBool::new(false);
/// Dentro del bolsillo o boca abajo.
pub fn tapada() -> bool {
    TAPADA.load(Ordering::Relaxed)
}
pub fn en_app(v: bool) {
    APP.store(v, Ordering::Relaxed);
}
pub fn hay_giro() -> bool {
    bus::sistema().and_then(|c| bus::props(&c, S, R, S)).is_ok_and(|p| bus::si(&p, "HasAccelerometer"))
}
fn pedir(c: &Connection, que: &str, si: bool) {
    let _ = bus::proxy(c, S, R, S).and_then(|p| p.call::<_, _, ()>(format!("{}{que}", if si { "Claim" } else { "Release" }), &()).map_err(|e| e.to_string()));
}
fn girar(a: &str) {
    let l = Command::new("wlr-randr").output().map(|o| String::from_utf8_lossy(&o.stdout).into_owned()).unwrap_or_default();
    if let Some(n) = l.lines().find(|x| !x.starts_with(' ')).and_then(|x| x.split_whitespace().next()) {
        let _ = Command::new("wlr-randr").args(["--output", n, "--transform", a]).stderr(Stdio::null()).status();
    }
}
pub fn vigilar() {
    let (mut luz, mut mov, mut puesto, mut suave, mut quieto) = (false, false, "normal", f64::NAN, ("normal", 0));
    loop {
        sleep(Duration::from_millis(700));
        let a = ajustes::leer();
        let ve = pantalla::encendida();
        let (q_luz, q_mov) = (ve && a["brilloAuto"] == "si", ve && a["girar"] == true && a["iniciado"] == "si" && APP.load(Ordering::Relaxed) && !clave::cerrado());
        if !q_mov && puesto != "normal" {
            girar("normal");
            puesto = "normal";
        }
        if !(q_luz || q_mov || luz || mov) {
            continue;
        }
        let Ok(c) = bus::sistema() else { continue };
        // Los sensores solo se encienden mientras sirven de algo.
        if q_luz != luz {
            pedir(&c, "Light", q_luz);
            (luz, suave) = (q_luz, f64::NAN);
        }
        if q_mov != mov {
            pedir(&c, "Accelerometer", q_mov);
            mov = q_mov;
        }
        let Ok(p) = bus::props(&c, S, R, S) else {
            // El servicio se reinició: hay que volver a pedir.
            (luz, mov) = (false, false);
            continue;
        };
        if q_luz && bus::si(&p, "HasAmbientLight") {
            if let Some(l) = p.get("LightLevel").and_then(|v| v.downcast_ref::<f64>().ok()) {
                *LUZ.lock().unwrap_or_else(|e| e.into_inner()) = Some(l);
                let meta = (curva(l) + a["brilloAjuste"].as_f64().unwrap_or(0.0)).clamp(3.0, if a["ahorro"] == true { 45.0 } else { 100.0 });
                suave = if suave.is_nan() { meta } else { suave * 0.6 + meta * 0.4 };
                let reciente = MANO.lock().unwrap_or_else(|e| e.into_inner()).is_some_and(|t| t.elapsed() < Duration::from_secs(4));
                let ya = sistema::leer_brillo();
                // Cambios pequeños no se aplican: la pantalla no debe parpadear.
                if !reciente && (suave - ya).abs() > (ya * 0.08).max(2.0) {
                    let _ = sistema::brillo(ya + (suave - ya) * 0.5);
                }
            }
        }
        if q_mov {
            let o = match bus::texto(&p, "AccelerometerOrientation").as_str() { "normal" => "normal", "left-up" => "90", "right-up" => "270", "bottom-up" => "normal", _ => quieto.0 };
            quieto = if o == quieto.0 { (o, quieto.1 + 1) } else { (o, 0) };
            // Dos lecturas iguales antes de girar, para no marear al caminar.
            if quieto.1 >= 1 && o != puesto {
                girar(o);
                puesto = o;
                emitir(json!({"t": "giro", "v": o}));
            }
        }
    }
}
/// Solo en llamada por el auricular, y solo cuando pasa de lejos a cerca: si alguien la enciende con el botón, se queda encendida.
pub fn vigilar_oreja() {
    let (mut pedido, mut antes) = (false, false);
    loop {
        let oreja = llamadas::en_oreja();
        sleep(Duration::from_millis(if pedido && oreja { 250 } else { 1000 }));
        let q = oreja || pantalla::mira_bolsillo();
        if !q && !pedido {
            continue;
        }
        let Ok(c) = bus::sistema() else { continue };
        if q != pedido {
            pedir(&c, "Proximity", q);
        }
        let p = if q { bus::props(&c, S, R, S) } else { Ok(Default::default()) };
        // Sin servicio se enciende la pantalla y se vuelve a pedir.
        pedido = q && p.is_ok();
        let ya = p.is_ok_and(|p| bus::si(&p, "HasProximity") && bus::si(&p, "ProximityNear"));
        if !oreja && TAPADA.swap(ya, Ordering::Relaxed) != ya {
            pantalla::revisar_siempre();
        }
        let ya = ya && oreja;
        if ya != antes {
            pantalla::oreja(ya);
            antes = ya;
        }
    }
}
#[cfg(test)]
mod pruebas {
    #[test]
    fn la_curva_siempre_sube() {
        let v: Vec<f64> = [0.0, 1.0, 10.0, 100.0, 500.0, 2000.0, 10000.0, 1e6].map(super::curva).to_vec();
        assert!(v.windows(2).all(|w| w[0] <= w[1]) && v[0] == 6.0 && v[7] == 100.0, "{v:?}");
    }
}
