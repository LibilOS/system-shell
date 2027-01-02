//! Botones físicos y encendido de la pantalla, cuando LibilOS es la única interfaz del equipo.
use crate::{clave, emitir, hilo, llamadas, sistema};
use serde_json::json;
use std::fs::{self, File};
use std::io::Read;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::Mutex;
use std::time::{Duration, Instant};
use wayland_client::globals::{registry_queue_init, GlobalListContents};
use wayland_client::protocol::{wl_output::WlOutput, wl_registry::WlRegistry};
use wayland_client::{delegate_noop, Connection, Dispatch, QueueHandle};
use wayland_protocols_wlr::output_power_management::v1::client::{
    zwlr_output_power_manager_v1::ZwlrOutputPowerManagerV1 as Gestor,
    zwlr_output_power_v1::{self as energia, Mode, ZwlrOutputPowerV1 as Energia},
};

static ENCENDIDA: AtomicBool = AtomicBool::new(true);
/// Segundos sin tocar nada antes de apagar la pantalla, si no se eligió otro tiempo. Cero es nunca.
const REPOSO: u64 = 120;
static ELEGIDO: AtomicU64 = AtomicU64::new(REPOSO);
fn ventana() -> bool {
    std::env::var_os("LIBILOS_VENTANA").is_some()
}
pub fn fijar_reposo() {
    let a = crate::ajustes::leer();
    let r = a["reposo"].as_u64().unwrap_or(REPOSO);
    let r = if r == 0 || ventana() { u64::MAX } else { r.clamp(15, 3600) };
    ELEGIDO.store(if a["ahorro"] == true && !ventana() { r.min(30) } else { r }, Ordering::Relaxed);
    if PLAZO.load(Ordering::Relaxed) != VISTAZO {
        PLAZO.store(ELEGIDO.load(Ordering::Relaxed), Ordering::Relaxed);
    }
}
/// Lo mismo, cuando la encendió un aviso y nadie la ha tocado.
const VISTAZO: u64 = 10;
static PLAZO: AtomicU64 = AtomicU64::new(REPOSO);
static ULTIMO: AtomicU64 = AtomicU64::new(0);

fn ahora() -> u64 {
    static INICIO: std::sync::OnceLock<Instant> = std::sync::OnceLock::new();
    INICIO.get_or_init(Instant::now).elapsed().as_secs()
}
fn uso() {
    ULTIMO.store(ahora(), Ordering::Relaxed);
    PLAZO.store(ELEGIDO.load(Ordering::Relaxed), Ordering::Relaxed);
}

struct E {
    fallo: bool,
}
impl Dispatch<WlRegistry, GlobalListContents> for E {
    fn event(_: &mut Self, _: &WlRegistry, _: wayland_client::protocol::wl_registry::Event, _: &GlobalListContents, _: &Connection, _: &QueueHandle<Self>) {}
}
impl Dispatch<Energia, ()> for E {
    fn event(e: &mut Self, _: &Energia, ev: energia::Event, _: &(), _: &Connection, _: &QueueHandle<Self>) {
        if let energia::Event::Failed = ev {
            e.fallo = true;
        }
    }
}
delegate_noop!(E: Gestor);
delegate_noop!(E: ignore WlOutput);

fn poner(v: bool) -> Result<(), Box<dyn std::error::Error>> {
    let c = Connection::connect_to_env()?;
    let (globales, mut cola) = registry_queue_init::<E>(&c)?;
    let q = cola.handle();
    let g: Gestor = globales.bind(&q, 1..=1, ())?;
    let salida: WlOutput = globales.bind(&q, 1..=1, ())?;
    let p = g.get_output_power(&salida, &q, ());
    p.set_mode(if v { Mode::On } else { Mode::Off });
    let mut e = E { fallo: false };
    cola.roundtrip(&mut e)?;
    p.destroy();
    c.flush()?;
    if e.fallo { Err("el compositor no cambió la pantalla".into()) } else { Ok(()) }
}

/// La apagó la oreja durante una llamada; al separarla vuelve.
static OREJA: AtomicBool = AtomicBool::new(false);
pub fn encender(v: bool) -> Result<(), String> {
    OREJA.store(false, Ordering::Relaxed);
    cambiar(v, true)
}
/// En una llamada, la pantalla se apaga al acercarla a la oreja. No bloquea: al separarla se sigue donde estaba.
pub fn oreja(cerca: bool) {
    if ventana() {
        return;
    }
    if cerca && ENCENDIDA.load(Ordering::Relaxed) {
        OREJA.store(true, Ordering::Relaxed);
        if cambiar(false, false).is_err() {
            OREJA.store(false, Ordering::Relaxed);
        }
    } else if !cerca && OREJA.swap(false, Ordering::Relaxed) {
        let _ = cambiar(true, false);
    }
}
/// Pantalla siempre activa: «apagada» para todo, pero con la hora a la vista y el brillo al mínimo.
static TENUE: AtomicBool = AtomicBool::new(false);
static BRILLO: Mutex<f64> = Mutex::new(50.0);
/// Nunca con ahorro, con poca batería ni dentro del bolsillo.
fn toca_siempre(a: &serde_json::Value, bateria: &serde_json::Value, tapada: bool) -> bool {
    let con = bateria["carga"] == true;
    let quiere = match a["siempre"].as_str() { Some("si") => true, Some("carga") => con, _ => false };
    quiere && a["ahorro"] != true && !tapada && (con || bateria["nivel"].as_f64().unwrap_or(100.0) > 15.0)
}
fn siempre() -> bool {
    cfg!(not(test)) && !ventana() && { let a = crate::ajustes::leer(); ["si", "carga"].iter().any(|x| a["siempre"] == *x) && toca_siempre(&a, &sistema::bateria(), crate::sensores::tapada()) }
}
/// Hay que saber si está en el bolsillo: solo con esta opción puesta y la pantalla apagada.
pub fn mira_bolsillo() -> bool {
    !encendida() && !ventana() && { let a = crate::ajustes::leer(); ["si", "carga"].iter().any(|x| a["siempre"] == *x) }
}
pub fn tenue() -> bool {
    TENUE.load(Ordering::Relaxed)
}
fn atenuar(v: bool) {
    if v {
        *BRILLO.lock().unwrap_or_else(|e| e.into_inner()) = sistema::leer_brillo();
    }
    TENUE.store(v, Ordering::Relaxed);
    let _ = if v { sistema::brillo_minimo() } else { sistema::brillo(*BRILLO.lock().unwrap_or_else(|e| e.into_inner())) };
}
/// Con la pantalla apagada: la hora aparece al conectar el cargador y se va al guardarlo o al bajar la batería.
pub fn revisar_siempre() {
    let _t = TURNO.lock().unwrap_or_else(|e| e.into_inner());
    if ENCENDIDA.load(Ordering::Relaxed) || OREJA.load(Ordering::Relaxed) || llamadas::en_curso() {
        return;
    }
    let (ya, q) = (tenue(), siempre());
    if ya == q {
        return;
    }
    if q {
        atenuar(true);
        emitir(json!({"t": "pantalla", "v": false, "siempre": true}));
        if poner(true).is_err() {
            TENUE.store(false, Ordering::Relaxed);
        }
    } else if poner(false).is_ok() {
        // El brillo vuelve a su valor ya apagada: al encender no hay destello.
        atenuar(false);
        emitir(json!({"t": "pantalla", "v": false}));
    }
}
static TURNO: Mutex<()> = Mutex::new(());
fn cambiar(v: bool, bloquea: bool) -> Result<(), String> {
    let _t = TURNO.lock().unwrap_or_else(|e| e.into_inner());
    if ENCENDIDA.load(Ordering::Relaxed) == v {
        return Ok(());
    }
    // En la ventana de la Mac no hay botón para volver a encenderla: solo se bloquea.
    if !v && ventana() {
        clave::cerrar();
        return Ok(());
    }
    // La interfaz tapa los toques antes de apagar y los devuelve después de encender.
    if !v {
        // Apagar bloquea, y antes: al volver nunca se ve lo que había.
        if bloquea {
            clave::cerrar();
        }
        let s = bloquea && siempre();
        emitir(json!({"t": "pantalla", "v": false, "siempre": s}));
        if s {
            uso();
            ENCENDIDA.store(false, Ordering::Relaxed);
            // Primero se pinta lo negro y luego baja el brillo.
            std::thread::sleep(Duration::from_millis(120));
            atenuar(true);
            return Ok(());
        }
    }
    uso();
    let era = v && tenue();
    let r = if era { Ok(()) } else { poner(v) };
    if r.is_ok() {
        ENCENDIDA.store(v, Ordering::Relaxed);
    }
    emitir(json!({"t": "pantalla", "v": ENCENDIDA.load(Ordering::Relaxed)}));
    if era {
        atenuar(false);
    }
    r.map_err(|e| {
        eprintln!("libilos: pantalla: {e}");
        "No se pudo cambiar la pantalla.".into()
    })
}

/// Enciende la pantalla para que se vea un aviso. Sigue bloqueada y se apaga pronto si nadie la toca.
pub fn despertar() {
    if std::env::var_os("LIBILOS_BOTONES").is_some() && !ENCENDIDA.load(Ordering::Relaxed) && encender(true).is_ok() {
        PLAZO.store(VISTAZO, Ordering::Relaxed);
    }
}

/// Lee solo los botones y la pantalla táctil del equipo, nunca un teclado conectado.
pub fn vigilar_botones() {
    let Some(b) = std::env::var_os("LIBILOS_BOTONES") else { return };
    // En los ensayos, los botones son tuberías con nombre.
    for r in b.to_string_lossy().split(':').filter(|r| r.starts_with('/')).map(String::from) {
        hilo("botones", move || drop(leer(&r)));
    }
    // Si la Shell se cerró con la hora a la vista, el brillo quedó en el mínimo.
    if sistema::leer_brillo() < 1.5 {
        let _ = sistema::brillo(40.0);
    }
    hilo("reposo", reposo);
    let Ok(d) = fs::read_dir("/sys/class/input") else { return };
    for x in d.flatten() {
        let n = x.file_name().to_string_lossy().into_owned();
        let nombre = fs::read_to_string(x.path().join("device/name")).unwrap_or_default().to_lowercase();
        if n.starts_with("event") && nombre.contains("touchscreen") {
            let n = n.clone();
            hilo("tactil", move || {
                // Solo cuándo hubo un toque; no se mira dónde.
                let mut b = [0u8; 24 * 64];
                if let Ok(mut f) = File::open(format!("/dev/input/{n}")) {
                    while f.read(&mut b).is_ok_and(|k| k > 0) {
                        uso();
                    }
                }
            });
        }
        if n.starts_with("event") && ["pwrkey", "resin", "gpio-keys"].iter().any(|k| nombre.contains(k)) {
            hilo("botones", move || {
                if let Err(e) = leer(&format!("/dev/input/{n}")) {
                    eprintln!("libilos: botones {n}: {e}");
                }
            });
        }
    }
}

pub fn encendida() -> bool {
    ENCENDIDA.load(Ordering::Relaxed)
}
/// Una app pidió no apagar la pantalla: un video, un mapa con ruta, una transmisión.
fn en_uso() -> bool {
    let d = "org.freedesktop.login1";
    crate::bus::sistema().and_then(|c| crate::bus::props(&c, d, "/org/freedesktop/login1", "org.freedesktop.login1.Manager")).is_ok_and(|p| crate::bus::texto(&p, "BlockInhibited").split(':').any(|x| x == "idle"))
}
fn reposo() {
    uso();
    loop {
        std::thread::sleep(Duration::from_secs(5));
        if llamadas::en_curso() || (!clave::cerrado() && ENCENDIDA.load(Ordering::Relaxed) && en_uso()) {
            uso();
        }
        if ENCENDIDA.load(Ordering::Relaxed) && ahora().saturating_sub(ULTIMO.load(Ordering::Relaxed)) >= PLAZO.load(Ordering::Relaxed) {
            let _ = encender(false);
        }
        if !ENCENDIDA.load(Ordering::Relaxed) {
            revisar_siempre();
        }
    }
}

static ENCENDIDO: AtomicBool = AtomicBool::new(false);
static BAJAR: AtomicBool = AtomicBool::new(false);
static ANULA: AtomicBool = AtomicBool::new(false);
/// Cuántas veces se pulsaron los dos botones juntos.
static JUNTOS: AtomicU64 = AtomicU64::new(0);
/// Bajar volumen espera un instante: si llega también Encendido, era una captura.
const ESPERA: Duration = Duration::from_millis(150);
fn bajar_volumen() {
    if ENCENDIDO.load(Ordering::Relaxed) {
        return;
    }
    let antes = JUNTOS.load(Ordering::Relaxed);
    hilo("volumen", move || {
        std::thread::sleep(ESPERA);
        if JUNTOS.load(Ordering::Relaxed) == antes {
            sistema::volumen_paso(-5);
        }
    });
}
/// Encendido y bajar volumen a la vez guardan la pantalla. Bloqueado, no.
fn captura() {
    JUNTOS.fetch_add(1, Ordering::Relaxed);
    if !clave::cerrado() && ENCENDIDA.load(Ordering::Relaxed) {
        hilo("captura", || {
            if let Err(e) = crate::equipo::capturar() {
                crate::aviso(&e);
            }
        });
    }
}
/// Mantener el botón este tiempo abre el menú de apagado. A los 5 s systemd apaga, aunque la Shell no responda.
const LARGA: Duration = Duration::from_millis(700);
static PULSACION: AtomicU64 = AtomicU64::new(0);
fn menu_apagado(cual: u64) {
    std::thread::sleep(LARGA);
    // Sigue siendo la misma pulsación, y no era para capturar la pantalla.
    if ENCENDIDO.load(Ordering::Relaxed) && PULSACION.load(Ordering::Relaxed) == cual && !ANULA.load(Ordering::Relaxed) && !BAJAR.load(Ordering::Relaxed) {
        ANULA.store(true, Ordering::Relaxed);
        let _ = encender(true);
        emitir(json!({"t": "energia"}));
    }
}
fn leer(ruta: &str) -> std::io::Result<()> {
    let mut f = File::open(ruta)?;
    let mut desde: Option<Instant> = None;
    let mut gastado: Option<u16> = None;
    // struct input_event de 64 bits: hora (16), tipo (2), código (2), valor (4).
    let mut b = [0u8; 24];
    loop {
        f.read_exact(&mut b)?;
        uso();
        let tipo = u16::from_ne_bytes([b[16], b[17]]);
        let codigo = u16::from_ne_bytes([b[18], b[19]]);
        let valor = i32::from_ne_bytes([b[20], b[21], b[22], b[23]]);
        // Mientras timbra, el primer toque de cualquier botón solo calla el timbre.
        if tipo == 1 && valor == 1 && [114, 115, 116].contains(&codigo) && llamadas::callar_timbre() {
            gastado = Some(codigo);
        }
        // Mantenerlo pulsado o soltarlo tampoco hace nada más.
        if tipo == 1 && gastado == Some(codigo) {
            if valor == 0 {
                gastado = None;
            }
            continue;
        }
        // Los dos botones llegan por aparatos distintos: lo pulsado se comparte entre hilos.
        if tipo == 1 && codigo == 114 {
            BAJAR.store(valor > 0, Ordering::Relaxed);
        }
        if tipo == 1 && codigo == 116 && valor == 0 {
            ENCENDIDO.store(false, Ordering::Relaxed);
            if ANULA.swap(false, Ordering::Relaxed) {
                desde = None;
            }
        }
        match (tipo, codigo, valor) {
            (1, 116, 1) => {
                ENCENDIDO.store(true, Ordering::Relaxed);
                desde = Some(Instant::now());
                if BAJAR.load(Ordering::Relaxed) {
                    desde = None;
                    captura();
                } else {
                    let cual = PULSACION.fetch_add(1, Ordering::Relaxed) + 1;
                    hilo("energia", move || menu_apagado(cual));
                }
            }
            (1, 116, 0) if desde.take().is_some_and(|t| t.elapsed() < LARGA) => {
                let _ = encender(!ENCENDIDA.load(Ordering::Relaxed));
            }
            (1, 114, 1) if ENCENDIDO.load(Ordering::Relaxed) => {
                ANULA.store(true, Ordering::Relaxed);
                captura();
            }
            (1, 115, 1 | 2) => sistema::volumen_paso(5),
            (1, 114, 1 | 2) => bajar_volumen(),
            _ => {}
        }
    }
}

#[cfg(test)]
mod pruebas {
    use super::*;
    use std::io::Write;

    #[test]
    fn cuando_se_queda_la_hora() {
        let b = |e: &str, n: f64| json!({"carga": e == "Charging", "nivel": n});
        let q = |s: &str, x: &serde_json::Value, t| toca_siempre(&json!({"siempre": s}), x, t);
        assert!(q("si", &b("Discharging", 50.0), false) && !q("si", &b("Discharging", 12.0), false) && !q("si", &b("Discharging", 50.0), true));
        assert!(q("carga", &b("Charging", 5.0), false) && !q("carga", &b("Discharging", 90.0), false) && !q("no", &b("Charging", 90.0), false));
        assert!(!toca_siempre(&json!({"siempre": "si", "ahorro": true}), &b("Charging", 90.0), false));
    }
    /// Un botón simulado con una tubería: lo mismo que lee del equipo.
    #[test]
    fn mantener_encendido_abre_el_menu_y_soltar_no_apaga() {
        let ruta = std::env::temp_dir().join(format!("libilos-boton-{}", std::process::id()));
        let r = ruta.to_string_lossy().into_owned();
        assert!(std::process::Command::new("mkfifo").arg(&r).status().unwrap().success());
        let q = r.clone();
        std::thread::spawn(move || leer(&q));
        let mut f = fs::OpenOptions::new().write(true).open(&r).unwrap();
        let mut boton = |codigo: u16, valor: i32| {
            let mut b = [0u8; 24];
            b[16..18].copy_from_slice(&1u16.to_ne_bytes());
            b[18..20].copy_from_slice(&codigo.to_ne_bytes());
            b[20..24].copy_from_slice(&valor.to_ne_bytes());
            f.write_all(&b).unwrap();
        };
        let espera = |ms| std::thread::sleep(Duration::from_millis(ms));
        // Corta: el menú no llega a abrirse, ni aunque se pulse otra vez enseguida.
        boton(116, 1);
        espera(200);
        boton(116, 0);
        espera(200);
        boton(116, 1);
        espera(400);
        assert!(!ANULA.load(Ordering::Relaxed), "la primera pulsación no cuenta para la segunda");
        espera(500);
        assert!(ANULA.load(Ordering::Relaxed), "larga: menú abierto");
        boton(116, 0);
        espera(100);
        assert!(!ANULA.load(Ordering::Relaxed) && !ENCENDIDO.load(Ordering::Relaxed));
        // Con bajar volumen es una captura, no el menú.
        let antes = PULSACION.load(Ordering::Relaxed);
        boton(114, 1);
        espera(50);
        boton(116, 1);
        espera(900);
        assert_eq!(PULSACION.load(Ordering::Relaxed), antes);
        assert_eq!(JUNTOS.load(Ordering::Relaxed), 1);
        boton(116, 0);
        boton(114, 0);
        let _ = fs::remove_file(ruta);
    }
}
