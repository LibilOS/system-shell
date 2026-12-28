#!/bin/bash
# Uso: memorias.sh [app recorrido.py]
# En la VM: conecta memorias USB simuladas (dummy_hcd) y corre recorrido16.py contra el UDisks de la VM. Requiere udisks2, ntfs-3g y exfatprogs en la VM, y udisks2 en la raíz de compilación. No prueba el puerto del teléfono.
set -u; L=$(cd "$(dirname "$0")/../../.." && pwd); R=~/obra/raiz; W=$(mktemp -d -p ~); M=$R/tmp/mem; G=/sys/kernel/config/usb_gadget/memoria; P=/etc/polkit-1/rules.d/01-ensayo-memorias.rules; N=
quita() {
	echo | sudo tee $G/UDC >/dev/null 2>&1; sleep 1; for m in $(grep -o ' /media/[^ ]*' /proc/mounts); do sudo umount -l "$(printf %b "$m")" 2>/dev/null; done
	if [ -d $G ]; then sudo rm -f $G/configs/c.1/mass_storage.0; for d in configs/c.1 functions/mass_storage.0 strings/0x409 ""; do sudo rmdir $G/$d; done; fi
	sudo umount $R/media /media $M/bus 2>/dev/null; sudo rmdir /media/libil 2>/dev/null; sudo rm -rf $M $P; [ -n "$N" ] && sudo userdel libil; rm -rf "$W"
}
trap quita EXIT
getent passwd 10000 >/dev/null || { sudo useradd -M -u 10000 libil && N=1; }
# En el teléfono esto lo da la sesión activa; aquí no hay, así que se conceden montar y apagar (para UDisks es «otro asiento») y nada más.
echo 'polkit.addRule(function (a, s) { if (s.user == "libil" && /^org\.freedesktop\.udisks2\.(filesystem-mount|power-off-drive)(-other-seat)?$/.test(a.id)) return polkit.Result.YES; });' | sudo tee $P >/dev/null
sudo modprobe -a libcomposite dummy_hcd usb-storage; sudo systemctl start udisks2; sudo mkdir -p $M /media $R/media; sudo touch $M/bus; sudo mount --bind /run/dbus/system_bus_socket $M/bus; sudo mount --bind /media /media; sudo mount --make-shared /media; sudo mount --bind /media $R/media; sudo chmod 777 $M
cd "$W"; particion() { sudo losetup -Pf --show "$1"; }
truncate -s 200M fat; echo 'type=c' | sfdisk -q fat; l=$(particion fat); sudo mkfs.vfat -F32 -n 'VIAJE 2026' ${l}p1 >/dev/null; mkdir m; sudo mount -o utf8 ${l}p1 m; echo hola | sudo tee m/año.txt >/dev/null; sudo umount m; sudo losetup -d $l
truncate -s 200M exfat; mkfs.exfat -q -L CAMARA exfat >/dev/null
truncate -s 200M ntfs; printf 'label: gpt\nsize=40M,type=U\ntype=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7\n' | sfdisk -q ntfs; l=$(particion ntfs); sudo mkfs.vfat -n EFI ${l}p1 >/dev/null; sudo mkfs.ntfs -Q -q -L RESPALDO ${l}p2 >/dev/null 2>&1; sudo losetup -d $l
head -c 60000000 /dev/urandom > basura
sudo mkdir -p $G/strings/0x409 $G/configs/c.1 $G/functions/mass_storage.0; w() { echo "$2" | sudo tee "$G/$1" >/dev/null; }
w idVendor 0x1d6b; w idProduct 0x0104; w strings/0x409/serialnumber 0123456789AB; w strings/0x409/manufacturer Ensayo; w strings/0x409/product Memoria; w functions/mass_storage.0/lun.0/removable 1; sudo ln -s $G/functions/mass_storage.0 $G/configs/c.1/
U=$(for u in /sys/class/udc/dummy*; do [ -s /dev/null ]; basename $u; done | head -1)
(while sleep .1; do [ -e $M/orden ] || continue; q=$(cat $M/orden); [ -n "$(cat $G/UDC)" ] && w UDC ""; w functions/mass_storage.0/lun.0/file ""; [ "$q" = nada ] || { w functions/mass_storage.0/lun.0/file "$W/$q"; w UDC "$U"; }; sudo rm -f $M/orden; done) & S=$!
T=${T:-110} ID=${ID:-memorias} bash $L/build/image/ensayo.sh "${1:-system/shell}" "$L/${2:-system/shell/pruebas/recorrido16.py}"; s=$?; kill $S; exit $s
