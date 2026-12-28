#!/bin/bash
# SD'deki sistemi aynen NVMe SSD'ye taşır. SSD'nin TAMAMI silinir. /boot SD'de kalır.
set -euo pipefail
DISK=/dev/nvme0n1
M=/mnt/m2
ENVF=/boot/orangepiEnv.txt
dur() { echo "DUR: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || dur "sudo bash m2_gecis.sh ile çalıştır"
[[ $(findmnt -no SOURCE /) == /dev/mmcblk* ]] || dur "Sistem SD karttan çalışmıyor"
[ -b $DISK ] && [ "$(blockdev --getsize64 $DISK)" -gt 0 ] || dur "SSD görünmüyor"
grep -q '^user_overlays=.*pcie-pwren' $ENVF || dur "pcie-pwren overlay etkin değil"
grep -Eq 'max-link-speed *= *<(0x)?1>' /boot/overlay-user/pcie-pwren.dts || dur "Overlay Gen1 değil"
grep -q '^rootdev=' $ENVF || dur "$ENVF içinde rootdev satırı yok"
command -v rsync >/dev/null && command -v sfdisk >/dev/null || apt-get install -y rsync fdisk

lsblk -o NAME,SIZE,FSTYPE,LABEL $DISK
read -rp "Bu SSD'deki HER ŞEY silinecek. Onay için EVET yaz: " c
[ "$c" = EVET ] || dur "İptal"
pkill chrome || true
sleep 3

for p in $(lsblk -lnpo NAME $DISK | tail -n +2); do umount -A "$p" 2>/dev/null || true; done
trap 'echo "HATA: geçiş yarım kaldı. SD ayarı değişmedi, sistem SD den açılmaya devam eder."' ERR

# 1. bölüm sistem, 2. bölüm 100 GB VERILER
TOPLAM=$(( $(blockdev --getsize64 $DISK) / 1048576 ))
KOK=$(( TOPLAM - 102400 - 8 ))
wipefs -af $DISK
printf 'label: gpt\n,%sMiB\n,\n' "$KOK" | sfdisk --wipe always --wipe-partitions always $DISK
udevadm settle
mkfs.ext4 -F -L opi_root ${DISK}p1
mkfs.ext4 -F -L VERILER ${DISK}p2

mkdir -p $M
mount ${DISK}p1 $M
rsync -aAXHx --info=progress2 --exclude=/swapfile --exclude=/lost+found / $M/ || [ $? -eq 24 ]

SDU=$(findmnt -no UUID /)
KU=$(blkid -s UUID -o value ${DISK}p1)
VU=$(blkid -s UUID -o value ${DISK}p2)
mkdir -p $M/media/sdroot $M/veri $M/boot

awk '/^#/ || ($2!="/" && $2!="/boot" && $2!="/veri" && $2!="/media/sdroot")' /etc/fstab > $M/etc/fstab
cat >> $M/etc/fstab << EOF
UUID=$KU / ext4 defaults,noatime,errors=remount-ro 0 1
UUID=$SDU /media/sdroot ext4 defaults,noatime 0 2
/media/sdroot/boot /boot none bind,x-systemd.requires-mounts-for=/media/sdroot 0 0
UUID=$VU /veri ext4 defaults,noatime,nofail 0 2
EOF

U=${SUDO_USER:-orangepi}
mkdir -p /mnt/veri
mount ${DISK}p2 /mnt/veri
chown "$(id -u "$U"):$(id -g "$U")" /mnt/veri
umount /mnt/veri
ln -sfn /veri "$M/home/$U/Veriler"

sync
umount $M

# Her şey tamamsa en son: açılışı SSD'ye yönlendir
cp $ENVF $ENVF.sd
sed -i "s|^rootdev=.*|rootdev=UUID=$KU|" $ENVF
sync
echo "TAMAM. 'sudo reboot' yap, sonra: findmnt / /boot /veri"
