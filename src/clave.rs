//! Candado de LibilOS: pregunta al servicio de la clave y decide qué se permite con el teléfono bloqueado.
use crate::{emitir, sistema};
use serde_json::{json, Value};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::UnixStream;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Mutex;
use std::time::Duration;

/// Cerrado hasta que el servicio diga lo contrario.
static CERRADO: AtomicBool = AtomicBool::new(true);
/// Los datos siguen cerrados desde que se encendió el teléfono.
static SIN_DATOS: AtomicBool = AtomicBool::new(false);
static TIPO: Mutex<String> = Mutex::new(String::new());

/// En Debian el bloqueo es de LibilOS; en el banco de pruebas es el del sistema.
pub fn propio() -> bool {
    std::env::var("LIBILOS_BLOQUEO").is_ok_and(|b| b == "1")
}
pub fn cerrado() -> bool {
    propio() && CERRADO.load(Ordering::SeqCst)
}
/// La marca le dice a la sesión que, si la interfaz se cae ahora, cierre también las apps.
fn fijar(v: bool) {
    CERRADO.store(v, Ordering::SeqCst);
    if let Some(d) = std::env::var_os("XDG_RUNTIME_DIR") {
        let m = std::path::Path::new(&d).join("libilos-cerrado");
        let _ = if v { std::fs::write(m, "") } else { std::fs::remove_file(m) };
    }
}
/// Lo único que se puede pedir sin desbloquear.
pub fn permitida(o: &str) -> bool {
    ["desbloquear", "bloquear", "pantalla", "contestar", "colgar", "tono", "microfono", "altavoz", "volumen", "emergencia", "avisar", "alarma", "musica", "linterna", "brillo", "vibrar_tecla", "bloqueo_teclado", "ocultar_teclado", "reservar", "apagar", "reiniciar"].contains(&o)
}

fn pedir(v: Value) -> Result<Value, String> {
    let f = || -> std::io::Result<Value> {
        let ruta = std::env::var("LIBILOS_CLAVE_ZOCALO").unwrap_or("/run/libilos-clave/zocalo".into());
        let mut s = UnixStream::connect(ruta)?;
        s.set_read_timeout(Some(Duration::from_secs(25)))?;
        s.write_all(format!("{v}\n").as_bytes())?;
        let mut t = String::new();
        BufReader::new(s).read_line(&mut t)?;
        Ok(serde_json::from_str(&t)?)
    };
    let r = f().map_err(|_| "No se pudo comprobar el bloqueo.".to_string())?;
    SIN_DATOS.store(r["cifrado"] == "cerrado", Ordering::SeqCst);
    *TIPO.lock().unwrap_or_else(|e| e.into_inner()) = r["tipo"].as_str().unwrap_or_default().into();
    Ok(r)
}
fn tipo() -> String {
    TIPO.lock().unwrap_or_else(|e| e.into_inner()).clone()
}
fn publicar(r: &Value) {
    emitir(json!({"t": "candado", "v": CERRADO.load(Ordering::SeqCst), "tipo": tipo(), "fallos": r["fallos"], "espera": r["espera"], "sinDatos": SIN_DATOS.load(Ordering::SeqCst)}));
}

/// Al abrir la interfaz: si hay clave, empieza bloqueada. Si el servicio no contesta, también.
pub fn iniciar() {
    loop {
        if let Ok(r) = pedir(json!({"o": "estado"})) {
            // Si la clave acaba de abrir los datos, esta sesión es la que sigue: no se pide dos veces.
            let entra = !tipo().is_empty() && pedir(json!({"o": "entrar"})).is_ok_and(|e| e["ok"] == true);
            fijar(!tipo().is_empty() && !entra);
            publicar(&r);
            return;
        }
        publicar(&json!({}));
        std::thread::sleep(Duration::from_secs(1));
    }
}
pub fn cerrar() -> bool {
    if !propio() {
        return false;
    }
    // La clave se crea o se quita desde Ajustes, que es otra app: se pregunta cada vez.
    let r = pedir(json!({"o": "estado"})).unwrap_or_default();
    if tipo().is_empty() {
        return false;
    }
    fijar(true);
    publicar(&r);
    true
}
pub fn desbloquear(clave: &str) -> Result<(), String> {
    let cerrados = SIN_DATOS.load(Ordering::SeqCst);
    // Abrir los datos reinicia la sesión, y con ella el sonido: a media llamada no.
    if cerrados && crate::llamadas::en_curso() {
        emitir(json!({"t": "clave", "ok": false, "error": "Termina la llamada para desbloquear."}));
        return Ok(());
    }
    let r = pedir(json!({"o": "probar", "clave": clave}));
    if let Ok(r) = &r {
        if r["ok"] == true && cerrados {
            // Sigue bloqueado mientras se abren: enseguida empieza una sesión nueva con todo.
            emitir(json!({"t": "clave", "ok": true, "abriendo": true}));
            return Ok(());
        }
        if r["ok"] == true {
            fijar(false);
        }
    }
    let r = r.unwrap_or_else(|e| json!({"ok": false, "error": e}));
    publicar(&r);
    emitir(json!({"t": "clave", "ok": r["ok"], "error": r["error"]}));
    if r["ok"] == true {
        sistema::publicar();
    }
    Ok(())
}
/// Desde Ajustes: confirma la clave actual sin cambiar nada.
pub fn comprobar(actual: &str) -> Result<(), String> {
    let r = pedir(json!({"o": "probar", "clave": actual})).unwrap_or_else(|e| json!({"ok": false, "error": e}));
    publicar(&r);
    emitir(json!({"t": "clave_nueva", "ok": r["ok"], "error": r["error"], "o": "probar"}));
    Ok(())
}
/// Crea, cambia o quita la clave. El servicio exige la actual si ya hay una.
pub fn cambiar(orden: &str, v: &Value) -> Result<(), String> {
    let r = pedir(json!({"o": orden, "tipo": v["tipo"], "nueva": v["nueva"], "actual": v["actual"]})).unwrap_or_else(|e| json!({"ok": false, "error": e}));
    publicar(&r);
    emitir(json!({"t": "clave_nueva", "ok": r["ok"], "error": r["error"], "o": orden}));
    Ok(())
}
