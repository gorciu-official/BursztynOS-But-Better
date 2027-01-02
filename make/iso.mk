# ============================================================================
# 20. ISO
# ============================================================================

# Zdjecia galerii (dane/zdjecia, nazwy moga zawierac spacje): odcisk listy plikow zamiast wildcard.
GALERIA_STAMP := .galeria.stamp
.PHONY: FORCE
$(GALERIA_STAMP): FORCE narzedzia/package_galeria.py
	@$(PYTHON) narzedzia/package_galeria.py --stamp $@

# Muzyka demonstracyjna dla Grajka (dane/muzyka -> modul muzyka.pak, tylko sesja Live) - WYLACZNIE NA ZADANIE.
# Domyslne ISO nie czyta prywatnej muzyki z dane/muzyka. Wlaczenie (test/demonstracja): make MUZYKA_W_ISO=1 iso.
# Zainstalowany system czyta muzyke z /dane/muzyka na dysku (Eksplorator, Bursztynowy Importer Plikow).
MUZYKA_W_ISO ?= 0
export MUZYKA_W_ISO
MUZYKA_STAMP := .muzyka.stamp
$(MUZYKA_STAMP): FORCE narzedzia/package_muzyka.py narzedzia/package_galeria.py
	@$(PYTHON) narzedzia/package_muzyka.py --stamp $@

.PHONY: test-network-device test-e1000-qemu test-virtio-pci test-virtio-qemu test-virtio-blk-qemu test-virtio-net-qemu test-virtio-gpu-qemu test-virtio-input-qemu test-normal-boot test-diff-boot installer-unit-test installer-test run-installer test-aktualizacje test-rozruch test-aktualizacje-gui test-bur-loader test-aktualizacja-qemu test-rozruch-qemu test-ota audit-stos-jadra test-stos-jadra test-wspolbieznosc test-guard-page test-16k-bws84 test-motywy test-motywy-unit test-motywy-gui test-motywy-qemu test-notatnik-gui test-kalkulator-gui test-przegladarka-gui test-bursztyn-ui-polecenia test-kontrolki4 test-kontrolki4-qemu

test-network-device:
	@mkdir -p .nettest
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -DBURSZTYN_NET_HOST_TEST -fsanitize=address,undefined sterowniki/siec/network_device.cpp testy/test_network_device.cpp -o .nettest/test-network-device
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .nettest/test-network-device

test-e1000-qemu: iso
	$(PYTHON) testy/test_e1000_qemu.py

.PHONY: test-virtio-input-events
test-virtio-input-events:
	@mkdir -p .virtiotest
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -DBURSZTYN_VIRTIO_HOST_TEST -DBURSZTYN_PMM_HOST_TEST \
		-fsanitize=address,undefined -pthread \
		sterowniki/wejscie/input_device.cpp testy/test_virtio_input_events.cpp -o .virtiotest/test-virtio-input-events
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) UBSAN_OPTIONS=halt_on_error=1 .virtiotest/test-virtio-input-events

test-virtio-pci:
	$(PYTHON) testy/test_input_boot_order.py
	@mkdir -p .virtiotest
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -DBURSZTYN_VIRTIO_HOST_TEST -DBURSZTYN_PMM_HOST_TEST -DBURSZTYN_DMA_HOST_TEST $(if $(filter 1 yes true,$(BURSZTYNDIAGVIRTIOINPUTINIT)),-DBURSZTYNDIAGVIRTIOINPUTINIT=1) $(if $(filter 1,$(BURSZTYNDIAGVIRTIOINPUTQEMU)),-DBURSZTYNDIAGVIRTIOINPUTQEMU=1) -fsanitize=address,undefined -pthread sterowniki/pci/pci.cpp jadro/mm/pmm.cpp sterowniki/dma.cpp sterowniki/virtio/virtio_pci.cpp sterowniki/virtio/virtqueue.cpp sterowniki/virtio/virtio_rng.cpp sterowniki/virtio/virtio_blk.cpp sterowniki/siec/network_device.cpp sterowniki/virtio/virtio_net.cpp sterowniki/virtio/virtio_gpu.cpp sterowniki/wejscie/input_device.cpp sterowniki/virtio/virtio_input.cpp sterowniki/usb/usb_hid.cpp sterowniki/wejscie/klawiatura.cpp testy/test_virtio_pci.cpp -o .virtiotest/test-virtio-pci
	$(PYTHON) narzedzia/skan_instrukcji_uprzywilejowanych.py .virtiotest/test-virtio-pci
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) UBSAN_OPTIONS=halt_on_error=1 .virtiotest/test-virtio-pci

.PHONY: test-input-init-locks
test-input-init-locks:
	@mkdir -p .virtiotest
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -DBURSZTYN_LOCK_HOST_TEST -DBURSZTYN_PMM_HOST_TEST -DBURSZTYNDIAGVIRTIOINPUTINIT=1 -ffunction-sections -fdata-sections -fsanitize=address,undefined -pthread jadro/mm/heap.cpp jadro/mm/pmm.cpp sterowniki/pci/pci.cpp testy/test_input_init_locks.cpp -Wl,--gc-sections -o .virtiotest/test-input-init-locks
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) UBSAN_OPTIONS=halt_on_error=1 .virtiotest/test-input-init-locks

test-virtio-qemu: $(CI_TEST_ISO)
	$(PYTHON) testy/test_virtio_qemu.py

test-virtio-blk-qemu: $(CI_TEST_ISO)
	$(PYTHON) testy/test_virtio_blk_qemu.py

test-virtio-net-qemu: $(CI_TEST_ISO)
	$(PYTHON) testy/test_virtio_net_qemu.py

test-virtio-gpu-qemu: $(CI_TEST_ISO)
	$(PYTHON) testy/test_virtio_gpu_qemu.py

test-virtio-input-qemu: $(CI_TEST_ISO)
	$(PYTHON) testy/test_virtio_input_qemu.py

test-normal-boot: iso
	$(PYTHON) testy/test_normal_boot_qemu.py

test-diff-boot: all $(TAPETY_PAK)
	$(PYTHON) testy/test_diff_boot.py

test-kontrolki4:
	@mkdir -p .kontrolki4-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic -fsanitize=address,undefined testy/test_kontrolki4.cpp -o .kontrolki4-test/test-k4
	ASAN_OPTIONS=detect_leaks=0 .kontrolki4-test/test-k4

test-kontrolki4-qemu: iso
	$(PYTHON) testy/test_kontrolki4_qemu.py

test-bursztyn-ui-polecenia:
	@mkdir -p .bursztyn-ui-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic -fsanitize=address,undefined testy/test_bursztyn_ui_polecenia.cpp -o .bursztyn-ui-test/test-polecenia
	ASAN_OPTIONS=detect_leaks=0 .bursztyn-ui-test/test-polecenia

test-motywy-unit:
	@mkdir -p .motywytest
	$(HOST_CXX) -std=c++17 -O2 -Wall -Wextra $(HOST_INCLUDES) testy/test_motyw_host.cpp -o .motywytest/test_motyw_host
	.motywytest/test_motyw_host

test-motywy-gui:
	$(PYTHON) testy/test_motywy_gui.py

test-notatnik-gui: notatnik_blob.o
	$(PYTHON) testy/test_notatnik_gui.py

test-kalkulator-gui: kalkulator_blob.o
	$(PYTHON) testy/test_kalkulator_gui.py

test-przegladarka-gui: przegladarka_blob.o husarz_worker_blob.o
	$(PYTHON) testy/test_przegladarka_gui.py

test-motywy: test-motywy-unit test-motywy-gui test-notatnik-gui test-kalkulator-gui

test-motywy-qemu: $(CI_TEST_ISO) prepare-disk
	$(PYTHON) narzedzia/test_motywy_qemu.py

test-bur-loader:
	$(PYTHON) testy/test_bur_loader.py
test-aktualizacje:
	$(PYTHON) narzedzia/aktualizacje/test_aktualizacje.py
test-rozruch:
	$(PYTHON) narzedzia/aktualizacje/test_rozruch.py
test-aktualizacje-gui:
	$(PYTHON) narzedzia/aktualizacje/test_gui_aktualizacje.py
# Te proby dotyczyly instalacji z GRUB, ktorej system juz nie tworzy ani nie aktualizuje. Skrypty zostaja jako historia.
.PHONY: test-aktualizacja-qemu test-rozruch-qemu test-16k-bws84
test-aktualizacja-qemu test-rozruch-qemu test-16k-bws84:
	@echo "[HISTORYCZNY] make $@: proba dotyczyla instalacji z GRUB, ktorej system juz nie obsluguje." >&2
	@echo "              Aktualizacje A/B: make test-ota-s1-host i make test-bpr-ab-host." >&2
	@exit 2
test-ota: test-bur-loader test-aktualizacje test-rozruch test-aktualizacje-gui test-ota-s1-host test-bpr-ab-host
# Bez QEMU i bez budowy; audyt ISO tylko wtedy, gdy make iso juz je utworzylo.
.PHONY: test-bez-grub
test-bez-grub:
	$(PYTHON) testy/test_brak_grub_produkcja.py --iso $(ISO)
test-guard-page: all $(TAPETY_PAK)
	$(PYTHON) testy/test_guard_page.py
# Audyt ramek stosu jadra: celowo NIE jest czescia normalnego `make`, poniewaz
# wymaga czystej diagnostycznej przebudowy wszystkich obiektow jadra.
# Sprawdza pelne pokrycie .su (w tym biblioteki/mbedtls), najwieksze ramki
# oraz funkcje o dynamicznym/nieznanym zuzyciu (nigdy liczone jako zero).
# Faza 4C-D: audyt ramek stosu BEZ niszczacego "rm -f *.o *.su" w korzeniu repozytorium. Swiezosc gwarantuje
# --sprawdz-swiezosc (.su nie moze byc starszy od swojego .o); brakujacy lub nieaktualny .su = blad z nazwa
# obiektu do przebudowania. Kontrola negatywna analizatora dziala wylacznie w izolowanym .stos-test/.
audit-stos-jadra:
	$(MAKE) $(KERNEL)
	$(PYTHON) narzedzia/analiza_stosu.py --dir . --objs "$(OBJS)" --fail-on-missing --sprawdz-swiezosc --max-frame 6144 --warn-frame 3072
test-stos-jadra: audit-stos-jadra
	$(PYTHON) testy/test_analiza_stosu.py .stos-test
test-wspolbieznosc:
	$(PYTHON) testy/test_wspolbieznosc.py
installer-unit-test:
	@mkdir -p .installertest
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined narzedzia/instalator/test_storage.cpp jadro/fs/storage_format.cpp jadro/fs/psf.cpp -o .installertest/test-storage
	ASAN_OPTIONS=detect_leaks=0 .installertest/test-storage
installer-test: drzewo-testowe installer-unit-test bsf-installer-observer
	$(PYTHON) narzedzia/instalator/qemu_install.py test
run-installer: drzewo-testowe
	$(PYTHON) narzedzia/instalator/qemu_install.py run

instalator_tmp.o: programy/instalator/instalator.cpp jadro/gui/instalator_format.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -c $< -o $@
instalator_blob.o: instalator_tmp.o bursztyn_gui.o programy/instalator/instalator_linker.ld
	$(LD) --gc-sections -T $(call bur_linker,programy/instalator/instalator_linker.ld) $(RING3_LDFLAGS) instalator_tmp.o bursztyn_gui.o -o instalator.elf
	$(BUR_CONVERT) instalator.elf instalator.bin
	$(PYTHON) narzedzia/kompresuj_blob.py instalator.bin instalator.bin.bz
	$(LD) -r -b binary instalator.bin.bz -o $@

# Jeden obraz i jedna implementacja: narzedzia/brb/dev_workflow.py (cel iso-brb-live na koncu pliku).
.PHONY: iso iso-dev uefi drzewo-testowe iso-testowe
iso iso-dev uefi: iso-brb-live

# Te same pliki, ktore trafily do ISO, jako katalog $(ISO_DIR): wejscie test-instalacja-host, test-instalator-* i testow QEMU.
drzewo-testowe: iso
	cd $(BRB_DEV_DRZEWO) && MUZYKA_W_ISO=0 $(PYTHON) narzedzia/brb/zbuduj_iso_brb6.py --brb .brb-build/uefi/brb-x64.efi \
		--jadro lokalne/system_operacyjny.bin --tapety tapety.pak --tylko-staging $(abspath $(ISO_DIR))

# ISO testowe uruchamia od razu jeden wpis (bez menu). PARAMETRY: linia polecen jadra. Jadro pochodzi z biezacego drzewa,
# wiec dzialaja flagi diagnostyczne, np. make iso-testowe BURSZTYN_DIAG_BOOT=1. Nie jest to obraz do instalacji.
CI_PARAMETRY = bursztyn.refresh=$(BURSZTYN_REFRESH_HZ) bursztyn.video=$(BURSZTYN_VIDEO_MODE)
PARAMETRY ?= $(CI_PARAMETRY)
$(CI_TEST_ISO): TEST_PARAMETRY = bursztyn.test=automated $(CI_PARAMETRY)
$(CI_BLK_DESTRUCTIVE_ISO): TEST_PARAMETRY = bursztyn.test=automated bursztyn.test.diskdestructive=1 $(CI_PARAMETRY)
$(CI_DESTRUCTIVE_ONLY_ISO): TEST_PARAMETRY = bursztyn.test.diskdestructive=1 $(CI_PARAMETRY)
$(ISO_TESTOWE): TEST_PARAMETRY = $(PARAMETRY)
$(ISO_TESTOWE): FORCE
$(CI_TEST_ISO) $(CI_BLK_DESTRUCTIVE_ISO) $(CI_DESTRUCTIVE_ONLY_ISO) $(ISO_TESTOWE): check-kernel $(KERNEL) $(TAPETY_PAK) \
		brb-uefi-testowy narzedzia/brb/iso_testowe.py
	@$(PYTHON) narzedzia/brb/iso_testowe.py --iso $@ --jadro $(KERNEL) --modul $(TAPETY_PAK)=tapety.pak \
		--parametry '$(TEST_PARAMETRY)'
iso-testowe: $(ISO_TESTOWE)

# ============================================================================
# 21. DYSK TESTOWY
# ============================================================================

$(VIRTUAL_DISK):
	$(QEMU_IMG) create -f raw $@ 4G

prepare-disk: $(VIRTUAL_DISK)
	@echo "[QEMU] Dysk przygotowany; bez zapisu zasobow pod surowe LBA."
