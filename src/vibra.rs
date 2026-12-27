//! El toque de la pantalla. El motor queda abierto: lanzar un programa por tecla llega tarde.
use std::{fs::{self, File, OpenOptions}, io::{self, Write}, os::fd::AsRawFd, path::Path, sync::Mutex};

unsafe extern "C" {
    fn ioctl(fd: i32, orden: std::ffi::c_ulong, ...) -> i32;
}
static MOTOR: Mutex<Option<(File, i16)>> = Mutex::new(None);

/// struct ff_effect (48 bytes): FF_RUMBLE, efecto nuevo, 60 ms y solo el motor débil, que para el controlador es un toque.
fn efecto() -> [u8; 48] {
    let mut b = [0u8; 48];
    b[..2].copy_from_slice(&0x50u16.to_ne_bytes());
    b[2..4].copy_from_slice(&(-1i16).to_ne_bytes());
    b[10..12].copy_from_slice(&60u16.to_ne_bytes());
    b[18..20].fill(0xff);
    b
}
/// struct input_event: empezar una vez ese efecto.
fn orden(id: i16) -> [u8; 24] {
    let mut e = [0u8; 24];
    e[16..18].copy_from_slice(&0x15u16.to_ne_bytes());
    e[18..20].copy_from_slice(&id.to_ne_bytes());
    e[20..24].copy_from_slice(&1i32.to_ne_bytes());
    e
}
fn abrir() -> io::Result<(File, i16)> {
    let e = fs::read_dir("/sys/class/input")?.flatten().find(|e| e.file_name().to_string_lossy().starts_with("event") && fs::read_to_string(e.path().join("device/name")).is_ok_and(|n| n.contains("haptics"))).ok_or(io::ErrorKind::NotFound)?;
    let f = OpenOptions::new().read(true).write(true).open(Path::new("/dev/input").join(e.file_name()))?;
    let mut b = efecto();
    // SAFETY: EVIOCSFF lee y escribe una estructura de 48 bytes que vive en `b`.
    if unsafe { ioctl(f.as_raw_fd(), 0x4030_4580, b.as_mut_ptr()) } < 0 {
        return Err(io::Error::last_os_error());
    }
    Ok((f, i16::from_ne_bytes([b[2], b[3]])))
}
pub fn toque() {
    let mut m = MOTOR.lock().unwrap_or_else(|e| e.into_inner());
    // Si el motor desapareció y volvió, el archivo viejo falla: se abre otra vez.
    for _ in 0..2 {
        if m.is_none() {
            *m = abrir().ok();
        }
        let Some((f, id)) = m.as_mut() else { return };
        if f.write_all(&orden(*id)).is_ok() {
            return;
        }
        *m = None;
    }
}

#[cfg(test)]
mod pruebas {
    #[test]
    fn solo_el_motor_debil() {
        let b = super::efecto();
        assert_eq!((&b[16..18], &b[18..20], b[10]), (&[0u8, 0][..], &[255u8, 255][..], 60));
        assert_eq!(&super::orden(7)[16..24], &[0x15, 0, 7, 0, 1, 0, 0, 0]);
    }
}
