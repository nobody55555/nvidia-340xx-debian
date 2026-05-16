#!/bin/bash
# =============================================================================
#   NVIDIA Legacy 340xx Installer für Debian Bookworm – VERSION 2.2
#   Production-Ready | Kernel-Check | Idempotent
#   Für GeForce 8/9 Serie (z. B. 9500 GT / G96)
# =============================================================================

set -o pipefail
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    clear
    echo -e "${BLUE}"
    cat << "EOF"
   _   _ _   _ ____  _____   ____  _____  _    _ 
  | \ | | | | |  _ \| ____| / ___|| ____|| |  | |
  |  \| | | | | |_) |  _|   \___ \|  _|  | |  | |
  | |\  | |_| |  _ <| |___   ___) | |___ | |__| |
  |_| \_|_____|_| \_\_____| |____/|_____|\____/ 
          Legacy 340xx Driver Installer v2.2
EOF
    echo -e "${NC}"
    echo -e "\( {YELLOW}Dein sicherer NVIDIA 340xx-Builder für Bookworm \){NC}"
    echo "========================================================"
    echo
}

print_step() { echo -e "${GREEN}▶ Schritt $1: $2${NC}"; }
print_success() { echo -e "${GREEN}✓ $1${NC}"; }
print_warning() { echo -e "${YELLOW}⚠ $1${NC}"; }
print_error() { echo -e "${RED}✗ $1${NC}"; }

ask_continue() {
    echo
    echo -e "\( {YELLOW}Fortfahren? (j/N) \){NC}"
    read -r answer
    [[ "\( answer" =\~ ^[Jj] \) ]] || { echo -e "\( {RED}Abbruch durch Benutzer. \){NC}"; exit 1; }
}

[[ $EUID -eq 0 ]] || { print_error "Muss als root ausgeführt werden! → sudo $0"; exit 1; }

print_header

print_step 0 "Kernel-Version prüfen"
KERNEL_MAJOR=$(uname -r | cut -d. -f1)
KERNEL_FULL=$(uname -r)
print_warning "Erkannter Kernel: ${KERNEL_FULL}"

if [ "$KERNEL_MAJOR" -ge 6 ]; then
    print_error "Kernel 6.x oder neuer erkannt!"
    print_error "Der 340.108 Treiber baut zwar, aber das Kernel-Modul lässt sich"
    print_error "auf Kernel 6.x+ in der Regel nicht laden."
    echo
    print_warning "Empfohlener Weg: Nouveau + Firmware"
    echo -e "\( {YELLOW}Trotzdem fortfahren? (j/N) \){NC}"
    read -r answer
    if [[ ! "\( answer" =\~ ^[Jj] \) ]]; then
        echo -e "\( {GREEN}Skript beendet. \){NC}"
        exit 0
    fi
fi

print_step 1 "Build-Tools installieren"
apt update && apt install -y pbuilder linux-headers-amd64 build-essential fakeroot devscripts
print_success "Fertig"
ask_continue

print_step 2 "Sid-Source-Repos temporär hinzufügen"
echo "deb-src http://deb.debian.org/debian sid main contrib non-free non-free-firmware" > /etc/apt/sources.list.d/sid-src.list
apt update
print_success "Fertig"
ask_continue

print_step 3 "Source-Pakete herunterladen"
mkdir -p \~/nvidia-340xx \~/nvidia-settings
cd \~/nvidia-340xx && apt source --download-only nvidia-legacy-340xx-driver
cd \~/nvidia-settings && apt source --download-only nvidia-settings-legacy-340xx
print_success "Fertig"
ask_continue

print_step 4 "Sid-Quellen entfernen"
rm -f /etc/apt/sources.list.d/sid-src.list
apt update
print_success "Fertig"
ask_continue

print_step 5 "pbuilder-Umgebung"
pbuilder create --distribution bookworm --architecture amd64 --mirror http://deb.debian.org/debian 2>/dev/null || pbuilder update
print_success "Fertig"
ask_continue

print_step 6 "Driver bauen"
cd \~/nvidia-340xx
DSC=$(ls nvidia-graphics-drivers-legacy-340xx_340.108-*.dsc 2>/dev/null | head -n1)
sudo pbuilder build "$DSC"
print_success "Fertig"
ask_continue

print_step 7 "nvidia-settings bauen"
cd \~/nvidia-settings
DSC_SET=$(ls nvidia-settings-legacy-340xx_340.108-*.dsc 2>/dev/null | head -n1)
sudo pbuilder build "$DSC_SET"
print_success "Fertig"
ask_continue

print_step 8 "Lokales Repo erstellen"
cd /var/cache/pbuilder/result
dpkg-scanpackages -m . > Packages
echo "deb [trusted=yes] file:/var/cache/pbuilder/result ./" > /etc/apt/sources.list.d/nvidia-340xx-local.list
apt update
print_success "Fertig"
ask_continue

print_step 9 "Treiber installieren"
apt install -y nvidia-legacy-340xx-driver nvidia-settings-legacy-340xx
print_success "Fertig"
ask_continue

print_step 10 "Nouveau blacklisten + Xorg konfigurieren"
echo "blacklist nouveau" > /etc/modprobe.d/blacklist-nouveau.conf
update-initramfs -u

cat > /etc/X11/xorg.conf << EOF
Section "Device"
    Identifier     "Device0"
    Driver         "nvidia"
    VendorName     "NVIDIA Corporation"
EndSection

Section "ServerFlags"
    Option         "IgnoreABI" "1"
EndSection
EOF

print_success "Nouveau blockiert"
print_success "Xorg-Konfiguration angelegt"

print_header
echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗"
echo -e "║           🎉 INSTALLATION ERFOLGREICH ABGESCHLOSSEN!       ║"
echo -e "╚════════════════════════════════════════════════════════════╝${NC}"
echo
echo -e "\( {YELLOW}Nächster Schritt: \){NC} Rebooten und testen"
echo "   nvidia-smi"
echo "   glxinfo | grep \"OpenGL renderer\""
echo
echo -e "\( {BLUE}Jetzt sofort rebooten? (j/N) \){NC}"
read -r reboot_now
if [[ "\( reboot_now" =\~ ^[Jj] \) ]]; then
    echo -e "\( {GREEN}Reboot in 3 Sekunden... \){NC}"
    sleep 3
    reboot
else
    echo -e "\( {GREEN}Fertig! Reboot später mit 'reboot' \){NC}"
fi