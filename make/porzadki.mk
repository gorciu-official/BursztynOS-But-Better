# ============================================================================
# 25. KONTROLA NARZEDZI
# ============================================================================

check-tools: check-toolchain
	@set -e; \
	for narzedzie in \
		$(CC) $(CXX) $(HOST_CC) $(HOST_CXX) $(LD) $(OBJCOPY) \
		$(QEMU) $(QEMU_IMG) $(XORRISO) mkfs.fat fsck.fat mcopy mmd; \
	do \
		if ! command -v $$narzedzie >/dev/null 2>&1; then \
			echo "[BRAK] $$narzedzie"; \
			exit 1; \
		fi; \
	done; \
	echo "[OK] Podstawowe narzedzia sa dostepne."

# ============================================================================
# 26. CZYSZCZENIE
# ============================================================================

clean:
	rm -f *.o *.bin *.elf *.iso .*.iso *.su
	rm -f tapety.pak tapety.pak.d $(TAPETY_SOURCES_MANIFEST) tapety_manifest.h tapetyzasoby.S tapetyzasoby.d tapety_zasoby.rsp tapety_zasoby.d tapety_zasoby.S tapety_zasoby.o
	rm -f biblioteki/mbedtls/library/*.o biblioteki/mbedtls/library/*.su
	rm -f $(OVMF_VARS_RUNTIME)
	rm -rf $(ISO_DIR) .build-config isodir_test

#
# Zachowanie starej nazwy `clear`.
#
clear: clean

cdysk:
	rm -f $(VIRTUAL_DISK)

distclean: clean cdysk

#
# Zachowanie starego `make rm`, ale teraz jako alias pelnego czyszczenia.
#
rm: distclean

# ============================================================================
# 27. POMOC
# ============================================================================

help:
	@echo "Bursztyn OS - cele Makefile (domyslny toolchain: GCC/G++):"
	@echo "  make all       - zbuduj kernel"
	@echo "  make iso [INTERFEJS=auto|grafika|tekst] [MUZYKA_W_ISO=0|1] - zbuduj ISO Live z BPR: $(ISO) (= make iso-brb-live)"
	@echo "  make runuefi [RAM=1024|2048|4096] [SIEC=1|0] [DZWIEK=auto|1|0] [INTERFEJS=auto|grafika|tekst] - uruchom ISO (= make runuefi-brb)"
	@echo "                   (KVM, OVMF, standard VGA, bez dysku; domyślnie 2048 MiB, sieć włączona, dźwięk gdy host go obsługuje)"
	@echo "  make runuefi-argv - pokaż polecenie QEMU bez uruchamiania"
	@echo "  make runuefi-virtio - ISO Live, VirtIO Full i dysk $(VIRTUAL_DISK) (instalacja)"
	@echo "  make runuefi-legacy - ISO Live bez VirtIO (AHCI/E1000/GOP-STD VGA/PS2) i dysk $(VIRTUAL_DISK)"
	@echo "  make run-installed - zainstalowany system UEFI z dysku przez VirtIO Full"
	@echo "  make run-installed-legacy - zainstalowany system UEFI z dysku bez VirtIO"
	@echo "  Wymagane UEFI: cele BIOS (run, run-legacy, bios, runusb*...) kończą się błędem z wyjaśnieniem."
	@echo "  make drzewo-testowe - pliki ISO jako katalog $(ISO_DIR) dla testów hosta instalatora"
	@echo "  make iso-testowe [PARAMETRY=...] - ISO testowe z jądrem z bieżącego drzewa: $(ISO_TESTOWE)"
	@echo "  make iso-testowe BURSZTYN_DIAG_BOOT=1 - build z telemetria BOOT/WM"
	@echo "  make iso-testowe BURSZTYN_DEBUG_GUI_LAYERS=1 - build z diagnostyka warstw BWS"
	@echo "  make check-toolchain - zweryfikuj wersje GCC/G++"
	@echo "  make check-tools - sprawdz wymagane narzedzia i wersje kompilatorow"
	@echo "  make clean     - usun artefakty kompilacji"
	@echo "  make cdysk     - usun wirtualny dysk"
	@echo "  make distclean - clean + cdysk"
	@echo ""
	@echo "Lokalna weryfikacja (bez GitHuba; szczegoly: docs/12_lokalna_weryfikacja.md):"
	@echo "  make test / test-smoke - szybki gate przed commitem"
	@echo "  make test-security     - SSP, fuzz smoke, QEMU abuse, guard-page"
	@echo "  make test-security STACK_AUDIT=1 - j.w. + audit-stos-jadra"
	@echo "  make test-regression   - VirtIO/OTA/instalator/Husarz/HDA/input"
	@echo "  make test-nightly      - security + regression + fuzz-extended"
	@echo "  make test-local-suite MODE=smoke|security|regression|nightly"
	@echo "                         - orkiestrator JSON (.local-ci/)"

# Manifest zmienia timestamp tylko wtedy, gdy zmieni sie posortowany zestaw nazw.
# Zaleznosc od katalogu wykrywa dodanie, usuniecie i zmiane nazwy pliku.
$(TAPETY_SOURCES_MANIFEST): $(TAPETY_DIR) narzedzia/tapety-btp/generujpakiet.py
	$(PYTHON) narzedzia/tapety-btp/generujpakiet.py --katalog $(TAPETY_DIR) $(if $(BURSZTYN_TAPETA_DOMYSLNA),--domyslna "$(BURSZTYN_TAPETA_DOMYSLNA)") --manifest-only $@
