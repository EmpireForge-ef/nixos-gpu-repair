# GPU Repair Guide - EmpireForge

> Persönlicher Workflow und Wissensbasis für AMD GPU Diagnose und Reparatur unter NixOS.
> Begleitend zum YouTube Repair-Channel und Open Source Vulkan-basierten Diagnose-Tool.

## Inhaltsverzeichnis

1. [Grundlagen-Vokabular](#grundlagen-vokabular)
2. [Repair-Bench Setup](#repair-bench-setup)
3. [Diagnose-Workflow](#diagnose-workflow)
4. [Tools-Übersicht](#tools-übersicht)
5. [Typische Defekte und Lösungen](#typische-defekte-und-lösungen)
6. [VBIOS-Reparatur](#vbios-reparatur)
7. [NixOS Configuration](#nixos-configuration)
8. [Troubleshooting](#troubleshooting)

---

## Grundlagen-Vokabular

### PCIe (PCI Express)

Der Steckplatz und das Protokoll für die Verbindung zwischen GPU und Mainboard.

**Speed (Generationen):**
- Gen1: 2.5 GT/s
- Gen2: 5 GT/s
- Gen3: 8 GT/s (RX 400/500/Vega Serie)
- Gen4: 16 GT/s (RX 5000/6000 Serie)
- Gen5: 32 GT/s (aktuelle High-End)

**Width (Lanes):**
- x1, x4, x8, x16 - parallele Datenleitungen
- Mehr Lanes = mehr Bandbreite
- Karten signalisieren ihre Lane-Anforderung an den Slot

**Wichtig:** "Link Degradation" (z.B. Gen3 x16 läuft nur als Gen1 x4) deutet auf PCIe-Probleme hin - kalte Lötstellen, verschmutzte Kontakte oder Signalprobleme.

### Config Space

"Steckbrief" jedes PCIe-Geräts. Enthält:
- Vendor/Device ID
- Geräteklasse
- Adressbereich-Anforderungen
- Unterstützte Features

Lesbar via `lspci` - wenn nicht lesbar oder alles 0xFF: Karte antwortet nicht auf PCIe-Anfragen (meist Power/Core defekt).

### BARs (Base Address Registers)

Speicheradressen die das System der GPU zuweist. GPU sagt "ich brauche X MB Adressraum", System weist zu.

Sichtbar in dmesg:
```
pci 0000:01:00.0: BAR 0 [mem 0xe0000000-0xefffffff 64bit pref]
```

Wenn BARs nicht zugewiesen werden können → Hardware-Problem.

### DevSta (Device Status)

PCIe-Gesundheits-Status:
- `CorrErr` - Correctable Errors (System konnte korrigieren, aber Hinweis auf Probleme)
- `NonFatalErr` - Schwerwiegende aber nicht-fatale Fehler
- `FatalErr` - Fatale Fehler (Karte stirbt)
- `UnsupReq` - Unsupported Request (Karte versteht Standard-Anfragen nicht)

`+` = Flag gesetzt (Problem), `-` = okay.

### VBIOS (Video BIOS)

Das "Betriebssystem" der GPU. Gespeichert im EEPROM/SPI-Flash-Chip auf der Karte. Enthält:
- GPU-Taktfrequenzen
- VRAM-Timings
- Spannungen
- Lüfterkurven
- Power Limits
- Display-Output-Konfiguration
- Init-Sequenz

Ohne funktionierendes VBIOS weiß die GPU nicht wie sie sich verhalten soll.

### EEPROM / SPI-Flash

Der physische Speicher-Chip auf der GPU der das VBIOS hält. Meist SOIC-8 Package, beschriftet z.B. mit:
- Winbond W25Q40/W25Q80
- Macronix MX25L4006
- GigaDevice GD25Q40

Keine Batterie nötig (non-volatile). Anders als Mainboard-BIOS (Flash + Batterie-gepufferter CMOS).

### vfio-pci

"Quarantäne-Treiber" der die GPU claimed ohne sie zu initialisieren. Nützlich für Repair-Tests - System bootet auch mit defekter Karte ohne Crash.

### Mining-Karten Besonderheiten

Warum häufig VBIOS-Probleme:
1. **24/7 Volllast über Jahre** - alle Komponenten degradiert
2. **EEPROM Wear** - viele Mining-Mods = viele Flash-Zyklen
3. **Hitze** - Flash-Bits können "bit-rotten"
4. **Stromausfälle** während BIOS-Mod-Flashvorgängen
5. **Schlechte/falsche Mods** geflasht

**BIOS-Mods für Mining typisch:**
- Memory Timings strammer (mehr Hashrate)
- Power Limits reduzieren (Strom sparen)
- Aggressive Lüfterkurven
- Display-Outputs deaktivieren

---

## Repair-Bench Setup

### Hardware

- **Mainboard** mit iGPU-Support (für stabilen Display-Output)
- **Display via iGPU** angeschlossen (nicht über Test-PCIe-Slot!)
- **PCIe x16 Slot** für zu testende GPUs
- **Heißluftstation** Yihua 959D
- **Lötstation** + diverse Werkzeuge
- **Multimeter** für elektrische Diagnose

### Software-Stack

- **NixOS** als Betriebssystem (reproduzierbar, deklarativ)
- **vfio-pci** für sichere Karten-Tests
- **Sunshine** für Remote-Zugriff von Main-Workstation
- **OBS** auf Main-Workstation für Recording

### Empfohlene Hardware-Tools (für VBIOS-Reparatur)

- **CH341A USB Programmer** (~6€) - Hardware-Flash für korrupte VBIOS
- **SOIC-8 Test Clip** (~5€) - Direkt auf Chip aufklemmen ohne Auslöten
- **flashrom** Software (in NixOS verfügbar)

---

## Diagnose-Workflow

### 1. Erste Karte einbauen

**WICHTIG:** Display NIE über die zu testende Karte anschließen! Immer iGPU für Display nutzen, sonst verlierst du Bild wenn Karte defekt.

```bash
# Nach Boot: Wird Karte überhaupt erkannt?
lspci | grep -i vga
```

Erwartung: Sowohl iGPU als auch dGPU sollten gelistet sein.

### 2. PCIe-Status prüfen

```bash
# Vollständige Informationen (BUS-ID anpassen!)
sudo lspci -vvv -s 01:00.0 | grep -A 3 "LnkSta\|DevSta"
```

**Was zu prüfen ist:**
- `LnkSta` - Speed und Width (sollte spezifikationsgemäß sein)
- `DevSta` - CorrErr/UnsupReq als Warnsignal
- Keine `FatalErr+`

### 3. Boot-Log analysieren

```bash
# Wurde Karte erkannt und initialisiert?
sudo dmesg | grep -i "pcieport\|pci_bus\|amdgpu"

# Errors im aktuellen Boot
journalctl -b -p err

# Spezifisch zur Karte
journalctl -b | grep -i 01:00.0
```

### 4. Config Space dumpen

```bash
# Vollständiger Hex-Dump
sudo lspci -xxx -s 01:00.0

# Wenn alles 0xFF: Karte antwortet nicht (totaler Defekt)
```

### 5. VBIOS-Check

```bash
# Mit amdvbflash (von AMD herunterladen, nicht in NixOS-Repo)
sudo ./amdvbflash4-104E -i
sudo ./amdvbflash4-104E -ai 0

# Versuch VBIOS auszulesen
sudo ./amdvbflash4-104E -s 0 backup.rom
```

**Alternativ via sysfs:**
```bash
# amdgpu muss gebunden sein
echo 1 | sudo tee /sys/bus/pci/devices/0000:01:00.0/rom
sudo cat /sys/bus/pci/devices/0000:01:00.0/rom > vbios_dump.rom
echo 0 | sudo tee /sys/bus/pci/devices/0000:01:00.0/rom

# Größe checken (sollte ~256KB sein)
ls -la vbios_dump.rom
```

### 6. Treiber-Binding Tests

```bash
# Live-Switch zwischen vfio-pci und amdgpu (kein Reboot!)
# Zu amdgpu wechseln (Karte aktiv testen)
echo "0000:01:00.0" | sudo tee /sys/bus/pci/drivers/vfio-pci/unbind
echo "0000:01:00.0" | sudo tee /sys/bus/pci/drivers/amdgpu/bind

# Zurück zu vfio-pci (Karte "parken")
echo "0000:01:00.0" | sudo tee /sys/bus/pci/drivers/amdgpu/unbind
echo "0000:01:00.0" | sudo tee /sys/bus/pci/drivers/vfio-pci/bind
```

Während du bindest: `dmesg -w` in zweitem Terminal beobachten was passiert.

---

## Tools-Übersicht

### lspci

Universelles PCI-Informationstool.

```bash
lspci                          # Liste aller PCI-Devices
lspci -nn                      # Mit Vendor:Device IDs
lspci -tv                      # Tree-View
lspci -vvv -s 01:00.0          # Details für spezifisches Device
lspci -xxx -s 01:00.0          # Config Space Hex-Dump
```

### dmesg / journalctl

Kernel-Messages und Logs.

```bash
sudo dmesg                     # Kernel-Buffer
sudo dmesg -w                  # Live verfolgen
journalctl -b                  # Aktueller Boot
journalctl -b -p err           # Nur Errors
journalctl -k                  # Kernel-Messages
```

### setpci

Raw PCI-Config-Reads.

```bash
sudo setpci -s 01:00.0 CAP_EXP+12.W   # Link Status
sudo setpci -s 01:00.0 0x00.l         # Vendor/Device ID
```

### amdvbflash

AMD's VBIOS-Tool (nicht in NixOS-Repos, separat herunterladen).

```bash
sudo ./amdvbflash -i           # Liste erkannte GPUs
sudo ./amdvbflash -ai 0        # Adapter Info
sudo ./amdvbflash -s 0 out.rom # VBIOS Backup
sudo ./amdvbflash -p 0 new.rom # VBIOS schreiben
sudo ./amdvbflash -f -p 0 new.rom  # Force-Write
sudo ./amdvbflash -cf 0 new.rom    # Verify
```

### flashrom (Hardware-Flash mit CH341A)

```bash
# Chip identifizieren
sudo flashrom -p ch341a_spi

# VBIOS auslesen (immer BACKUP machen!)
sudo flashrom -p ch341a_spi -r vbios_backup.bin

# VBIOS schreiben
sudo flashrom -p ch341a_spi -w neues_vbios.bin

# Schreibvorgang verifizieren
sudo flashrom -p ch341a_spi -v neues_vbios.bin
```

### Test-Tools (für funktionsfähige Karten)

```bash
# Generelle GPU-Info
glxinfo | grep "OpenGL renderer"
vulkaninfo --summary

# Live GPU-Monitor
radeontop

# Sensoren
sensors

# Benchmark
glmark2

# OpenCL Test
clinfo
```

---

## Typische Defekte und Lösungen

### Defekt-Diagnose-Matrix

| Symptom | Wahrscheinliche Ursache | Lösung |
|---------|------------------------|---------|
| Nicht in `lspci` sichtbar | Power-Stage/Core tot, PCIe-Interface defekt | Hardware-Reparatur (VRM, Reflow) |
| Config-Space 0xFF | Selbe wie oben | Hardware-Reparatur |
| Link Speed degraded | PCIe-Lane-Probleme, kalte Lötstellen | Reflow am PCIe-Connector |
| `amdgpu` lädt nicht | VBIOS korrupt, VRAM/Core Init Fail | VBIOS-Flash, ggf. Reflow |
| `amdgpu` lädt, kein Display | DP/HDMI Anschluss defekt | Output-Port-Reparatur |
| Bildartefakte | VRAM-Defekt | VRAM-Chip reflowen/tauschen |
| System crasht unter Last | VRM/Power instabil | VRM-Reparatur, Kondensatoren |
| Reboot-Loop | Krass: VBIOS korrupt oder kurzschluss | VBIOS-Flash, elektrische Diagnose |
| Karte heiß ohne Last | Kurzschluss oder defekte VRM | Multimeter-Check, Schaltkreis-Analyse |

### Quick-Wins (häufige Mining-Karten Reparaturen)

1. **Reinigung + neue Wärmeleitpaste** - Oft reicht das schon
2. **Lüfter-Tausch** - Standard-Verschleißteil
3. **VBIOS-Reflash** - Mining-Mods rückgängig
4. **Re-Pasting von VRM-Bereich** - Hotspot-Probleme
5. **Reflow** - Kalte Lötstellen durch thermische Zyklen

---

## VBIOS-Reparatur

### Methode 1: Software-Flash (amdvbflash)

**Voraussetzung:** Karte muss soweit booten dass amdgpu-Treiber lädt.

```bash
# 1. Karte zu amdgpu binden
echo "0000:01:00.0" | sudo tee /sys/bus/pci/drivers/vfio-pci/unbind
echo "0000:01:00.0" | sudo tee /sys/bus/pci/drivers/amdgpu/bind

# 2. Status prüfen
sudo ./amdvbflash4-104E -i

# 3. WICHTIG: Backup vom aktuellen VBIOS
sudo ./amdvbflash4-104E -s 0 backup_$(date +%Y%m%d_%H%M).rom

# 4. Hash der neuen ROM verifizieren
md5sum neues_vbios.rom

# 5. Flashen (mit Force falls nötig)
sudo ./amdvbflash4-104E -f -p 0 neues_vbios.rom

# 6. Verifizieren
sudo ./amdvbflash4-104E -cf 0 neues_vbios.rom

# 7. System reboot, dann testen
```

### Methode 2: Hardware-Flash (CH341A)

**Wenn Software-Flash fehlschlägt** oder Karte nicht weit genug bootet.

**Setup:**
1. Karte ausbauen, von Stromversorgung trennen
2. Kühler entfernen (Wärmeleitpaste, Schrauben)
3. VBIOS-Chip identifizieren (kleiner SOIC-8 nahe PCIe oder Display-Outputs)
4. Pin 1 des Chips finden (markiert mit Punkt oder Abschrägung)
5. SOIC-8 Clip aufklemmen (Pin 1 muss matchen!)
6. Clip an CH341A anschließen
7. CH341A via USB an PC

**Flash-Prozess:**
```bash
# Chip identifizieren
sudo flashrom -p ch341a_spi

# IMMER zuerst Backup!
sudo flashrom -p ch341a_spi -r current_vbios_backup.bin

# Falls Backup leer/korrupt: trotzdem mit neuem VBIOS überschreiben
sudo flashrom -p ch341a_spi -w neues_vbios.bin

# Verifizieren
sudo flashrom -p ch341a_spi -v neues_vbios.bin
```

### VBIOS-Quellen

- **techpowerup.com/vgabios** - Größte VBIOS-Datenbank
- **Hersteller-Support-Seiten** - Sapphire, MSI, ASUS direkt
- **Eigene Karten als Donor** - Wenn identische Karte mit intaktem VBIOS verfügbar

**Vor dem Flash:**
- Subsystem ID prüfen (muss zur Karte passen)
- VRAM-Hersteller-Support checken (im VBIOS-Info)
- UEFI-Support sollte vorhanden sein
- Hash verifizieren
- "Verified" Status bevorzugen über "Unverified"

---

## NixOS Configuration

### Repair-Bench Konfiguration

```nix
# /etc/nixos/repair-bench.nix
{ config, pkgs, ... }: {
  # Diagnose-Tools
  environment.systemPackages = with pkgs; [
    pciutils         # lspci, setpci
    usbutils         # lsusb
    lm_sensors       # Sensoren
    smartmontools    # Storage-Diagnose
    radeontop        # AMD GPU Monitor
    mesa-demos       # glxinfo, glxgears
    vulkan-tools     # vulkaninfo
    clinfo           # OpenCL Info
    glmark2          # Benchmark
    flashrom         # Hardware-Flash
    htop             # Process Monitor
    btop             # Bessere Alternative
    git
    vim
    tmux
  ];

  # AMDGPU für iGPU laden, dGPU für vfio-pci reservieren
  boot.kernelParams = [
    "amd_iommu=on"
    "iommu=pt"
    "amdgpu.ppfeaturemask=0xffffffff"
    # Beim Boot dGPU zu vfio-pci binden (PCI-ID anpassen!)
    # "vfio-pci.ids=1002:699f"  # Nach Bedarf aktivieren
  ];

  # Module
  boot.initrd.kernelModules = [ "vfio_pci" "vfio" "vfio_iommu_type1" ];
  boot.kernelModules = [ "kvm-amd" ];

  # User in nötige Groups
  users.users.empireforge.extraGroups = [ "wheel" "video" "input" ];

  # SSH für Remote-Zugriff
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
  };

  # Sunshine für GUI-Remote
  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
  };

  # uinput für Input-Forwarding
  boot.kernelModules = [ "uinput" ];
  services.udev.extraRules = ''
    KERNEL=="uinput", SUBSYSTEM=="misc", OPTIONS+="static_node=uinput", TAG+="uaccess", GROUP="input", MODE="0660"
  '';

  # AMD GPU Support
  hardware.opengl = {
    enable = true;
    driSupport = true;
    extraPackages = with pkgs; [
      rocmPackages.clr.icd
      amdvlk
    ];
  };
}
```

### Wichtige Kernel-Parameter

```
amdgpu.ppfeaturemask=0xffffffff  # Alle Power Features
amdgpu.ppfeaturemask=0x0         # PM deaktiviert (für stabile Tests)
amd_iommu=on iommu=pt            # IOMMU für vfio-pci
vfio-pci.ids=VENDOR:DEVICE       # Karte zu vfio-pci binden
amdgpu.dc=0                      # Display Core deaktivieren (Fallback)
```

---

## Troubleshooting

### Problem: System Reboot-Loop nach GPU-Einbau

**Ursache:** Defekte Karte crasht beim amdgpu-Treiber-Init.

**Lösung:**
1. GPU rausziehen, normal booten
2. NixOS-Config: `vfio-pci.ids=` für die Test-GPU-ID setzen
3. Rebuild und reboot
4. GPU einbauen, Karte ist gepartkt bei vfio-pci, kein Treiber-Crash

### Problem: Kein Display-Output nach amdgpu-Blacklist

**Ursache:** iGPU braucht auch amdgpu-Treiber.

**Lösung:** Nicht komplett blacklisten, sondern selektiv mit `vfio-pci.ids` arbeiten:
```nix
boot.kernelParams = [
  "vfio-pci.ids=1002:699f"  # Nur die spezifische Test-GPU
];
```
iGPU hat andere PCI-ID, bleibt funktional.

### Problem: amdvbflash zeigt "fail" beim Lesen

**Ursache:** VBIOS korrupt oder Flash-Chip defekt.

**Lösung:**
1. Mit Force-Flag versuchen: `sudo ./amdvbflash -f -p 0 new.rom`
2. Wenn das fehlschlägt: Hardware-Flash mit CH341A
3. Wenn Chip nicht antwortet: Chip-Tausch nötig (SOIC-8 mit Heißluft)

### Problem: Sunshine Input-Forwarding funktioniert nicht

**Ursache:** uinput-Permissions oder Wayland-Restriktion.

**Lösung:**
1. uinput-Modul laden und udev-Rule setzen (siehe NixOS Config oben)
2. Falls Wayland: X11-Session nutzen oder KMS-Capture in Sunshine

### Problem: Karte erkannt aber `amdgpu` lädt nicht

**Mögliche Ursachen:**
- VBIOS korrupt → VBIOS-Flash
- VRAM-Init scheitert → Reflow VRAM-Chips
- Power-Sequence-Problem → VRM/Caps checken

**Diagnose:**
```bash
sudo dmesg | grep -i amdgpu | grep -i "fail\|error\|timeout"
```

---

## Workflow-Zusammenfassung

```
Karte erhalten
    ↓
Optisch inspizieren (Brandspuren, fehlende Bauteile)
    ↓
Aufkleber/Modell identifizieren
    ↓
Karte einbauen (Display via iGPU!)
    ↓
lspci → wird erkannt?
    ├─ Nein → Hardware-Problem, Multimeter/Reflow
    └─ Ja → weiter
         ↓
    PCIe-Status checken (LnkSta, DevSta)
         ↓
    dmesg/journalctl analysieren
         ↓
    VBIOS-Check mit amdvbflash
         ├─ VBIOS okay → andere Defekt-Quelle suchen
         └─ VBIOS korrupt → VBIOS-Reparatur
                ↓
            Software-Flash versuchen
                ├─ Erfolg → testen, verkaufen
                └─ Fehler → Hardware-Flash mit CH341A
                        ├─ Erfolg → testen, verkaufen
                        └─ Fehler → EEPROM-Chip tauschen
```

---

## Karten-Tracking Template

Für jede Karte ein Eintrag in `cards/CARD_XXX.md`:

```markdown
# Card #001 - Sapphire Pulse RX 550 4GB

## Basisdaten
- **Modell:** Sapphire Pulse RX 550 4GB GDDR5
- **PN:** S88-2E367-002SA
- **Subsystem ID:** 1DA2:E367
- **Device ID:** 1002:699F
- **Chip:** Lexa PRO (Polaris 12)
- **Einkauf:** Konvolut 350€/25 = 14€/Stück
- **Datum:** 2026-05-19

## Defekt-Symptome
- Boot-Loop bei amdgpu-Init
- amdvbflash zeigt romsize 10000 fail
- PCIe DevSta: CorrErr+, UnsupReq+
- Diagnose: Korruptes VBIOS

## Reparatur-Versuche
- [ ] Software-Flash mit amdvbflash
- [ ] Hardware-Flash mit CH341A
- [ ] EEPROM-Tausch

## VBIOS verwendet
- File: 192322.rom
- Quelle: techpowerup.com (unverified)
- MD5: af1689df8dfb487d6371aab09ce53bac

## Ergebnis
- [ ] Repariert
- [ ] Nicht reparabel
- [ ] Als Spender genutzt

## Verkauf
- Verkaufspreis: __€
- Plattform: __
- Datum: __

## Notizen
```

---

## Ressourcen

- **VBIOS Datenbank:** https://www.techpowerup.com/vgabios/
- **AMD Tools:** https://www.amd.com/en/support
- **flashrom Wiki:** https://flashrom.org/
- **YouTube Channels zum Lernen:**
  - NorthridgeFix - Methodische Reparaturen
  - TronicsFix - GPU-fokussiert
  - The Card Guy - AMD-spezifisch
- **Communities:**
  - r/Amd
  - r/hardware
  - overclock.net VBIOS-Mod Forum

---

## Changelog

- **2026-05-19:** Initial version - erste Karte (RX 550), VBIOS-Diagnose-Workflow etabliert

---

*Built in public - Repair, Learn, Document. 🔨*
