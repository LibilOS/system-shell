//! Funciones del panel que no son de red ni de sonido: modo avión, ahorro, capturas y grabación.
use crate::{ajustes, emitir, pantalla, red, sensores, sistema};
use serde_json::{json, Value};
use std::{fs, path::PathBuf, process::{Child, Command, Stdio}, sync::Mutex, thread::sleep, time::Duration};

static GRABA: Mutex<Option<(Child, PathBuf)>> = Mutex::new(None);

fn hay(p: &str) -> bool {
    std::env::var("PATH").unwrap_or_default().split(':').any(|d| std::path::Path::new(d).join(p).exists())
}
pub fn estado() -> Value {
    let a = ajustes::leer();
    json!({"avion": !a["avion"].is_null(), "ahorro": a["ahorro"] == true, "ubicacion": a["ubicacion"] == true, "nfc": a["nfc"] == true,
        "grabando": GRABA.lock().unwrap_or_else(|e| e.into_inner()).is_some(),
        "girar": a["girar"] == true,
        "puede": {"girar": sensores::hay_giro(), "grabar": hay("wf-recorder"), "captura": hay("grim"), "nfc": crate::nfc::hay()}})
}
/// Apaga las tres radios y recuerda cuáles estaban encendidas para devolverlas.
pub fn avion(v: bool) -> Result<(), String> {
    let e = red::estado();
    if v {
        ajustes::poner(&json!({"avion": {"wifi": e["wifi"], "bt": e["bt"], "datos": e["datos"]}}))?;
        let _ = red::wifi(false);
        let _ = red::bluetooth(false);
        return red::antena(false);
    }
    let a = ajustes::leer()["avion"].take();
    ajustes::poner(&json!({"avion": null}))?;
    let r = red::antena(true);
    if a["wifi"] == true {
        let _ = red::wifi(true);
    }
    if a["bt"] == true {
        let _ = red::bluetooth(true);
    }
    r
}
pub fn ahorro(v: bool) -> Result<(), String> {
    ajustes::poner(&json!({"ahorro": v}))?;
    pantalla::fijar_reposo();
    if v && sistema::leer_brillo() > 35.0 {
        sistema::brillo(35.0)?;
    }
    Ok(())
}
pub fn ubicacion(v: bool) -> Result<(), String> {
    ajustes::poner(&json!({"ubicacion": v}))
}

fn nuevo(clase: &str, defecto: &str, sub: &str, nombre: &str, ext: &str) -> Result<PathBuf, String> {
    let d = libilos_kit::carpeta(clase, defecto).join(sub);
    fs::create_dir_all(&d).map_err(|e| e.to_string())?;
    Ok(d.join(format!("{nombre} {}.{ext}", libilos_kit::jiff::Zoned::now().strftime("%Y-%m-%d %H.%M.%S"))))
}
pub fn capturar() -> Result<(), String> {
    static TURNO: Mutex<()> = Mutex::new(());
    let Ok(_t) = TURNO.try_lock() else { return Ok(()) };
    // El aviso de la captura anterior no debe salir en esta.
    emitir(json!({"t": "despeja"}));
    sleep(Duration::from_millis(160));
    let f = nuevo("PICTURES", "Imágenes", "Capturas", "Captura", "png")?;
    let ok = Command::new("grim").arg(&f).stderr(Stdio::null()).status().is_ok_and(|s| s.success());
    if !ok {
        let _ = fs::remove_file(&f);
        return Err("No se pudo guardar la captura.".into());
    }
    // Pudo bloquearse mientras se guardaba.
    if crate::clave::cerrado() {
        let _ = fs::remove_file(&f);
        return Ok(());
    }
    std::thread::spawn(libilos_kit::vibra::toque);
    guardada(f);
    Ok(())
}
/// Lo último que se guardó: es lo único que el aviso puede borrar.
static ULTIMA: Mutex<Option<PathBuf>> = Mutex::new(None);
fn guardada(f: PathBuf) {
    emitir(json!({"t": "captura", "ruta": f, "video": f.extension().is_some_and(|x| x == "mp4")}));
    *ULTIMA.lock().unwrap_or_else(|e| e.into_inner()) = Some(f);
}
/// A la papelera, por si fue sin querer.
pub fn borrar_captura() -> Result<(), String> {
    let f = ULTIMA.lock().unwrap_or_else(|e| e.into_inner()).take().ok_or("Esa captura ya no está.")?;
    if !Command::new("gio").arg("trash").arg(&f).stderr(Stdio::null()).status().is_ok_and(|s| s.success()) {
        return Err("No se pudo borrar la captura.".into());
    }
    crate::aviso("Se movió a la papelera.");
    Ok(())
}
pub fn grabar(v: bool) -> Result<(), String> {
    let mut g = GRABA.lock().unwrap_or_else(|e| e.into_inner());
    if v && g.is_none() {
        let f = nuevo("VIDEOS", "Videos", "Grabaciones de pantalla", "Pantalla", "mp4")?;
        // Un instante para que el panel se cierre y no salga en el video.
        sleep(Duration::from_millis(500));
        let h = Command::new("wf-recorder").args(["-y", "-c", "libx264", "-p", "preset=ultrafast", "-x", "yuv420p", "-f"]).arg(&f).stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().map_err(|_| "No se pudo grabar la pantalla.")?;
        *g = Some((h, f));
    } else if let (false, Some((mut h, f))) = (v, g.take()) {
        // Con la señal de interrupción cierra bien el archivo.
        let _ = Command::new("kill").args(["-INT", &h.id().to_string()]).status();
        for _ in 0..50 {
            if h.try_wait().is_ok_and(|x| x.is_some()) {
                break;
            }
            sleep(Duration::from_millis(100));
        }
        let _ = h.kill();
        let _ = h.wait();
        if fs::metadata(&f).is_ok_and(|m| m.len() > 1000) {
            guardada(f);
        } else {
            let _ = fs::remove_file(&f);
            return Err("La grabación quedó vacía.".into());
        }
    }
    Ok(())
}
/// Si la grabación termina sola (sin espacio, por ejemplo) el panel no debe seguir diciendo que graba.
pub fn revisar() {
    let mut g = GRABA.lock().unwrap_or_else(|e| e.into_inner());
    if g.as_mut().is_some_and(|x| x.0.try_wait().is_ok_and(|s| s.is_some())) {
        *g = None;
        crate::aviso("La grabación de pantalla se detuvo.");
    }
}

fn previas() -> Option<PathBuf> {
    std::env::var_os("XDG_RUNTIME_DIR").map(|d| PathBuf::from(d).join("libilos-previas"))
}
/// Un PPM a la mitad de ancho y alto, promediando de cuatro en cuatro puntos.
fn mitad(b: &[u8]) -> Option<Vec<u8>> {
    let fin = b.iter().enumerate().filter(|x| *x.1 == b'\n').nth(2)?.0 + 1;
    let v: Vec<usize> = std::str::from_utf8(&b[..fin]).ok()?.strip_prefix("P6")?.split_ascii_whitespace().filter_map(|x| x.parse().ok()).collect();
    let (&[w, h, 255], px) = (&v[..], &b[fin..]) else { return None };
    if w < 2 || h < 2 || px.len() < w * h * 3 {
        return None;
    }
    let (nw, nh) = (w / 2, h / 2);
    let mut s = format!("P6\n{nw} {nh}\n255\n").into_bytes();
    s.reserve(nw * nh * 3);
    for y in 0..nh {
        let (a, c) = (&px[y * 2 * w * 3..][..w * 3], &px[(y * 2 + 1) * w * 3..][..w * 3]);
        for (p, q) in a.chunks_exact(6).zip(c.chunks_exact(6)) {
            s.extend((0..3).map(|k| ((p[k] as u16 + p[k + 3] as u16 + q[k] as u16 + q[k + 3] as u16 + 2) / 4) as u8));
        }
    }
    Some(s)
}
#[cfg(test)]
#[test]
fn mitad_promedia() {
    let mut b = b"P6\n3 2\n255\n".to_vec();
    b.extend([0, 10, 255, 4, 10, 255, 9, 9, 9, 8, 10, 255, 12, 10, 255, 9, 9, 9]);
    assert_eq!(mitad(&b).unwrap(), b"P6\n1 1\n255\n\x06\x0a\xff");
    assert!(mitad(&b[..b.len() - 1]).is_none() && mitad(b"P6").is_none());
}
/// Imagen de la app que está delante, para Recientes. Vive en memoria y se borra al cerrar la app.
pub fn previa(id: u32) -> Result<(), String> {
    static TURNO: Mutex<()> = Mutex::new(());
    let Ok(_t) = TURNO.try_lock() else { return Ok(()) };
    let d = previas().ok_or("sin carpeta temporal")?;
    fs::create_dir_all(&d).map_err(|e| e.to_string())?;
    let t = d.join("nueva");
    // Sin comprimir ni reescalar en grim: tarda menos de la mitad.
    let x = Command::new("grim").args(["-t", "ppm", "-"]).stderr(Stdio::null()).output().map_err(|e| e.to_string())?;
    if let Some(m) = mitad(&x.stdout).filter(|_| x.status.success() && !crate::clave::cerrado()) {
        // Cada imagen con otro nombre: así la interfaz no muestra la anterior.
        let n = d.join(format!("{id}-{}.ppm", libilos_kit::jiff::Timestamp::now().as_millisecond()));
        fs::write(&t, m).map_err(|e| e.to_string())?;
        limpiar(|x| x == id);
        fs::rename(&t, &n).map_err(|e| e.to_string())?;
        emitir(json!({"t": "previa", "id": id, "ruta": n}));
    }
    Ok(())
}
pub fn limpiar(sobra: impl Fn(u32) -> bool) {
    for a in previas().and_then(|d| fs::read_dir(d).ok()).into_iter().flatten().flatten() {
        let n = a.file_name().to_string_lossy().into_owned();
        if n.split('-').next().and_then(|x| x.parse().ok()).is_some_and(&sobra) {
            let _ = fs::remove_file(a.path());
        }
    }
}
