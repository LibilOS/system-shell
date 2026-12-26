//! Sugerencias del teclado. Todo ocurre en el teléfono: nada de lo escrito sale de él.
//! Aprende solo de campos de texto corriente; nunca de contraseñas, números ni direcciones.
use crate::{ajustes, emitir};
use serde_json::json;
use std::{collections::HashMap, fs, path::PathBuf, sync::{Mutex, OnceLock}};

/// Las más usadas del español, de mayor a menor. Ordenan el diccionario, que viene sin frecuencias.
const COMUNES: &str = "de que no a la el es y en lo un por qué me una te los se con para mi está si bien pero yo eso las sí su tu aquí del al como le más esto ya todo esta vamos muy hay ahora algo estoy tengo nos tú nada cuando ha este sé estás así puedo cómo quiero sólo solo soy tiene gracias o él bueno fue ser hacer son todos era eres vez tienes creo ella he ese voy puede sabes hola sus porque quién nunca dónde quieres casa favor esa dos tan señor tiempo verdad estaba mejor están va hombre usted mucho hace entonces siento tenemos puedes ahí ti vida ver alguien sr hasta sin mí solo años sobre decir uno siempre oh ir cosas también antes has ni mis día estar estamos noche nadie otra quiere parece nosotros poco padre trabajo gente mira vas sea les donde mañana hoy hecho dinero otro momento amigo mamá papá luego quizá cada dijo claro hijo cosa seguro después mujer han grande allí mismo fuera buenos días tardes noches podemos llegar llego voy viene gusta ayuda necesito pasa todavía hablar entre hora mundo nuevo nombre menos contigo conmigo tal vez semana acuerdo problema lugar dentro ciudad mes tarde saber durante además importante teléfono mensaje número dirección escuela reunión comida cena familia feliz cumpleaños felicidades abrazo saludos besos perdón ok okay sale órale ahorita igual igualmente adiós pronto cuídate listo perfecto excelente gusto aún camino comprar café leche pan agua tacos carro coche camión metro centro doctor cita lunes martes miércoles jueves viernes sábado domingo enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre calculadora cámara ajustes mensajes contactos galería música video mapas clima calendario notas archivos internet contraseña correo foto fotos batería pantalla";
struct Libro {
    /// Sin acentos y en minúsculas, ordenado, con su forma correcta y su peso.
    l: Vec<(String, String, u32)>,
}
static MIAS: Mutex<Option<HashMap<String, u32>>> = Mutex::new(None);

fn llano(t: &str) -> String {
    t.chars().flat_map(char::to_lowercase).map(|c| match c { 'á' | 'à' | 'ä' => 'a', 'é' | 'è' | 'ë' => 'e', 'í' | 'ì' | 'ï' => 'i', 'ó' | 'ò' | 'ö' => 'o', 'ú' | 'ù' | 'ü' => 'u', c => c }).collect()
}
fn libro() -> &'static Libro {
    static L: OnceLock<Libro> = OnceLock::new();
    L.get_or_init(|| {
        let mut peso: HashMap<&str, u32> = HashMap::new();
        for (i, p) in COMUNES.split_whitespace().enumerate() {
            peso.entry(p).or_insert(1000 - (i as u32).min(900));
        }
        let t = fs::read_to_string("/usr/share/dict/spanish").unwrap_or_default();
        let mut l: Vec<_> = t.lines().filter(|p| !p.contains(' ') && !peso.contains_key(p)).map(|p| (llano(p), p.to_string(), 0)).chain(peso.iter().map(|(p, n)| (llano(p), p.to_string(), *n))).collect();
        l.sort();
        Libro { l }
    })
}
fn archivo() -> PathBuf {
    ajustes::carpeta("XDG_DATA_HOME", ".local/share").join("palabras.json")
}
fn mias<T>(f: impl FnOnce(&mut HashMap<String, u32>) -> T) -> T {
    let mut g = MIAS.lock().unwrap_or_else(|e| e.into_inner());
    f(g.get_or_insert_with(|| fs::read_to_string(archivo()).ok().and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_default()))
}
/// ¿Difieren en una sola letra (cambiada, sobrante, faltante o dos invertidas)?
fn casi(a: &[char], b: &[char]) -> bool {
    let i = a.iter().zip(b).take_while(|(x, y)| x == y).count();
    let (r, s) = (&a[i..], &b[i..]);
    match a.len() as i32 - b.len() as i32 {
        0 => r.is_empty() || r[1..] == s[1..] || (r.len() > 1 && r[0] == s[1] && r[1] == s[0] && r[2..] == s[2..]),
        1 => r[1..] == *s,
        -1 => *r == s[1..],
        _ => false,
    }
}
pub fn sugerir(x: &str, propias: &HashMap<String, u32>) -> Vec<String> {
    let k = llano(x);
    let n = k.chars().count();
    if n == 0 || n > 24 || !x.chars().all(char::is_alphabetic) {
        return vec![];
    }
    let l = &libro().l;
    let mut v: Vec<(i64, &str)> = vec![];
    let i = l.partition_point(|p| p.0.as_str() < k.as_str());
    for (q, p, w) in l[i..].iter().take_while(|p| p.0.starts_with(&k)).take(4000) {
        let largo = q.chars().count() - n;
        // La misma palabra bien acentuada va primero; luego lo común y lo corto.
        v.push((i64::from(*w) * 3 + i64::from(propias.get(p).copied().unwrap_or(0).min(50)) * 120 + if largo == 0 { 2500 } else { 400 - 40 * largo.min(10) as i64 }, p));
    }
    for (p, c) in propias.iter().filter(|(p, c)| **c >= 2 && llano(p).starts_with(&k)) {
        v.push((i64::from((*c).min(50)) * 120 + 500, p));
    }
    if n >= 4 && v.is_empty() {
        let a: Vec<char> = k.chars().collect();
        for (q, p, w) in l {
            if q.len().abs_diff(k.len()) <= 2 {
                let b: Vec<char> = q.chars().collect();
                if casi(&a, &b) {
                    v.push((i64::from(*w) * 3 + 700 + if a[0] == b[0] { 200 } else { 0 }, p));
                }
            }
        }
    }
    v.sort_by(|a, b| b.0.cmp(&a.0).then(a.1.cmp(b.1)));
    let (alta, toda) = (x.chars().next().is_some_and(char::is_uppercase), n > 1 && x.chars().all(char::is_uppercase));
    let mut r: Vec<String> = vec![];
    for (_, p) in v {
        let mut c = p.chars();
        let t = if toda { p.to_uppercase() } else if alta { c.next().map(|i| i.to_uppercase().chain(c).collect()).unwrap_or_default() } else { p.to_string() };
        if !r.contains(&t) && t != x {
            r.push(t);
        }
        if r.len() == 3 {
            break;
        }
    }
    r
}
pub fn pedir(x: &str) {
    let v = mias(|m| sugerir(x, m));
    emitir(json!({"t": "sugiere", "de": x, "v": v}));
}
/// Cuenta una palabra terminada. Las raras se olvidan cuando hay demasiadas.
pub fn aprender(x: &str) {
    if ajustes::leer()["teclaAprende"] == "no" || !(3..=24).contains(&x.chars().count()) || !x.chars().all(char::is_alphabetic) {
        return;
    }
    let p = if libro().l.binary_search_by(|q| q.0.cmp(&llano(x))).is_ok() { x.to_lowercase() } else { x.to_string() };
    let t = mias(|m| {
        *m.entry(p).or_insert(0) += 1;
        if m.len() > 3000 {
            m.retain(|_, c| *c > 1);
        }
        serde_json::to_string(m).unwrap_or_default()
    });
    let _ = ajustes::escribir(&archivo(), &t);
}
pub fn olvidar() {
    mias(HashMap::clear);
    let _ = fs::remove_file(archivo());
}

/// Lo último que se copió, solo en memoria. Lo que un gestor de contraseñas marca como secreto no se toma.
static COPIADO: Mutex<Vec<String>> = Mutex::new(Vec::new());
pub fn copiados() {
    let v = COPIADO.lock().unwrap_or_else(|e| e.into_inner()).clone();
    emitir(json!({"t": "copiados", "v": v}));
}
pub fn olvidar_copiados() {
    COPIADO.lock().unwrap_or_else(|e| e.into_inner()).clear();
    copiados();
}
pub fn vigilar() {
    use std::{io::{BufRead, BufReader}, process::{Command, Stdio}};
    let salida = |a: &[&str]| Command::new("wl-paste").args(a).stderr(Stdio::null()).output().map(|o| String::from_utf8_lossy(&o.stdout).into_owned()).unwrap_or_default();
    loop {
        if let Ok(mut h) = Command::new("wl-paste").args(["--watch", "echo", "x"]).stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn() {
            for _ in h.stdout.take().into_iter().flat_map(|s| BufReader::new(s).lines()).map_while(Result::ok) {
                let tipos = salida(&["--list-types"]);
                if tipos.contains("x-kde-passwordManagerHint") || !tipos.contains("text/plain") {
                    continue;
                }
                let t = salida(&["--no-newline", "--type", "text/plain"]);
                if t.trim().is_empty() || t.len() > 20_000 {
                    continue;
                }
                {
                    let mut g = COPIADO.lock().unwrap_or_else(|e| e.into_inner());
                    g.retain(|x| *x != t);
                    g.insert(0, t);
                    g.truncate(8);
                }
                copiados();
            }
            let _ = h.kill();
            let _ = h.wait();
        }
        std::thread::sleep(std::time::Duration::from_secs(5));
    }
}
#[cfg(test)]
mod pruebas {
    use super::*;
    #[test]
    fn sugiere() {
        let n = HashMap::new();
        let s = |x: &str| sugerir(x, &n);
        assert_eq!(s("telefono")[0], "teléfono");
        assert!(s("graci").contains(&"gracias".to_string()) && s("Mañ").contains(&"Mañana".to_string()));
        assert!(s("garcias").contains(&"gracias".to_string()), "{:?}", s("garcias"));
        assert!(s("").is_empty() && s("1234").is_empty() && s("http:").is_empty());
        assert_eq!(sugerir("lib", &HashMap::from([("Libil".to_string(), 9)]))[0], "Libil");
    }
    #[test]
    fn una_letra() {
        let c = |a: &str, b: &str| casi(&a.chars().collect::<Vec<_>>(), &b.chars().collect::<Vec<_>>());
        assert!(c("casa", "caza") && c("casa", "casas") && c("casas", "casa") && c("csaa", "casa") && c("casa", "casa"));
        assert!(!c("casa", "cosas") && !c("ab", "ba c"));
    }
}
