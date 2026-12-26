# En la Mac: corre un ensayo ($1) en el teléfono y junta las fotos en ($2).
cd ~/LibilOS-trabajo; rm -rf voz73/tel; mkdir voz73/tel
./base/d.sh 'cat > /tmp/et.sh' < shell/debian/ensayo-teclado-telefono.sh
./base/d.sh 'timeout 58 bash /tmp/et.sh; rm -f /tmp/et.sh' < shell/debian/$1 > voz73/tel.tar; tar -xf voz73/tel.tar -C voz73/tel; cd voz73/tel; for f in *.png; do sips -Z 700 $f >/dev/null; done; python3 ../junta.py ../$2 *.png
