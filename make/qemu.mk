# ============================================================================
# 22. QEMU - PROFILE URUCHOMIENIOWE
# ============================================================================
#
# Cele `make runuefi-virtio` i `make run-installed` uruchamiaja pelny, aktualny stos
# VirtIO Bursztyn OS:
#   - VirtIO-BLK
#   - VirtIO-NET
#   - VirtIO-RNG
#   - VirtIO-GPU 2D / virtio-vga
#   - VirtIO-INPUT (klawiatura + mysz)
#
# Cele *-legacy uruchamiaja system bez VirtIO:
#   - SATA AHCI
#   - Intel E1000
#   - STD VGA / Bochs VBE (oraz GOP podczas startu UEFI)
#   - domyslne PS/2 QEMU
#
# QEMU_DISPLAY_ARGS pozostaje puste domyslnie, aby Makefile nie wymagal GTK.
# Przydatny wariant developerski:
#   make runuefi-virtio QEMU_DISPLAY_ARGS="-display gtk,zoom-to-fit=off"
#

BURSZTYN_VIDEO_MODE ?= 1280x720
ifneq ($(filter 800x600 1024x768 1280x720 1280x800 1366x768 1600x900 1920x1080 2560x1440 3440x1440 3840x2160,$(BURSZTYN_VIDEO_MODE)),$(BURSZTYN_VIDEO_MODE))
$(error Unsupported BURSZTYN_VIDEO_MODE)
endif
BURSZTYN_REFRESH_HZ ?= 60
ifneq ($(filter 60 120 144 165 240,$(BURSZTYN_REFRESH_HZ)),$(BURSZTYN_REFRESH_HZ))
$(error BURSZTYN_REFRESH_HZ musi byc jedna z wartosci: 60, 120, 144, 165, 240)
endif

QEMUACCEL ?= tcg,thread=single
QEMU_ACCEL ?= $(QEMUACCEL)
QEMU_RAM ?= 2G
QEMU_SMP ?= 1
QEMUDISPLAYARGS ?= $(if $(strip $(QEMU_DISPLAY_ARGS)),$(QEMU_DISPLAY_ARGS),-display sdl)
# SDL2 (-display sdl) przy aktywnym IBus (XMODIFIERS=@im=ibus) oddaje klawisze tekstowe metodzie wprowadzania:
# dla AltGr+litera IBus zatwierdza gotowy znak (SDL_TEXTINPUT), a SDL NIE wysyla SDL_KEYDOWN litery. QEMU
# przekazuje gosciowi wylacznie KEYDOWN/KEYUP, wiec system dostawal sam AltGr bez litery (brak ą ć ę ł ń ó ś ź ż).
# Odciecie IBus tylko dla procesow uruchamianych przez make (nieistniejacy adres) przywraca surowe klawisze;
# pulpit hosta nadal uzywa IBus. Diagnoza: narzedzia/sdl_ime_probe.py. Wylaczenie: make QEMU_SDL_BEZ_IME=0 ...
QEMU_SDL_BEZ_IME ?= 1
ifeq ($(QEMU_SDL_BEZ_IME),1)
export IBUS_ADDRESS := unix:path=/nonexistent/bursztyn-qemu-bez-ibus
endif
QEMU_VIRTIO_XRES ?= 1280
QEMU_VIRTIO_YRES ?= 720

# Kontroler dzwieku GOSCIA: hda (domyslnie, wszystkie profile) albo ac97 - wylacznie do rozwoju sterownika AC97
# (np. make QEMU_GUEST_AUDIO=ac97 run-installed). AC97 zajmuje slot HDA; nigdy oba naraz.
QEMU_GUEST_AUDIO ?= hda
ifeq ($(QEMU_GUEST_AUDIO),ac97)
QEMU_GUEST_AUDIO_ARGS := -device AC97,audiodev=snd
else ifeq ($(QEMU_GUEST_AUDIO),hda)
QEMU_GUEST_AUDIO_ARGS := -device intel-hda -device hda-output,audiodev=snd
else
$(error QEMU_GUEST_AUDIO musi byc hda albo ac97)
endif

QEMUBASEARGS ?= \
	-machine pc,hpet=on \
	-cpu max \
	-accel $(QEMUACCEL) \
	-smp $(QEMU_SMP) \
	-m $(QEMU_RAM) \
	-audiodev alsa,id=snd \
	$(QEMU_GUEST_AUDIO_ARGS) \
	-serial stdio \
	$(QEMUDISPLAYARGS)

QEMU_BASE_ARGS := $(QEMUBASEARGS)

# Podsystem pamieci masowej QEMU
QEMU_DISK_DRIVE_FOR = -drive id=disk,file=$(1),format=raw,if=none
QEMU_DISK_DRIVE := $(call QEMU_DISK_DRIVE_FOR,$(VIRTUAL_DISK))
QEMU_VIRTIO_BLK := -device virtio-blk-pci,drive=disk,disable-legacy=on
QEMU_VIRTIO_BLK_BOOT := -device virtio-blk-pci,drive=disk,disable-legacy=on,bootindex=1

QEMU_AHCI_DISK := -device ich9-ahci,id=ahci -device ide-hd,drive=disk,bus=ahci.0,unit=0
QEMU_AHCI_DISK_BOOT := -device ich9-ahci,id=ahci -device ide-hd,drive=disk,bus=ahci.0,unit=0,bootindex=1

# Wspolne urzadzenia VirtIO (poza dyskiem)
QEMU_VIRTIO_COMMON_ARGS := \
	-netdev user,id=n1 \
	-device virtio-net-pci,netdev=n1,disable-legacy=on \
	-object rng-builtin,id=rng0 \
	-device virtio-rng-pci,rng=rng0,disable-legacy=on \
	-vga none \
	-device virtio-vga,disable-legacy=on,xres=$(QEMU_VIRTIO_XRES),yres=$(QEMU_VIRTIO_YRES) \
	-device virtio-keyboard-pci \
	-device virtio-mouse-pci \
	-device virtio-tablet-pci

# Wskaznik (docs/virtio-gpu-mouse-reliability-2026-11-11.md): podstawowym
# urzadzeniem jest bezwzgledny virtio-tablet-pci (dodany NA KONCU, BDF
# pozostalych 7 urzadzen bez zmian). Linuksowy frontend SDL 2.30 w trybie
# wzglednym przelicza ruch z bezwzglednego wskaznika hosta (VirtualBox/VMware,
# tablety, ekrany dotykowe) jako prev-cur w jednostkach urzadzenia, co daje
# odwrocony i przeskalowany ruch kursora. Z tabletem QEMU nie wchodzi w tryb
# wzgledny. Fallback: virtio-mouse-pci (wzgledna), potem PS/2 z i8042.

# Produkcyjny profil VirtIO 1.x Modern PCI (Live / CD / instalator).
# xres/yres sa jedynie poczatkowa wskazowka scanoutu QEMU; sterownik
# VirtIO-GPU Bursztyna zachowuje kontrole nad runtime modesettingiem.
QEMU_VIRTIO_ARGS_FOR = $(call QEMU_DISK_DRIVE_FOR,$(1)) $(QEMU_VIRTIO_BLK) $(QEMU_VIRTIO_COMMON_ARGS)
QEMU_VIRTIO_ARGS := $(call QEMU_VIRTIO_ARGS_FOR,$(VIRTUAL_DISK))

# Profil VirtIO dla zainstalowanego systemu (rozruch z dysku z bootindex=1 dla firmware UEFI).
QEMU_VIRTIO_INSTALLED_ARGS := \
	$(QEMU_DISK_DRIVE) \
	$(QEMU_VIRTIO_BLK_BOOT) \
	$(QEMU_VIRTIO_COMMON_ARGS)

# Wspolne urzadzenia legacy (poza dyskiem)
QEMU_LEGACY_COMMON_ARGS := \
	-netdev user,id=n1 \
	-device e1000,netdev=n1 \
	-vga std \
	-global VGA.vgamem_mb=64

# Profil bez VirtIO (Live / CD). Celowo nie dodajemy xHCI/USB HID do zwyklego fallbacku,
# aby nie dublowac wejscia z domyslnym PS/2 QEMU. Osobne cele runusb* ponizej
# sluza do testowania sterownika xHCI/USB HID.
QEMU_LEGACY_ARGS := \
	$(QEMU_DISK_DRIVE) \
	$(QEMU_AHCI_DISK) \
	$(QEMU_LEGACY_COMMON_ARGS)

# Profil bez VirtIO dla zainstalowanego systemu (rozruch z dysku z bootindex=1 dla firmware UEFI).
QEMU_LEGACY_INSTALLED_ARGS := \
	$(QEMU_DISK_DRIVE) \
	$(QEMU_AHCI_DISK_BOOT) \
	$(QEMU_LEGACY_COMMON_ARGS)

QEMU_USB_HID_ARGS := \
	-device qemu-xhci,id=xhci \
	-device usb-kbd,id=usbkbd,bus=xhci.0 \
	-device usb-mouse,id=usbmouse,bus=xhci.0

# ============================================================================
# 23. LEGACY BIOS - NIEOBSLUGIWANY
# ============================================================================

BIOS_CELE := bios run run-dev run-legacy run8k run-test run-geom-trace runusb runusbkbd runusbmouse runusbhid
.PHONY: $(BIOS_CELE)
$(BIOS_CELE):
	@echo "[BLAD] make $@: Bursztyn OS wymaga UEFI. Program rozruchowy BPR nie ma wersji dla Legacy BIOS." >&2
	@echo "       Uzyj: make runuefi (ISO Live), make runuefi-virtio (ISO i dysk) albo make run-installed." >&2
	@echo "       Szczegoly: docs/brb/bpr-grub-decommission.md" >&2
	@exit 2

# ============================================================================
# 24. RUNUEFI - UEFI / OVMF
# ============================================================================

check-ovmf:
	@if [ -n "$(OVMF_MONO)" ]; then \
		echo "[OK] OVMF monolityczne: $(OVMF_MONO)"; \
	elif [ -n "$(OVMF_CODE)" ] && [ -n "$(OVMF_VARS)" ]; then \
		echo "[OK] OVMF CODE: $(OVMF_CODE)"; \
		echo "[OK] OVMF VARS: $(OVMF_VARS)"; \
	else \
		echo "[BLAD] Nie znaleziono kompletnego firmware OVMF."; \
		echo "Zainstaluj pakiet ovmf albo podaj OVMF_MONO=..."; \
		echo "ewentualnie OVMF_CODE=... OVMF_VARS=..."; \
		exit 1; \
	fi

QEMU_UEFI_FIRMWARE_ARGS = $(if $(strip $(OVMF_MONO)),-bios "$(OVMF_MONO)",-drive if=pflash,format=raw,readonly=on,file="$(OVMF_CODE)" -drive if=pflash,format=raw,file="$(OVMF_VARS_RUNTIME)")
QEMU_RUNUEFI_ARGS = $(QEMU_UEFI_FIRMWARE_ARGS) $(QEMU_BASE_ARGS) $(QEMU_VIRTIO_ARGS) -boot order=d,menu=on -cdrom $(ISO)
.PHONY: runuefi runuefi-dev runuefi-argv runuefi-virtio runuefi-virtio-argv runuefi-virtio-audit
# Zwykly start: to samo co runuefi-brb (KVM, bez dysku; RAM, SIEC, DZWIEK, INTERFEJS).
runuefi runuefi-dev: runuefi-brb
runuefi-argv: runuefi-brb-argv

# ISO Live z pelnym zestawem VirtIO i dyskiem $(VIRTUAL_DISK), np. do instalacji systemu.
runuefi-virtio: iso prepare-disk check-ovmf
	@if [ -z "$(OVMF_MONO)" ]; then cp "$(OVMF_VARS)" "$(OVMF_VARS_RUNTIME)"; fi
	@$(PYTHON) narzedzia/qemu_launcher_audit.py -- $(QEMU) $(QEMU_RUNUEFI_ARGS)
	$(QEMU) $(QEMU_RUNUEFI_ARGS)

# These targets have no build/disk/firmware-copy prerequisites and never boot a VM.
runuefi-virtio-argv:
	@$(PYTHON) narzedzia/qemu_launcher_audit.py -- $(QEMU) $(QEMU_RUNUEFI_ARGS)
runuefi-virtio-audit:
	@$(PYTHON) narzedzia/qemu_launcher_audit.py --probe -- $(QEMU) $(QEMU_RUNUEFI_ARGS)

# UEFI bez VirtIO: AHCI + E1000 + GOP/STD VGA + PS/2.
runuefi-legacy: iso prepare-disk check-ovmf
	@if [ -n "$(OVMF_MONO)" ]; then \
		echo "[QEMU] Start UEFI/OVMF bez VirtIO (-bios)."; \
		exec $(QEMU) \
			-bios "$(OVMF_MONO)" \
			$(QEMU_BASE_ARGS) \
			$(QEMU_LEGACY_ARGS) \
			-boot order=d \
			-cdrom $(ISO); \
	else \
		echo "[QEMU] Start UEFI/OVMF bez VirtIO (pflash CODE+VARS)."; \
		cp "$(OVMF_VARS)" "$(OVMF_VARS_RUNTIME)"; \
		exec $(QEMU) \
			-drive if=pflash,format=raw,readonly=on,file="$(OVMF_CODE)" \
			-drive if=pflash,format=raw,file="$(OVMF_VARS_RUNTIME)" \
			$(QEMU_BASE_ARGS) \
			$(QEMU_LEGACY_ARGS) \
			-boot order=d \
			-cdrom $(ISO); \
	fi

# Zainstalowany system z dysku, domyslnie przez VirtIO Full.
run-installed: prepare-disk check-ovmf
	@if [ -n "$(OVMF_MONO)" ]; then \
		echo "[QEMU] Start zainstalowanego Bursztyn OS / UEFI / VirtIO Full."; \
		exec $(QEMU) \
			-bios "$(OVMF_MONO)" \
			$(QEMU_BASE_ARGS) \
			$(QEMU_VIRTIO_INSTALLED_ARGS) \
			-boot order=c; \
	else \
		echo "[QEMU] Start zainstalowanego Bursztyn OS / UEFI / VirtIO Full (pflash)."; \
		cp "$(OVMF_VARS)" "$(OVMF_VARS_RUNTIME)"; \
		exec $(QEMU) \
			-drive if=pflash,format=raw,readonly=on,file="$(OVMF_CODE)" \
			-drive if=pflash,format=raw,file="$(OVMF_VARS_RUNTIME)" \
			$(QEMU_BASE_ARGS) \
			$(QEMU_VIRTIO_INSTALLED_ARGS) \
			-boot order=c; \
	fi

# Zainstalowany system z dysku przez stary profil AHCI/E1000/STD VGA.
run-installed-legacy: prepare-disk check-ovmf
	@if [ -n "$(OVMF_MONO)" ]; then \
		echo "[QEMU] Start zainstalowanego Bursztyn OS / UEFI bez VirtIO."; \
		exec $(QEMU) \
			-bios "$(OVMF_MONO)" \
			$(QEMU_BASE_ARGS) \
			$(QEMU_LEGACY_INSTALLED_ARGS) \
			-boot order=c; \
	else \
		echo "[QEMU] Start zainstalowanego Bursztyn OS / UEFI bez VirtIO (pflash)."; \
		cp "$(OVMF_VARS)" "$(OVMF_VARS_RUNTIME)"; \
		exec $(QEMU) \
			-drive if=pflash,format=raw,readonly=on,file="$(OVMF_CODE)" \
			-drive if=pflash,format=raw,file="$(OVMF_VARS_RUNTIME)" \
			$(QEMU_BASE_ARGS) \
			$(QEMU_LEGACY_INSTALLED_ARGS) \
			-boot order=c; \
	fi
