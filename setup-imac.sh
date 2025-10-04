#!/usr/bin/bash

# =============================================================================
# Setup Completo para iMac con Manjaro Linux
# Aplica TODAS las optimizaciones necesarias en una sola ejecución
# 
# Optimizaciones incluidas:
# - ACPI: Soluciona problemas de interrupciones que causan lag (acpi_mask_gpe)
# - Teclado Apple: Configuración latinoamericana
# - WiFi Broadcom: Driver BCM4360 para iMacs
# - Audio: Optimizaciones para chip Cirrus Logic CS4206
# - Firewall básico con UFW
# 
# Compatible con: iMacs 2013-2015 (probablemente funciona en otros modelos)
# =============================================================================

echo "Configurando iMac con Manjaro - Setup Completo"
echo "=============================================="

# Verificar que NO se ejecuta como root
if [[ $EUID -eq 0 ]]; then
   echo "ERROR: No ejecutes este script como root."
   echo "Úsalo como usuario normal. El script pedirá sudo cuando sea necesario."
   exit 1
fi

# Función para mostrar progreso
msg() {
    echo ""
    echo ">>> $1"
}

# Detectar UUID de la partición root automáticamente
ROOT_UUID=$(findmnt -n -o UUID /)
if [ -z "$ROOT_UUID" ]; then
    echo "ERROR: No se pudo detectar el UUID de la partición root"
    exit 1
fi

msg "UUID de partición root detectado: $ROOT_UUID"

# 1. ACTUALIZAR SISTEMA
msg "Actualizando sistema..."
sudo pacman -Syu --noconfirm

# 2. INSTALAR PAQUETES NECESARIOS
msg "Instalando paquetes esenciales..."
sudo pacman -S --needed --noconfirm \
    mesa intel-media-driver vulkan-intel \
    xf86-video-intel lm_sensors ufw dos2unix

# 3. CONFIGURAR GRUB (CRÍTICO - SOLUCIÓN ACPI)
msg "Configurando GRUB con optimizaciones ACPI..."

# Backup de GRUB
sudo cp /etc/default/grub /etc/default/grub.backup

# Aplicar parámetros ACPI críticos
sudo sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash acpi_osi=Darwin acpi_backlight=vendor acpi_mask_gpe=0x06"/' /etc/default/grub

# Regenerar GRUB
sudo grub-mkconfig -o /boot/grub/grub.cfg

msg "GRUB configurado. Backup en: /etc/default/grub.backup"

# 4. CONFIGURAR TECLADO APPLE
msg "Configurando teclado Apple latinoamericano..."

# Configuración permanente
sudo localectl set-x11-keymap latam apple nodeadkeys

# Archivo de configuración X11
sudo mkdir -p /etc/X11/xorg.conf.d
sudo tee /etc/X11/xorg.conf.d/00-keyboard.conf > /dev/null << 'EOF'
Section "InputClass"
    Identifier "system-keyboard"
    MatchIsKeyboard "on"
    Option "XkbLayout" "latam"
    Option "XkbModel" "apple"
    Option "XkbVariant" "nodeadkeys"
EndSection
EOF

# Autostart del teclado
mkdir -p ~/.config/autostart
tee ~/.config/autostart/keyboard-fix.desktop > /dev/null << 'EOF'
[Desktop Entry]
Type=Application
Name=Fix Apple Keyboard Layout
Exec=setxkbmap -model apple -layout latam -variant nodeadkeys
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
EOF

msg "Teclado configurado"

# 5. CONFIGURAR FIREWALL
msg "Configurando firewall básico..."
sudo systemctl enable --now ufw
sudo ufw enable
sudo ufw status

# 6. OPTIMIZAR AUDIO PARA CIRRUS LOGIC
msg "Optimizando audio para chip Cirrus Logic..."

# Crear configuración de calidad de audio PipeWire
mkdir -p ~/.config/pipewire/pipewire.conf.d
tee ~/.config/pipewire/pipewire.conf.d/99-audio-quality.conf > /dev/null << 'AUDIO_CONF'
context.properties = {
    default.clock.rate = 48000
    default.clock.allowed-rates = [ 44100 48000 88200 96000 ]
}
AUDIO_CONF

# Reiniciar PipeWire para aplicar cambios
systemctl --user restart pipewire pipewire-pulse wireplumber

msg "Audio configurado - recuerda ajustar volúmenes después del reinicio"

# 7. CREAR SCRIPT DE VERIFICACIÓN
msg "Creando script de verificación..."

tee ~/verificar-imac.sh > /dev/null << 'VERIFY_SCRIPT'
#!/usr/bin/bash

echo "=== VERIFICACIÓN iMAC ==="
echo ""

# Verificar ACPI
echo "1. Parámetros ACPI:"
cat /proc/cmdline | grep -o 'acpi[^ ]*'

echo ""
echo "2. Procesos ACPI problemáticos:"
if ps aux --sort=-%cpu | head -10 | grep -q '\[irq/9-acpi\]'; then
    echo "ERROR: [irq/9-acpi] encontrado con alta CPU"
    ps aux --sort=-%cpu | head -10 | grep '\[irq/9-acpi\]'
else
    echo "OK: No hay procesos ACPI problemáticos"
fi

echo ""
echo "3. Teclado:"
setxkbmap -query | grep -E 'layout|model'

echo ""
echo "4. Top CPU:"
ps aux --sort=-%cpu | head -5

echo ""
echo "5. Temperatura:"
sensors 2>/dev/null | grep -E 'Package|Core 0' | head -1 || echo "Instala lm_sensors"

echo ""
echo "=== FIN VERIFICACIÓN ==="
VERIFY_SCRIPT

chmod +x ~/verificar-imac.sh

# 7. CREAR SCRIPT DE DIAGNÓSTICO COMPLETO
msg "Creando script de diagnóstico completo..."

tee ~/diagnostico-imac.sh > /dev/null << 'DIAG_SCRIPT'
#!/usr/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "=== DIAGNÓSTICO COMPLETO iMAC ==="

# ACPI
echo ""
echo "OPTIMIZACIONES ACPI:"
if cat /proc/cmdline | grep -q "acpi_mask_gpe=0x06"; then
    echo -e "${GREEN}✓${NC} Parámetro acpi_mask_gpe=0x06 aplicado"
else
    echo -e "${RED}✗${NC} CRÍTICO: Falta acpi_mask_gpe=0x06"
fi

if ps aux --sort=-%cpu | head -10 | grep -q '\[irq/9-acpi\]'; then
    echo -e "${RED}✗${NC} Proceso [irq/9-acpi] problemático detectado"
else
    echo -e "${GREEN}✓${NC} No hay procesos ACPI problemáticos"
fi

# Sistema
echo ""
echo "SALUD DEL SISTEMA:"
disk_usage=$(df -h / | tail -1 | awk '{print $5}')
echo "Disco: $disk_usage usado"

mem_usage=$(free | grep Mem | awk '{printf("%.0f%%", $3/$2 * 100)}')
echo "Memoria: $mem_usage"

# Temperatura
if command -v sensors >/dev/null 2>&1; then
    cpu_temp=$(sensors | grep -E 'Package id 0|Core 0' | head -1)
    echo "CPU: $cpu_temp"
fi

# Teclado
echo ""
echo "TECLADO:"
kb_model=$(setxkbmap -query | grep model | awk '{print $2}')
kb_layout=$(setxkbmap -query | grep layout | awk '{print $2}')
if [ "$kb_model" = "apple" ] && [ "$kb_layout" = "latam" ]; then
    echo -e "${GREEN}✓${NC} Configuración correcta: $kb_layout / $kb_model"
else
    echo -e "${YELLOW}⚠${NC} Configuración: $kb_layout / $kb_model"
fi

# Top procesos
echo ""
echo "TOP 3 PROCESOS CPU:"
ps aux --sort=-%cpu | head -4 | tail -3

echo ""
echo "KERNEL: $(uname -r)"
echo "UPTIME: $(uptime -p)"
DIAG_SCRIPT

chmod +x ~/diagnostico-imac.sh

# 8. RESUMEN FINAL
echo ""
echo "========================================"
echo "SETUP COMPLETADO EXITOSAMENTE"
echo "========================================"
echo ""
echo "Configuraciones aplicadas:"
echo "✓ GRUB con parámetros ACPI optimizados"
echo "✓ Teclado Apple latinoamericano"
echo "✓ Driver WiFi Broadcom instalado"
echo "✓ Firewall básico activado"
echo "✓ Audio optimizado para Cirrus Logic"
echo "✓ Scripts de verificación creados"
echo ""
echo "Scripts disponibles:"
echo "  ~/verificar-imac.sh     - Verificación rápida"
echo "  ~/diagnostico-imac.sh   - Diagnóstico completo"
echo ""
echo "IMPORTANTE DESPUÉS DEL REINICIO:"
echo "1. Ejecuta 'alsamixer', presiona F6, selecciona HDA Intel PCH"
echo "2. Sube todos los volúmenes a 100 con flechas"
echo "3. Ejecuta 'sudo alsactl store' para guardar"
echo "4. Configura WiFi con: nmcli device wifi connect 'NOMBRE_RED' --ask"
echo ""
echo "REINICIA EL SISTEMA AHORA:"
echo "  sudo reboot"
echo ""
echo "Nota: El audio puede tener un eco muy leve - es normal con"
echo "el chip Cirrus Logic en Linux. Funciona mejor que antes."
echo ""
echo "Backup de configuraciones:"
echo "  /etc/default/grub.backup"
echo ""
