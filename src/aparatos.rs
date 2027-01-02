//! Aparatos Bluetooth para el panel. El trabajo lo hace la misma pieza que usa Ajustes.
use crate::{bus, emitir};
use libilos_kit::bt;
use serde_json::json;
use std::sync::atomic::{AtomicU32, Ordering};
use std::time::{Duration, Instant};

/// Mientras el panel enseña la lista: busca y la publica cuando cambia. No hace visible el teléfono.
pub fn ver(v: bool) -> Result<(), String> {
    static TURNO: AtomicU32 = AtomicU32::new(0);
    let yo = TURNO.fetch_add(1, Ordering::SeqCst) + 1;
    let sigue = || TURNO.load(Ordering::SeqCst) == yo;
    let (fin, mut previo, mut antes) = (Instant::now() + Duration::from_secs(300), None, serde_json::Value::Null);
    while v && sigue() && Instant::now() < fin {
        let mut e = bt::estado(&bus::sistema()?);
        let on = e["v"] == true;
        if on && previo.is_none() {
            crate::hilo("busca_bt", || {
                if let Err(x) = bt::buscar(true, false) {
                    eprintln!("libilos: buscar Bluetooth: {x}");
                }
            });
        }
        previo = if on { previo.or_else(|| Some(Instant::now())) } else { None };
        // La búsqueda tarda un momento en constar.
        if previo.is_some_and(|t: Instant| t.elapsed() < Duration::from_secs(3)) {
            e["buscando"] = json!(true);
        }
        if e != antes {
            emitir(json!({"t": "aparatos", "v": e}));
            antes = e;
        }
        std::thread::sleep(Duration::from_millis(1000));
    }
    // Si otra petición tomó el relevo, ella manda.
    if sigue() && bt::estado(&bus::sistema()?)["buscando"] == true {
        return bt::buscar(false, false);
    }
    Ok(())
}
/// Tras cambiar algo, el panel no espera a la siguiente vuelta.
pub fn usar(f: impl FnOnce() -> Result<(), String>) -> Result<(), String> {
    let r = f();
    crate::sistema::publicar();
    emitir(json!({"t": "aparatos", "v": bt::estado(&bus::sistema()?)}));
    r
}

#[cfg(test)]
mod pruebas {
    use std::ffi::{c_char, c_void, CStr};
    extern "C" fn sale(_: *mut c_void, t: *const c_char) {
        // Solo cuántos y de qué clase: los nombres son de la gente de alrededor.
        let v: serde_json::Value = serde_json::from_str(&unsafe { CStr::from_ptr(t) }.to_string_lossy()).unwrap();
        let l = v["v"]["lista"].as_array().or(v["v"].as_array()).cloned().unwrap_or_default();
        println!("{} buscando={} encendido={} total={} propios={} activos={}", v["t"], v["buscando"].as_bool().or(v["v"]["buscando"].as_bool()).unwrap_or(false), v["v"]["v"], l.len(), l.iter().filter(|x| x["vinculado"] == true || x["guardada"] == true).count(), l.iter().filter(|x| x["conectado"] == true || x["activa"] == true).count());
    }
    /// En el teléfono: `prueba --ignored --nocapture a_la_mano`. Solo mira; no conecta ni enciende nada.
    #[test]
    #[ignore]
    fn a_la_mano() {
        let _ = crate::SALIDA.set(crate::Salida { f: sale, ctx: 0 });
        libilos_kit::salida(crate::emitir);
        let b = std::thread::spawn(|| super::ver(true));
        let r = std::thread::spawn(|| crate::red::ver(true));
        std::thread::sleep(std::time::Duration::from_secs(14));
        println!("parar: {:?} {:?}", super::ver(false), crate::red::ver(false));
        println!("fin: {:?} {:?}", b.join().unwrap(), r.join().unwrap());
        let c = crate::bus::sistema().unwrap();
        println!("sigue buscando: {}", libilos_kit::bt::estado(&c)["buscando"]);
    }
}
