//! Brillo, volumen y linterna mientras se arrastra su barra.
//! Cada uno tiene su hilo: aplica solo lo último que se pidió, y lee el estado del equipo una vez, al terminar.
use crate::{bus, sensores, sistema};
use std::sync::{Condvar, Mutex, OnceLock};
use std::time::{Duration, Instant};

pub struct Barra {
    quiere: Mutex<Option<f64>>,
    hay: Condvar,
    hilo: OnceLock<()>,
}
impl Barra {
    const fn nueva() -> Self {
        Self { quiere: Mutex::new(None), hay: Condvar::new(), hilo: OnceLock::new() }
    }
    fn deja(&self, v: f64) {
        *self.quiere.lock().unwrap_or_else(|e| e.into_inner()) = Some(v);
        self.hay.notify_one();
    }
    /// Lo último pedido, esperando como mucho `t`.
    fn toma(&self, t: Duration) -> Option<f64> {
        let g = self.quiere.lock().unwrap_or_else(|e| e.into_inner());
        self.hay.wait_timeout_while(g, t, |x| x.is_none()).unwrap_or_else(|e| e.into_inner()).0.take()
    }
}
static BRILLO: Barra = Barra::nueva();
static VOLUMEN: Barra = Barra::nueva();
static LINTERNA: Barra = Barra::nueva();

/// Un arrastre completo: desde `v` hasta que pasa `quieto` sin pedir nada. Devuelve dónde quedó.
/// Con `desde`, llega a cada valor en pasos cortos, para que no se noten escalones.
fn arrastre(b: &Barra, mut v: f64, desde: Option<f64>, quieto: Duration, mut pon: impl FnMut(f64) -> Result<(), String>) -> Result<f64, String> {
    let (mut va, mut ult) = (desde.unwrap_or(v), Instant::now());
    let mut puesto = None;
    loop {
        va = if desde.is_none() || (v - va).abs() < 0.2 { v } else { va + (v - va) * 0.4 };
        if puesto != Some(va) {
            pon(va)?;
            puesto = Some(va);
        }
        let espera = if va != v { Duration::from_millis(12) } else { quieto.saturating_sub(ult.elapsed()) };
        match b.toma(espera) {
            Some(n) => (v, ult) = (n, Instant::now()),
            None if va == v && ult.elapsed() >= quieto => return Ok(v),
            None => {}
        }
    }
}
fn atiende(b: &'static Barra, nombre: &'static str, desde: fn() -> Option<f64>, pon: fn(f64, bool) -> Result<(), String>, fin: fn(f64)) {
    b.hilo.get_or_init(|| {
        crate::hilo(nombre, move || loop {
            let Some(v) = b.toma(Duration::from_secs(3600)) else { continue };
            let mut primera = true;
            match arrastre(b, v, desde(), Duration::from_millis(300), |x| pon(x, std::mem::take(&mut primera))) {
                Ok(v) => fin(v),
                Err(e) => {
                    eprintln!("libilos: {nombre}: {e}");
                    crate::aviso(&bus::explicar(&e));
                }
            }
            sistema::publicar();
        });
    });
}

pub fn brillo(v: f64) {
    sensores::a_mano();
    atiende(&BRILLO, "brillo", || Some(sistema::leer_brillo()), |x, _| sistema::brillo(x), sensores::recuerda);
    BRILLO.deja(v.clamp(3.0, 100.0));
}
pub fn volumen(v: f64) {
    atiende(&VOLUMEN, "volumen", || None, |x, primera| if primera { sistema::volumen(x) } else { sistema::sube_volumen(x) }, |_| {});
    VOLUMEN.deja(v.clamp(0.0, 100.0));
}
pub fn linterna(v: f64) {
    atiende(&LINTERNA, "fuerza", || None, |x, _| sistema::prueba_linterna(x), |x| {
        let _ = sistema::fuerza_linterna(x);
    });
    LINTERNA.deja(v.clamp(1.0, 100.0));
}

#[cfg(test)]
mod pruebas {
    use super::*;
    #[test]
    fn solo_lo_ultimo_y_sin_atrasos() {
        static B: Barra = Barra::nueva();
        // Cien pedidos en medio segundo contra un control que tarda 50 ms en cada uno.
        let h = std::thread::spawn(|| (1..=100).for_each(|i| {
            B.deja(i as f64);
            std::thread::sleep(Duration::from_millis(5));
        }));
        let (t, mut puestos) = (Instant::now(), vec![]);
        let v = arrastre(&B, 0.0, None, Duration::from_millis(200), |x| {
            puestos.push(x);
            std::thread::sleep(Duration::from_millis(50));
            Ok(())
        }).unwrap();
        h.join().unwrap();
        assert_eq!((v, puestos.last()), (100.0, Some(&100.0)));
        assert!(puestos.len() < 20 && puestos.windows(2).all(|w| w[0] < w[1]), "{puestos:?}");
        assert!(t.elapsed() < Duration::from_millis(1500), "{:?}", t.elapsed());
    }
    #[test]
    fn el_brillo_llega_sin_escalones() {
        static B: Barra = Barra::nueva();
        let mut p = vec![];
        let v = arrastre(&B, 60.0, Some(20.0), Duration::from_millis(50), |x| { p.push(x); Ok(()) }).unwrap();
        assert!(v == 60.0 && p.len() > 6 && p[0] < 37.0 && p.last() == Some(&60.0), "{p:?}");
    }
    /// En el teléfono: `prueba --ignored --nocapture barras_de_verdad`. Mueve brillo y volumen un segundo y los deja como estaban.
    #[test]
    #[ignore]
    fn barras_de_verdad() {
        let mide = |n: &str, antes: f64, hz: u64, pide: fn(f64), lee: fn() -> f64| {
            let (t, mut vistos) = (Instant::now(), vec![]);
            for i in 0..hz {
                let k = i as f64 / hz as f64;
                pide(antes + (40.0 - antes) * (k * std::f64::consts::PI).sin());
                std::thread::sleep(Duration::from_millis(1000 / hz));
                vistos.push((lee() * 10.0).round() as i64);
            }
            pide(antes);
            let fin = Instant::now();
            while (lee() - antes).abs() > 1.0 && fin.elapsed() < Duration::from_secs(3) {
                std::thread::sleep(Duration::from_millis(5));
            }
            let salto = vistos.windows(2).map(|w| (w[1] - w[0]).abs()).max().unwrap_or(0);
            vistos.dedup();
            println!("{n}: {} valores distintos, salto mayor {:.1} %, asentado {} ms después de soltar, total {} ms", vistos.len(), salto as f64 / 10.0, fin.elapsed().as_millis(), t.elapsed().as_millis());
            std::thread::sleep(Duration::from_millis(700));
            println!("{n}: antes {antes:.1}, después {:.1}", lee());
        };
        mide("brillo", sistema::leer_brillo(), 60, brillo, sistema::leer_brillo);
        mide("volumen", sistema::leer_volumen().0 as f64, 22, volumen, || sistema::leer_volumen().0 as f64);
    }
}
