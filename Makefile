# Bursztyn OS - glowny Makefile. Reguly sa w make/*.mk; kolejnosc include ma znaczenie.
# Bursztyn OS - Makefile
# x86_64, UEFI; program rozruchowy: BPR (Bursztynowy Program Rozruchowy, rozruch/brb)
#
# Najwazniejsze cele:
#
#   make / make all     - buduje kernel (domyslnie GCC/G++)
#   make iso            - buduje ISO Live z BPR: BursztynOS-BRB-Live-DEV.iso (to samo co make iso-brb-live)
#   make runuefi        - buduje i uruchamia to ISO w QEMU: KVM, OVMF, bez dysku (to samo co make runuefi-brb)
#   make runuefi-virtio - to samo ISO, pelny zestaw VirtIO i dysk $(VIRTUAL_DISK)
#   make runuefi-legacy - to samo ISO bez VirtIO (AHCI/E1000/GOP-STD VGA/PS2) i dysk $(VIRTUAL_DISK)
#   make run-installed  - system zainstalowany na $(VIRTUAL_DISK), bez ISO
#   make test / test-smoke / test-security / test-regression / test-nightly
#                       - lokalna weryfikacja (bez GitHuba; docs/12_lokalna_weryfikacja.md)
#   make test-local-suite MODE=smoke|security|regression|nightly
#
# Wymagane jest UEFI. BPR nie ma wersji dla Legacy BIOS, wiec dawne cele BIOS koncza sie komunikatem i bledem.
# Budowa nie uzywa GRUB (pilnuje tego make test-bez-grub). Opis: docs/brb/bpr-grub-decommission.md
# ============================================================================

HOST_CC ?= gcc
HOST_CXX ?= g++

.DELETE_ON_ERROR:
.DEFAULT_GOAL := all

MODULY := narzedzia ovmf flagi obiekty cele jadro ring3 link iso qemu porzadki testy testy-bsf brb zaleznosci
# Pliki budujace: uzywane jako prerekwizyt tam, gdzie zmiana regul ma wymusic przebudowe.
MAKE_SOURCES := Makefile $(MODULY:%=make/%.mk)

include $(MODULY:%=make/%.mk)
