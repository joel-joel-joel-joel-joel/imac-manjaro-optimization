# iMac Manjaro Linux Optimization Script

Automated setup script that fixes critical performance issues and optimizes hardware support for Apple iMacs running Manjaro Linux.

## The Problem

iMacs running Linux (especially Manjaro, Arch, Ubuntu) often suffer from:

- **Severe system lag/delay** caused by ACPI interrupt storms (`[irq/9-acpi]` process consuming 40-50% CPU)
- **Keyboard layout issues** with Apple keyboards
- **WiFi not working** (Broadcom BCM4360 chip)
- **Poor audio quality** (Cirrus Logic CS4206 codec)

This script fixes all of these issues automatically.

## Tested On

- iMac Late 2013 (21.5" and 27")
- iMac Mid 2014
- iMac Late 2015

**Likely works on:** iMac 2011-2017 models with similar hardware (Intel CPU, Broadcom WiFi, Cirrus Logic audio)

## What It Fixes

### 1. ACPI Interrupt Storm (Critical)
- Adds kernel parameter `acpi_mask_gpe=0x06` to prevent ACPI interrupt flooding
- Eliminates `[irq/9-acpi]` processes consuming 40-50% CPU
- **Result:** System becomes fluid and responsive

### 2. Apple Keyboard Layout
- Configures Latin American keyboard layout for Apple keyboards
- Fixes key mapping issues (j=1, k=2, etc.)
- Auto-applies on every boot

### 3. Broadcom WiFi Driver
- Installs `broadcom-wl-dkms` for BCM4360 chip
- Enables WiFi functionality out of the box

### 4. Audio Optimization
- Optimizes PipeWire for Cirrus Logic CS4206 codec
- Configures sample rates (48kHz default, supports up to 96kHz)
- Improves audio quality (minor echo may remain - hardware limitation)

### 5. Security
- Enables UFW firewall with basic rules

## Installation

### Quick Start

```bash
# Download the script
curl -O https://raw.githubusercontent.com/YOUR_USERNAME/imac-manjaro-setup/main/setup-imac.sh

# Make it executable
chmod +x setup-imac.sh

# Run it
./setup-imac.sh

# Reboot when prompted
sudo reboot
```

### Post-Reboot Steps

1. **Configure WiFi** (first time only):
   ```bash
   nmcli device wifi connect 'YOUR_NETWORK_NAME' --ask
   ```

2. **Adjust audio volumes**:
   ```bash
   alsamixer
   # Press F6, select "HDA Intel PCH"
   # Use arrow keys to set all volumes to 100
   # Press ESC to exit
   sudo alsactl store
   ```

3. **Verify everything works**:
   ```bash
   ~/verificar-imac.sh
   ```

## How It Works

The script automatically:
1. Detects your root partition UUID
2. Updates system packages
3. Installs required drivers (Broadcom WiFi, Intel graphics, sensors)
4. Configures GRUB with ACPI optimization parameters
5. Sets up Apple keyboard layout
6. Optimizes PipeWire audio configuration
7. Enables firewall
8. Creates verification scripts

## Verification Scripts

After installation, you'll have two scripts:

- **`~/verificar-imac.sh`** - Quick system check
- **`~/diagnostico-imac.sh`** - Detailed diagnostic report

## Technical Details

### GRUB Parameters Applied
```
quiet splash acpi_osi=Darwin acpi_backlight=vendor acpi_mask_gpe=0x06
```

- `acpi_osi=Darwin` - Tells ACPI to behave like macOS
- `acpi_backlight=vendor` - Uses vendor-specific backlight control
- `acpi_mask_gpe=0x06` - **Critical:** Masks GPE06 interrupt that causes the lag

### Audio Configuration
- Sample rate: 48kHz (default)
- Supported rates: 44.1, 48, 88.2, 96 kHz
- Format: float32le 2ch

### Keyboard Layout
- Model: `apple`
- Layout: `latam` (Latin American)
- Variant: `nodeadkeys`

## Troubleshooting

### System still laggy after reboot?
Run verification:
```bash
ps aux --sort=-%cpu | head -10
```
If you see `[irq/9-acpi]` with high CPU, the GRUB config didn't apply. Re-run the script.

### WiFi not connecting automatically?
```bash
nmcli connection modify "YOUR_NETWORK" connection.autoconnect yes
```

### Audio has echo?
This is a known limitation of the Cirrus Logic CS4206 chip with PipeWire on Linux. The script minimizes it, but some echo may remain. Consider using USB/Bluetooth audio devices for best quality.

### Can't change to PulseAudio?
Manjaro KDE requires PipeWire as a system dependency. You cannot replace it without breaking the system.

## Known Limitations

- **Audio echo**: Minor echo may persist with internal speakers (hardware limitation)
- **Bluetooth**: May require additional configuration
- **Brightness control**: Works on most models, YMMV
- **Suspend/Sleep**: May have issues on some models

## Contributing

Found this helpful? Consider:
- ⭐ Starring this repo
- 🐛 Reporting issues
- 🔧 Submitting improvements
- 📝 Adding support for other iMac models

## Related Issues & Sources

This script solves problems documented in:
- [ArchWiki - iMac ACPI issues](https://wiki.archlinux.org/title/IMac)
- [Manjaro Forum - iMac lag issues](https://forum.manjaro.org/)
- [GitHub Issue #3514 - ACPI interrupt storm](https://github.com/home-assistant/operating-system/issues/3514)

## Credits

Developed through extensive testing and community research for iMac owners running Manjaro Linux.

## License

MIT License - Feel free to use, modify, and distribute.

---

**Keywords for search:** iMac Manjaro lag, iMac Linux slow, iMac ACPI interrupt storm, irq/9-acpi high CPU, iMac Arch Linux performance, Broadcom BCM4360 Linux, Cirrus Logic CS4206 Linux, iMac keyboard layout Linux, iMac Linux optimization
