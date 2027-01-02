.DELETE_ON_ERROR:

# ============================================================================
# 1. NARZEDZIA
# ============================================================================

CROSS ?=

# GNU Make predefiniuje wbudowane zmienne CC (cc) i CXX (g++) o pochodzeniu 'default',
# dlatego operator '?=' nie nadpisalby ich domyslnym kompilatorem docelowym.
# Zwykle przypisanie ':=' ustawia gcc / g++
# niezaleznie od zmiennych srodowiskowych CC/CXX, przy jednoczesnym zachowaniu jawnych
# nadpisan z linii polecen (np. make CC=... CXX=...).
CC      := $(CROSS)gcc
CXX     := $(CROSS)g++
LD      := $(CROSS)ld
OBJCOPY := $(CROSS)objcopy
NM      := $(CROSS)nm
READELF := $(CROSS)readelf
AS      := $(CROSS)as
PYTHON  ?= python3
TOOLCHAIN_CONFIG := .build-config/toolchain

QEMU     ?= qemu-system-x86_64
QEMU_IMG ?= qemu-img

XORRISO  ?= xorriso

# ============================================================================
# 2. PLIKI / OBRAZY
# ============================================================================

KERNEL := system_operacyjny.bin
# Jedyny obraz ISO; buduje go i publikuje narzedzia/brb/dev_workflow.py.
ISO    := BursztynOS-BRB-Live-DEV.iso
TAPETY_PAK := tapety.pak
TAPETY_DIR ?= obrazy/tapety
BURSZTYN_TAPETA_DOMYSLNA ?=
TAPETY_SOURCES_MANIFEST := .tapety-sources.manifest

# Drzewo plikow ISO dla testow hosta (make drzewo-testowe); samo ISO powstaje w drzewie BRB_DEV_DRZEWO.
ISO_DIR := isodir
INWENTARZ_ISO := $(ISO_DIR)/boot/moduly.cfg
BRB_DEV_DRZEWO := .brb-build/local-brb-dev/workflow/budowa
VIRTUAL_DISK ?= $(if $(VIRTUALDISK),$(if $(wildcard $(VIRTUALDISK)),$(VIRTUALDISK),$(if $(wildcard $(subst wirtualnydysk,wirtualny_dysk,$(VIRTUALDISK))),$(subst wirtualnydysk,wirtualny_dysk,$(VIRTUALDISK)),$(VIRTUALDISK))),wirtualny_dysk.img)

# ISO testow QEMU: jadro z biezacego drzewa i BPR w wariancie diagnostycznym (narzedzia/brb/iso_testowe.py).
CI_TEST_ISO := .bursztyn_ci_test.iso
CI_BLK_DESTRUCTIVE_ISO := .bursztyn_ci_blk_destructive.iso
CI_DESTRUCTIVE_ONLY_ISO := .bursztyn_ci_destructive_only.iso
ISO_TESTOWE := .bursztyn_testowe.iso
