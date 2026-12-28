#!/bin/bash
# Orange Pi Zero 3W: M.2 güç (PD23) ve reset (PD22) sinyallerini açar, hızı Gen1 yapar.
# Overlay kaynağı: https://github.com/jeffspiinthesky/orangepi-zero3w-pcie (MIT)
set -euo pipefail
dur() { echo "DUR: $*" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || dur "sudo bash m2_sinyal.sh ile çalıştır"
ENVF=/boot/orangepiEnv.txt
[ -f $ENVF ] || dur "$ENVF yok, bu Orange Pi imajı değil"

apt-get update
apt-get install -y git device-tree-compiler
T=$(mktemp -d)
git clone --depth 1 https://github.com/jeffspiinthesky/orangepi-zero3w-pcie "$T/repo"
S="$T/repo/overlay/pcie-pwren.dts"
if grep -q max-link-speed "$S"; then
  sed -i 's/max-link-speed *= *<[0-9]>/max-link-speed = <1>/' "$S"
else
  sed -i '/reset-gpios *=/a max-link-speed = <1>;' "$S"
fi
grep -q 'max-link-speed = <1>' "$S" || dur "Gen1 satırı eklenemedi"

mkdir -p /boot/overlay-user
dtc -@ -I dts -O dtb -o "$T/pcie-pwren.dtbo" "$S"
cp "$S" "$T/pcie-pwren.dtbo" /boot/overlay-user/
cp $ENVF $ENVF.bak
if grep -q '^user_overlays=' $ENVF; then
  grep -q '^user_overlays=.*pcie-pwren' $ENVF || sed -i '/^user_overlays=/ s/$/ pcie-pwren/' $ENVF
else
  echo 'user_overlays=pcie-pwren' >> $ENVF
fi
rm -rf "$T"
echo "TAMAM. 'sudo poweroff' yap, elektriği çek, M.2'yi tak."
