# NVIDIA 340xx Installer für Debian 12 Bookworm

Installiert den letzten offiziellen proprietären NVIDIA-Treiber (340.108) für sehr alte GeForce 8/9-Karten  
(z. B. 9500 GT, 9600 GT, 9800 GT usw.).

Das Skript enthält einen automatischen Kernel-Check und warnt bei Kernel 6.x+ vor bekannten Kompatibilitätsproblemen.

**Empfohlener Alternativweg für Kernel 6.x:** Nouveau + Firmware (stabiler und wartungsarm).

## Verwendung

```bash
sudo curl -L -o /usr/local/bin/nvidia-340xx-installer \
  https://raw.githubusercontent.com/nobody55555/nvidia-340xx-debian/main/nvidia-340xx-installer.sh

sudo chmod +x /usr/local/bin/nvidia-340xx-installer
sudo nvidia-340xx-installer
```
