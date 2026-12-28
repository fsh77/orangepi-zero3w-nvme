# Orange Pi Zero 3W: NVMe SSD (M.2)

> **UYARI:** `m2_gecis.sh` SSD'deki HER ŞEYİ siler. Sorumluluk kullanana aittir.

## Denenen düzen
Orange Pi Zero 3W, Debian trixie (Orange Pi imajı), 238 GB Samsung NVMe, 5V 5A adaptör.

## Kullanım
1. M.2 takılı değilken: `sudo bash m2_sinyal.sh`
2. `sudo poweroff`, elektriği çek, flex ve SSD'yi tak.
3. Aç, `lsblk` ile `nvme0n1` görünüyor mu bak.
4. `sudo bash m2_gecis.sh` (EVET yaz), sonra `sudo reboot`.
5. Kontrol: `findmnt -no SOURCE /` çıktısı `/dev/nvme0n1p1` olmalı.

## Bilinmesi gerekenler
- SD kart takılı kalır, `/boot` oradan açılır.
- SSD'de 100 GB `VERILER` bölümü ayrılır, kalanı sistemdir. SSD 100 GB'tan epey büyük olmalı.
- Hız Gen1'e sabitlenir. Denenen SSD Gen2'de bağlantıdan düşüyordu.
- Geri dönüş: SD kartta `boot/orangepiEnv.txt.sd` dosyasını `orangepiEnv.txt` üzerine kopyala.

## Teşekkür
PCIe overlay: [jeffspiinthesky/orangepi-zero3w-pcie](https://github.com/jeffspiinthesky/orangepi-zero3w-pcie) (MIT).
