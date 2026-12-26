//! Servicio de la clave de LibilOS: guarda el PIN o la contraseña y dice si coincide.
//! Corre con su propio usuario. La interfaz nunca ve la clave guardada ni decide las esperas.
use serde_json::{json, Value};
use std::ffi::{c_char, c_int, c_ulong, c_void, CStr, CString};
use std::io::{BufRead, BufReader, Read, Write};
use std::os::fd::AsRawFd;
use std::os::unix::fs::{OpenOptionsExt, PermissionsExt};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};
use std::{env, fs, io};

#[link(name = "crypt")]
extern "C" {
    fn crypt(clave: *const c_char, ajuste: *const c_char) -> *const c_char;
    fn crypt_gensalt(prefijo: *const c_char, coste: c_ulong, azar: *const c_char, n: c_int) -> *const c_char;
}
extern "C" {
    fn getsockopt(fd: c_int, nivel: c_int, opcion: c_int, valor: *mut c_void, largo: *mut u32) -> c_int;
}

/// yescrypt, el mismo método que usa Debian para sus cuentas. Con ajuste nulo crea uno nuevo.
fn cifrar(clave: &str, ajuste: Option<&str>) -> Option<String> {
    // crypt() usa memoria compartida.
    static TURNO: std::sync::Mutex<()> = std::sync::Mutex::new(());
    let _t = TURNO.lock().unwrap_or_else(|e| e.into_inner());
    let clave = CString::new(clave).ok()?;
    let texto = |p: *const c_char| if p.is_null() { None } else { unsafe { CStr::from_ptr(p) }.to_str().ok().map(String::from) };
    let ajuste = match ajuste {
        Some(a) => a.to_string(),
        None => texto(unsafe { crypt_gensalt(c"$y$".as_ptr(), 0, std::ptr::null(), 0) })?,
    };
    let a = CString::new(ajuste).ok()?;
    texto(unsafe { crypt(clave.as_ptr(), a.as_ptr()) }).filter(|h| h.starts_with("$y$"))
}
fn iguales(a: &str, b: &str) -> bool {
    a.len() == b.len() && a.bytes().zip(b.bytes()).fold(0, |x, (p, q)| x | (p ^ q)) == 0
}

/// Series y repeticiones: 123456, 654321, aaaaaaaa.
fn facil(s: &str) -> bool {
    let c: Vec<i64> = s.chars().map(|x| x as i64).collect();
    [-1, 0, 1].iter().any(|d| c.windows(2).all(|p| p[1] - p[0] == *d))
}
fn revisar(tipo: &str, clave: &str) -> Result<(), &'static str> {
    match tipo {
        "pin" if clave.len() != 6 || !clave.bytes().all(|b| b.is_ascii_digit()) => Err("El PIN debe tener seis números."),
        "pin" if facil(clave) => Err("Ese PIN es muy fácil de adivinar. Evita series y repeticiones."),
        "clave" if clave.chars().count() < 8 => Err("La contraseña debe tener al menos ocho caracteres."),
        "clave" if clave.len() > 256 || clave.contains('\0') => Err("La contraseña es demasiado larga."),
        "clave" if facil(clave) => Err("Esa contraseña es muy fácil de adivinar. Evita series y repeticiones."),
        "pin" | "clave" => Ok(()),
        _ => Err("Elige un PIN o una contraseña."),
    }
}
fn castigo(fallos: u64) -> Duration {
    Duration::from_secs(match fallos {
        0..=4 => 0,
        5 => 30,
        6 => 60,
        7 => 300,
        _ => 900,
    })
}

struct Caja {
    ruta: PathBuf,
    tipo: String,
    hash: String,
    fallos: u64,
    hasta: Option<Instant>,
}
impl Caja {
    fn abrir(ruta: PathBuf) -> Result<Caja, String> {
        let mut c = Caja { ruta, tipo: String::new(), hash: String::new(), fallos: 0, hasta: None };
        match fs::read_to_string(&c.ruta) {
            Err(e) if e.kind() == io::ErrorKind::NotFound => {}
            // Un archivo dañado no debe abrir el teléfono: el servicio no arranca y la pantalla sigue bloqueada.
            Err(e) => return Err(e.to_string()),
            Ok(t) => {
                let v: Value = serde_json::from_str(&t).map_err(|e| e.to_string())?;
                c.tipo = v["tipo"].as_str().unwrap_or_default().into();
                c.hash = v["hash"].as_str().unwrap_or_default().into();
                c.fallos = v["fallos"].as_u64().ok_or("falta el contador")?;
                if !["pin", "clave"].contains(&c.tipo.as_str()) || !c.hash.starts_with("$y$") {
                    return Err("contenido no válido".into());
                }
            }
        }
        // Reiniciar no acorta la espera: empieza entera otra vez.
        c.esperar();
        Ok(c)
    }
    fn esperar(&mut self) {
        let e = castigo(self.fallos);
        self.hasta = (!e.is_zero()).then(|| Instant::now() + e);
    }
    fn espera(&self) -> u64 {
        self.hasta.map_or(0, |h| h.saturating_duration_since(Instant::now()).as_millis().div_ceil(1000) as u64)
    }
    fn guardar(&self) -> io::Result<()> {
        let tmp = self.ruta.with_extension("tmp");
        let mut a = fs::OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(&tmp)?;
        a.write_all(json!({"tipo": self.tipo, "hash": self.hash, "fallos": self.fallos}).to_string().as_bytes())?;
        a.sync_all()?;
        fs::rename(&tmp, &self.ruta)?;
        fs::File::open(self.ruta.parent().unwrap_or(Path::new("/")))?.sync_all()
    }
    fn estado(&self, ok: bool, error: &str) -> Value {
        json!({"ok": ok, "error": error, "tipo": self.tipo, "fallos": self.fallos, "espera": self.espera()})
    }
    fn probar(&mut self, clave: &str) -> Result<(), String> {
        if self.tipo.is_empty() {
            return Ok(());
        }
        if self.espera() > 0 {
            return Err("Espera antes de volver a intentar.".into());
        }
        // El intento se anota antes de comprobarlo: cortar la energía no regala intentos.
        self.fallos += 1;
        self.guardar().map_err(|_| "No se pudo comprobar.")?;
        if cifrar(clave, Some(&self.hash)).is_some_and(|h| iguales(&h, &self.hash)) {
            self.fallos = 0;
            self.hasta = None;
            let _ = self.guardar();
            return Ok(());
        }
        self.esperar();
        Err("No coincide.".into())
    }
    fn atender(&mut self, v: &Value, admin: bool) -> Value {
        let s = |k: &str| v[k].as_str().unwrap_or_default();
        let r = match s("o") {
            "estado" => Ok(()),
            "probar" => self.probar(s("clave")),
            "poner" => revisar(s("tipo"), s("nueva")).map_err(String::from).and_then(|_| self.probar(s("actual"))).and_then(|_| {
                let hash = cifrar(s("nueva"), None).ok_or("No se pudo guardar.")?;
                let antes = (std::mem::replace(&mut self.tipo, s("tipo").into()), std::mem::replace(&mut self.hash, hash));
                self.fallos = 0;
                self.guardar().map_err(|_| {
                    (self.tipo, self.hash) = antes;
                    "No se pudo guardar.".to_string()
                })
            }),
            "quitar" => self.probar(s("actual")).and_then(|_| self.borrar()),
            "olvidar" if admin => self.borrar(),
            _ => Err("Orden desconocida.".into()),
        };
        self.estado(r.is_ok(), &r.err().unwrap_or_default())
    }
    fn borrar(&mut self) -> Result<(), String> {
        match fs::remove_file(&self.ruta) {
            Err(e) if e.kind() != io::ErrorKind::NotFound => return Err("No se pudo quitar.".into()),
            _ => {}
        }
        (self.tipo, self.hash, self.fallos, self.hasta) = (String::new(), String::new(), 0, None);
        Ok(())
    }
}

/// Usuario que está al otro lado del canal, según el kernel.
fn quien(s: &UnixStream) -> Option<u32> {
    let mut c = [0u32; 3]; // pid, uid, gid
    let mut n = 12u32;
    // SOL_SOCKET = 1, SO_PEERCRED = 17
    let r = unsafe { getsockopt(s.as_raw_fd(), 1, 17, c.as_mut_ptr().cast(), &mut n) };
    (r == 0 && n == 12).then_some(c[1])
}

fn main() {
    let zocalo = env::var("LIBILOS_CLAVE_ZOCALO").unwrap_or("/run/libilos-clave/zocalo".into());
    if env::args().nth(1).as_deref() == Some("olvidar") {
        let r = UnixStream::connect(&zocalo).and_then(|mut s| {
            s.write_all(b"{\"o\":\"olvidar\"}\n")?;
            let mut t = String::new();
            BufReader::new(s).read_line(&mut t)?;
            Ok(t)
        });
        let ok = r.is_ok_and(|t| serde_json::from_str::<Value>(&t).is_ok_and(|v| v["ok"] == true));
        println!("{}", if ok { "Bloqueo quitado. Reinicia para entrar." } else { "No se pudo. Ejecútalo con sudo." });
        std::process::exit(!ok as i32);
    }
    let usuario: u32 = env::var("LIBILOS_USUARIO").ok().and_then(|x| x.parse().ok()).unwrap_or(10000);
    let carpeta = env::var("STATE_DIRECTORY").unwrap_or("/var/lib/libilos-clave".into());
    let mut caja = match Caja::abrir(Path::new(&carpeta).join("clave.json")) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("No se pudo leer la clave guardada: {e}");
            std::process::exit(1);
        }
    };
    let _ = fs::remove_file(&zocalo);
    let l = UnixListener::bind(&zocalo).expect("zócalo");
    // Cualquiera puede llamar; solo se atiende al dueño del teléfono y al administrador.
    fs::set_permissions(&zocalo, fs::Permissions::from_mode(0o666)).expect("permisos");
    for s in l.incoming().flatten() {
        let Some(u) = quien(&s).filter(|u| *u == usuario || *u == 0) else { continue };
        let _ = s.set_read_timeout(Some(Duration::from_secs(1)));
        let _ = s.set_write_timeout(Some(Duration::from_secs(1)));
        let mut t = String::new();
        if BufReader::new((&s).take(2048)).read_line(&mut t).is_err() {
            continue;
        }
        let Ok(v) = serde_json::from_str::<Value>(&t) else { continue };
        let _ = (&s).write_all(format!("{}\n", caja.atender(&v, u == 0)).as_bytes());
    }
}

#[cfg(test)]
mod pruebas {
    use super::*;
    fn caja(n: &str) -> Caja {
        let d = env::temp_dir().join(format!("clave-{}-{n}", std::process::id()));
        fs::create_dir_all(&d).unwrap();
        let _ = fs::remove_file(d.join("clave.json"));
        Caja::abrir(d.join("clave.json")).unwrap()
    }
    fn pide(c: &mut Caja, v: Value) -> Value {
        c.atender(&v, false)
    }
    #[test]
    fn reglas() {
        for m in ["123456", "654321", "111111", "12345", "1234567", "12a456", ""] {
            assert!(revisar("pin", m).is_err(), "{m}");
        }
        assert!(revisar("pin", "280519").is_ok());
        for m in ["aaaaaaaa", "abcdefgh", "corta", "12345678"] {
            assert!(revisar("clave", m).is_err(), "{m}");
        }
        assert!(revisar("clave", "árbol de luz").is_ok());
        assert!(revisar("otro", "280519").is_err());
    }
    #[test]
    fn ciclo_completo() {
        let mut c = caja("ciclo");
        assert_eq!(pide(&mut c, json!({"o": "estado"}))["tipo"], "");
        assert_eq!(pide(&mut c, json!({"o": "poner", "tipo": "pin", "nueva": "280519"}))["ok"], true);
        assert!(!fs::read_to_string(&c.ruta).unwrap().contains("280519"));
        assert_eq!(fs::metadata(&c.ruta).unwrap().permissions().mode() & 0o777, 0o600);
        assert_eq!(pide(&mut c, json!({"o": "probar", "clave": "280518"}))["fallos"], 1);
        assert_eq!(pide(&mut c, json!({"o": "probar", "clave": "280519"}))["fallos"], 0);
        // Cambiar o quitar exige la actual; el administrador no es la interfaz.
        assert_eq!(pide(&mut c, json!({"o": "poner", "tipo": "clave", "nueva": "nueva clave"}))["ok"], false);
        assert_eq!(pide(&mut c, json!({"o": "quitar"}))["ok"], false);
        assert_eq!(pide(&mut c, json!({"o": "olvidar"}))["ok"], false);
        assert_eq!(pide(&mut c, json!({"o": "poner", "tipo": "clave", "nueva": "nueva clave", "actual": "280519"}))["tipo"], "clave");
        assert_eq!(pide(&mut c, json!({"o": "probar", "clave": "280519"}))["ok"], false);
        assert_eq!(pide(&mut c, json!({"o": "quitar", "actual": "nueva clave"}))["tipo"], "");
        assert!(!c.ruta.exists());
    }
    #[test]
    fn esperas() {
        let mut c = caja("esperas");
        pide(&mut c, json!({"o": "poner", "tipo": "pin", "nueva": "280519"}));
        for i in 1..=4 {
            let r = pide(&mut c, json!({"o": "probar", "clave": "000001"}));
            assert_eq!((r["fallos"].as_u64(), r["espera"].as_u64()), (Some(i), Some(0)));
        }
        assert_eq!(pide(&mut c, json!({"o": "probar", "clave": "000001"}))["espera"], 30);
        // Durante la espera ni la correcta entra, y no suma intentos.
        let r = pide(&mut c, json!({"o": "probar", "clave": "280519"}));
        assert_eq!((r["ok"].as_bool(), r["fallos"].as_u64()), (Some(false), Some(5)));
        // Reiniciar conserva el contador y la espera entera.
        let mut d = Caja::abrir(c.ruta.clone()).unwrap();
        assert_eq!((d.fallos, d.espera()), (5, 30));
        d.hasta = None;
        assert_eq!(pide(&mut d, json!({"o": "probar", "clave": "000001"}))["espera"], 60);
        d.hasta = None;
        assert_eq!(pide(&mut d, json!({"o": "probar", "clave": "000001"}))["espera"], 300);
        d.hasta = None;
        assert_eq!(pide(&mut d, json!({"o": "probar", "clave": "000001"}))["espera"], 900);
        d.hasta = None;
        assert_eq!(pide(&mut d, json!({"o": "probar", "clave": "280519"}))["ok"], true);
        assert_eq!((d.fallos, d.espera()), (0, 0));
    }
    #[test]
    fn archivo_danado_no_abre() {
        let c = caja("danado");
        for t in ["", "{}", "{\"tipo\":\"pin\",\"hash\":\"\",\"fallos\":0}"] {
            fs::write(&c.ruta, t).unwrap();
            assert!(Caja::abrir(c.ruta.clone()).is_err(), "{t}");
        }
    }
}
