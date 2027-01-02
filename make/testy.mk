# Automatyczne pakowanie tapet BTP w zewnetrznym module Multiboot2 (tapety.pak).
$(TAPETY_PAK): $(TAPETY_SOURCES_MANIFEST) narzedzia/tapety-btp/generujpakiet.py narzedzia/tapety-btp/btpcodec.py
	$(PYTHON) narzedzia/tapety-btp/generujpakiet.py --katalog $(TAPETY_DIR) $(if $(BURSZTYN_TAPETA_DOMYSLNA),--domyslna "$(BURSZTYN_TAPETA_DOMYSLNA)") --wyjscie $(TAPETY_PAK) --dep tapety.pak.d

-include tapety.pak.d

btp.o: narzedzia/tapety-btp/tapetybtp.cpp narzedzia/tapety-btp/tapetybtp.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
jadro/gui/tapety_format.h: jadro/gui/tapety_nazwy.h
tapety.o: jadro/gui/tapety.cpp jadro/gui/tapety.h jadro/gui/tapety_format.h jadro/gui/tapety_nazwy.h jadro/mm/pamiec.h jadro/gui/bufory_grafiki.h obrazy/skalowanie.h narzedzia/tapety-btp/tapetybtp.h
kernel.o bws_nowoczesne.o: jadro/gui/tapety.h jadro/gui/tapety_format.h jadro/gui/tapety_nazwy.h obrazy/skalowanie.h
syscalls.o: jadro/gui/tapety_format.h jadro/gui/tapety_nazwy.h
instalator.o ekran.o: jadro/gui/tapety.h jadro/gui/tapety_format.h jadro/gui/tapety_nazwy.h

kernel.o: sterowniki/virtio/virtio_pci.h sterowniki/virtio/virtio_blk.h sterowniki/virtio/virtio_net.h sterowniki/virtio/virtio_gpu.h sterowniki/virtio/virtio_rng.h sterowniki/virtio/virtio_input.h

btp_ring3.o: narzedzia/tapety-btp/tapetybtp.cpp narzedzia/tapety-btp/tapetybtp.h
	$(CXX) $(RING3_FLAGS) -Os -ffunction-sections -fdata-sections -c $< -o $@
image_ring3.o: obrazy/dekoder_obrazu.cpp obrazy/dekoder_obrazu.h obrazy/vendor/stb_image.h narzedzia/tapety-btp/tapetybtp.h
	$(CXX) $(RING3_FLAGS) -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -Os -ffunction-sections -fdata-sections -Wno-unused-function -Wno-unused-parameter -c $< -o $@

.PHONY: test-image
test-image:
	$(PYTHON) obrazy/testy/test_jpeg.py
	$(PYTHON) obrazy/testy/test_png.py
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -I. -Ijadro/gui obrazy/test_tapety_jpeg.cpp -o /tmp/bursztyn-test-tapety-jpeg
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 /tmp/bursztyn-test-tapety-jpeg
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -I. -Ijadro/gui obrazy/test_tapety_manifest.cpp -o /tmp/bursztyn-test-tapety-manifest
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 /tmp/bursztyn-test-tapety-manifest
tapety_tmp.o: programy/tapety/tapety.cpp programy/tapety/klient.h programy/tapety/miniatury.h jadro/gui/tapety_format.h obrazy/skalowanie.h obrazy/dekoder_obrazu.h narzedzia/tapety-btp/tapetybtp.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c $< -o $@
	@test -s $@ || { rm -f $@; echo "[BLAD] tapety_tmp.o jest pusty"; exit 1; }
tapety_blob.o: tapety_tmp.o btp_ring3.o image_ring3.o $(BSF_APP_GUI) programy/tapety/tapety_linker.ld testy/test_tapety_size.py
	@if [ ! -s tapety_tmp.o ]; then \
		echo "[TAPETY BUILD] tapety_tmp.o jest pusty lub uszkodzony - ponowna kompilacja..."; \
		$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c programy/tapety/tapety.cpp -o tapety_tmp.o; \
	fi
	$(LD) --gc-sections -T $(call bur_linker,programy/tapety/tapety_linker.ld) $(RING3_LDFLAGS) tapety_tmp.o btp_ring3.o image_ring3.o $(BSF_APP_GUI) -o tapety.elf
	$(BUR_CONVERT) tapety.elf tapety.bin
	$(PYTHON) testy/test_tapety_size.py tapety.bin
	$(PYTHON) narzedzia/kompresuj_blob.py tapety.bin tapety.bin.bz
	$(LD) -r -b binary tapety.bin.bz -o $@

$(filter %tmp.o %_tmp.o,$(wildcard *.o)): obrazy/skalowanie.h

test_tmp.o: programy/test/tapety_testy.h programy/tapety/klient.h programy/tapety/miniatury.h jadro/gui/tapety_format.h narzedzia/tapety-btp/tapetybtp.h

test_tmp.o: programy/test/kontrolki3_stabilizacja.h

bochs_vbe.o: sterowniki/grafika/bochs_vbe.cpp sterowniki/grafika/bochs_vbe.h jadro/gui/ekran_format.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

ekran_tmp.o: programy/ekran/ekran.cpp programy/ekran/klient.h programy/ekran/ekran_okno.h jadro/gui/ekran_format.h jadro/gui/ui_skala.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -c $< -o $@
ekran_blob.o: ekran_tmp.o $(BSF_APP_GUI) programy/ekran/ekran_linker.ld
	$(LD) --gc-sections -T $(call bur_linker,programy/ekran/ekran_linker.ld) $(RING3_LDFLAGS) ekran_tmp.o $(BSF_APP_GUI) -o ekran.elf
	$(BUR_CONVERT) ekran.elf ekran.bin
	$(PYTHON) narzedzia/kompresuj_blob.py ekran.bin ekran.bin.bz
	$(LD) -r -b binary ekran.bin.bz -o $@
$(filter %_tmp.o,$(OBJS)) bursztyn_gui.o: jadro/gui/ui_skala.h

ekran_format_ring3.o: jadro/gui/ekran_format.cpp jadro/gui/ekran_format.h
	$(CXX) $(RING3_FLAGS) -c $< -o $@
bws_nowoczesne.o ekran.o grafika.o kernel.o: jadro/gui/ekran.h jadro/gui/ekran_format.h jadro/gui/bufory_grafiki.h
test_tmp.o: programy/test/ekran_testy.h programy/ekran/klient.h programy/ekran/ekran_okno.h jadro/gui/ekran_format.h jadro/gui/pulpit_geometria.h

# Central WM chrome and shared popup layout dependencies.
skladacz_obrazu.o: jadro/gui/wm_dekoracje.h jadro/gui/motyw.h bursztyn_ui/czcionka.h jadro/gui/ui_skala.h
motyw.o: jadro/gui/skladacz_obrazu.h
shell_tmp.o: bursztyn_ui/widok_menu_popup.h
grafika.o: jadro/gui/wm_input.h
bursztyn_gui.o: jadro/gui/wm_belka_hit.h

.PHONY: test-wm-click-routing test-wm-dekoracje test-shell-host
test-wm-click-routing:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -fsanitize=address,undefined testy/test_wm_click_routing.cpp bursztyn_ui/ikona_png.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp -Wl,--gc-sections -o .wm-test/click-routing
	ASAN_OPTIONS=detect_leaks=0 .wm-test/click-routing

test-wm-dekoracje:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -fsanitize=address,undefined testy/test_wm_dekoracje.cpp -o .wm-test/dekoracje
	ASAN_OPTIONS=detect_leaks=0 .wm-test/dekoracje

test-shell-host:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -fsanitize=address,undefined testy/test_shell_terminal.cpp bsf/bsf.cpp bsf/terminal.cpp -Wl,--gc-sections -o .wm-test/shell
	ASAN_OPTIONS=detect_leaks=0 .wm-test/shell

BURSZTYNDIAGCURSORPERF ?= 0
ifeq ($(BURSZTYNDIAGCURSORPERF),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGCURSORPERF=1
endif

.PHONY: test-cursor-host
test-cursor-host:
	mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -Wall -Wextra -fsanitize=address,undefined testy/test_cursor_host.cpp -o .wm-test/cursor
	ASAN_OPTIONS=detect_leaks=0 .wm-test/cursor

grafika.o skladacz_obrazu.o: jadro/gui/kursor_prezentacja.h jadro/gui/kursor_diag.h
virtio_input.o: jadro/gui/kursor_diag.h

.PHONY: test-cursor-hover
test-cursor-hover:
	mkdir -p .wm-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O0 -g -ffunction-sections -fdata-sections -fsanitize=address,undefined testy/test_cursor_hover.cpp -Wl,--gc-sections -o .wm-test/cursor-hover
	ASAN_OPTIONS=detect_leaks=0 .wm-test/cursor-hover

BURSZTYNDIAGGUIRUNTIME ?= 0
ifeq ($(BURSZTYNDIAGGUIRUNTIME),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGGUIRUNTIME=1
RING3_FLAGS += -DBURSZTYNDIAGGUIRUNTIME=1
endif

GUI_PERF_BUILD_CONFIG := .build-config/gui-perf
.PHONY: gui-perf-build-config-force
gui-perf-build-config-force:
$(GUI_PERF_BUILD_CONFIG): gui-perf-build-config-force
	@mkdir -p .build-config
	@$(PYTHON) -c "from pathlib import Path; p=Path('$@'); v='runtime=$(BURSZTYNDIAGGUIRUNTIME) perf=$(BURSZTYN_DEBUG_PERF) gui_perf=$(BURSZTYN_DEBUG_GUI_PERF) loader=$(BURSZTYN_DEBUG_LOADER_PERF) tlscost=$(BURSZTYN_DIAG_TLS_COST) noyield=$(BURSZTYN_DIAG_NO_YIELD) noshadow=$(BURSZTYN_DIAG_NO_SHADOW) testca=$(BURSZTYN_DIAG_TEST_CA) gpupoll=$(BURSZTYN_GPU_POLL_WAIT) fixture=$(BURSZTYN_DIAG_FIXTURE_FILES)'; p.write_text(v) if not p.exists() or p.read_text()!=v else None"

scheduler.o syscalls.o grafika.o skladacz_obrazu.o loader.o kernel.o virtio_input.o idt.o tls.o siec.o: jadro/gui/gui_runtime_diag.h $(GUI_PERF_BUILD_CONFIG)
shell_tmp.o: programy/shell/shell_runtime_diag.h

virtio_input.o: jadro/gui/gui_runtime_diag.h

.PHONY: test-gui-runtime-diag
test-gui-runtime-diag:
	mkdir -p .wm-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -I. -Ijadro/gui -Ijadro/bws -Isterowniki/czas -fsanitize=address,undefined testy/test_gui_runtime_diag.cpp -o .wm-test/gui-runtime-diag
	ASAN_OPTIONS=detect_leaks=0 .wm-test/gui-runtime-diag

.PHONY: test-compositor-cursor
test-compositor-cursor:
	mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -fsanitize=address,undefined testy/test_compositor_cursor.cpp -Wl,--gc-sections -o .wm-test/compositor-cursor
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) .wm-test/compositor-cursor

BURSZTYNDIAGABSMAP ?= 0
ifeq ($(BURSZTYNDIAGABSMAP),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGABSMAP=1
RING3_FLAGS += -DBURSZTYNDIAGABSMAP=1
endif
input_device.o: jadro/gui/abs_map_diag.h

.PHONY: test-abs-map-diag
test-abs-map-diag:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -Wall -Wextra -ffunction-sections -fdata-sections -DBURSZTYN_VIRTIO_HOST_TEST -DBURSZTYNDIAGABSMAP=1 -fsanitize=address,undefined sterowniki/wejscie/input_device.cpp testy/test_abs_map_diag.cpp -Wl,--gc-sections -o .wm-test/abs-map-diag
	ASAN_OPTIONS=detect_leaks=1 .wm-test/abs-map-diag

.PHONY: test-explorer-host
test-explorer-host:
	@mkdir -p .bursztyn-ui-test
	$(PYTHON) testy/test_skojarzenia_uprawnienia.py
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined testy/test_explorer_host.cpp -o .bursztyn-ui-test/test-explorer
	ASAN_OPTIONS=detect_leaks=0 .bursztyn-ui-test/test-explorer

.PHONY: test-tapety-bur
test-tapety-bur: tapety_blob.o
	$(PYTHON) testy/test_tapety_regression.py

.PHONY: test-hda-physical test-hda-tone test-hda-regression-qemu test-hda-diag test-dzwieku-packaging test-dzwieku-repair
.PHONY: test-mikser-pcm-host
test-mikser-pcm-host:
	@mkdir -p .hda-test
	$(HOST_CXX) -I. -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_mikser_pcm.cpp -o .hda-test/test-mikser-pcm
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .hda-test/test-mikser-pcm

test-hda-physical:
	$(PYTHON) testy/test_hda_physical.py
test-hda-tone:
	$(PYTHON) testy/test_hda_tone.py
test-hda-regression-qemu: all
	$(PYTHON) testy/test_hda_regression_qemu.py
test-dzwieku-repair: test_dzwieku_blob.o
	$(PYTHON) testy/test_dzwieku_repair.py

test-dzwieku-packaging: test_dzwieku_blob.o
	$(PYTHON) testy/test_dzwieku_packaging.py

test-hda-diag:
	@mkdir -p .hda-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined testy/test_hda_diag.cpp -o .hda-test/test-hda-diag
	ASAN_OPTIONS=detect_leaks=0 .hda-test/test-hda-diag
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined testy/test_hda_bws_isolation.cpp -o .hda-test/test-hda-bws
	ASAN_OPTIONS=detect_leaks=0 .hda-test/test-hda-bws

.PHONY: test-desktop-files-host
test-desktop-files-host:
	@mkdir -p .bursztyn-ui-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined testy/test_desktop_files_host.cpp bursztyn_ui/ikona_png.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp -o .bursztyn-ui-test/test-desktop-files
	ASAN_OPTIONS=detect_leaks=0 .bursztyn-ui-test/test-desktop-files

.PHONY: test-usluga-ui-protokol-host
test-usluga-ui-protokol-host:
	@mkdir -p .bursztyn-ui-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -Wall -Wextra -I. -fsanitize=address,undefined testy/test_usluga_ui_protokol_host.cpp -o .bursztyn-ui-test/test-usluga-ui-protokol
	ASAN_OPTIONS=detect_leaks=0 .bursztyn-ui-test/test-usluga-ui-protokol

.PHONY: test-desktop-capacity-host
test-desktop-capacity-host:
	@mkdir -p .bursztyn-ui-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined testy/test_desktop_capacity_host.cpp -o .bursztyn-ui-test/test-desktop-capacity
	ASAN_OPTIONS=detect_leaks=0 .bursztyn-ui-test/test-desktop-capacity

# Opt-in aggregate move diagnostics; no normal-build logging or GPU behavior changes.
BURSZTYNDIAGMOVE ?= 0
ifeq ($(BURSZTYNDIAGMOVE),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGMOVE=1
endif
syscalls.o grafika.o skladacz_obrazu.o: jadro/gui/move_trace.h

.PHONY: test-filesystem-move-host
test-filesystem-move-host: installer-unit-test
	@mkdir -p .installertest
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O0 -g -ffunction-sections -fdata-sections -Wl,--gc-sections -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined testy/test_move_authorization.cpp jadro/fs/storage_format.cpp jadro/fs/psf.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp testy/pzb_kontekst_fixture.cpp -o .installertest/test-move-authorization
	ASAN_OPTIONS=detect_leaks=0 .installertest/test-move-authorization

bursztyn_gui.o syscalls.o: jadro/bws/bws_pliki.h jadro/gui/motyw.h

.PHONY: test-desktop-selection-theme
test-desktop-selection-theme:
	@mkdir -p .motywytest
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined testy/test_desktop_selection_theme.cpp -o .motywytest/test-desktop-selection
	ASAN_OPTIONS=detect_leaks=0 .motywytest/test-desktop-selection

.PHONY: test-file-popup-host
test-file-popup-host:
	@mkdir -p .bursztyn-ui-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined testy/test_file_popup_host.cpp -o .bursztyn-ui-test/test-file-popup
	ASAN_OPTIONS=detect_leaks=0 .bursztyn-ui-test/test-file-popup

.PHONY: test-desktop-settings-host
test-desktop-settings-host:
	@mkdir -p .installertest
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O0 -g -ffunction-sections -fdata-sections -Wl,--gc-sections -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined testy/test_desktop_settings_authorization.cpp jadro/fs/storage_format.cpp jadro/fs/psf.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp testy/pzb_kontekst_fixture.cpp -o .installertest/test-desktop-settings
	ASAN_OPTIONS=detect_leaks=0 .installertest/test-desktop-settings

.PHONY: test-startup-visibility
grafika.o skladacz_obrazu.o kernel.o: jadro/gui/skladacz_obrazu.h
# Host-only: production compositor lifecycle + kernel graphics + boot policy.
test-startup-visibility:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O0 -g0 $(HOST_INCLUDES) -ffunction-sections -fdata-sections -fsanitize=address,undefined testy/test_startup_visibility.cpp -Wl,--gc-sections -o .wm-test/startup-visibility
	ASAN_OPTIONS=detect_leaks=0 .wm-test/startup-visibility
	$(HOST_CXX) -std=c++17 -O0 -g0 $(HOST_INCLUDES) -ffunction-sections -fdata-sections -fsanitize=address,undefined testy/test_boot_graphics.cpp -Wl,--gc-sections -o .wm-test/boot-graphics
	ASAN_OPTIONS=detect_leaks=0 .wm-test/boot-graphics
	$(PYTHON) testy/test_startup_policy.py

# Welcome layer dependencies and deterministic host regression suite.
ekran_powitalny.o: jadro/gui/ekran_powitalny.h jadro/gui/ekran_powitalny_api.h jadro/gui/ui_skala.h $(LOGO_MASKA_H) $(NAPISY_POWITANIA_H)
grafika.o skladacz_obrazu.o kernel.o: jadro/gui/ekran_powitalny_api.h
kernel.o: jadro/rdzen/opcje_startowe.h

.PHONY: test-logo-maska
test-logo-maska:
	$(PYTHON) testy/test_logo_maska.py

.PHONY: test-powitanie
test-powitanie:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -fsanitize=address,undefined testy/test_powitanie.cpp -o .wm-test/powitanie
	ASAN_OPTIONS=detect_leaks=0 .wm-test/powitanie
	$(PYTHON) testy/test_logo_maska.py
	$(PYTHON) testy/test_napisy_powitania.py
	$(PYTHON) testy/test_powitanie_policy.py
	$(MAKE) --no-print-directory test-splash-sekwencja

# Sekwencjonowanie etapow zalezne od prezentacji (przestoje, odrzucone klatki,
# zawiniecie zegara). SPLASH_KLATKI=katalog zapisuje klatki PPM scenariusza z przestojem.
.PHONY: test-splash-sekwencja
test-splash-sekwencja:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -fsanitize=address,undefined testy/test_splash_sekwencja.cpp -o .wm-test/splash-sekwencja
	ASAN_OPTIONS=detect_leaks=0 .wm-test/splash-sekwencja $(SPLASH_KLATKI)

BURSZTYNDIAGSTARTUPREBOOT ?= 0
ifeq ($(BURSZTYNDIAGSTARTUPREBOOT),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGSTARTUPREBOOT=1
endif
grafika.o skladacz_obrazu.o syscalls.o ekran_powitalny.o: jadro/diag/diagnostyka_startu.h
syscalls.o: jadro/gui/ekran_powitalny_api.h jadro/gui/skladacz_obrazu.h

syscalls.o: jadro/gui/cykl_wylaczania_grafiki.h

.PHONY: test-powitanie-reboot
test-powitanie-reboot:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -pthread -fsanitize=address,undefined testy/test_powitanie_reboot.cpp -o .wm-test/powitanie-reboot
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) .wm-test/powitanie-reboot

.PHONY: test-gpu-quiesce-host
test-gpu-quiesce-host:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -fsanitize=address,undefined testy/test_gpu_quiesce_host.cpp -Wl,--gc-sections -o .wm-test/gpu-quiesce
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) .wm-test/gpu-quiesce

# Opt-in sparse splash timing diagnostics; production default has no frame logs.
BURSZTYNDIAGSPLASHTIMING ?= 0
ifeq ($(BURSZTYNDIAGSPLASHTIMING),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGSPLASHTIMING=1
endif

.PHONY: test-splash-timing test-windows-launcher
test-splash-timing:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -DBURSZTYNDIAGSPLASHTIMING=1 -fsanitize=address,undefined testy/test_splash_timing.cpp -o .wm-test/splash-timing
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) .wm-test/splash-timing

test-windows-launcher:
	$(PYTHON) testy/test_windows_launcher_config.py

BURSZTYNDIAGSPLASHFIRSTFRAME ?= 0
ifeq ($(BURSZTYNDIAGSPLASHFIRSTFRAME),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGSPLASHFIRSTFRAME=1
endif
virtio_gpu.o: jadro/diag/diagnostyka_startu.h
grafika.o: sterowniki/virtio/virtio_gpu.h
.PHONY: test-splash-first-frame
test-splash-first-frame:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -DBURSZTYNDIAGSPLASHFIRSTFRAME=1 -fsanitize=address,undefined testy/test_splash_first_frame.cpp -o .wm-test/splash-first-frame
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) .wm-test/splash-first-frame

BURSZTYNDIAGSPLASHRUNTIMEFRAMES ?= 0
ifeq ($(BURSZTYNDIAGSPLASHRUNTIMEFRAMES),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGSPLASHRUNTIMEFRAMES=1
endif
grafika.o ekran_powitalny.o skladacz_obrazu.o virtio_gpu.o virtio_pci.o uefi_gop.o kernel.o: jadro/gui/prezentacja_startu.h jadro/diag/diagnostyka_klatek_startu.h

.PHONY: test-splash-snapshots
test-splash-snapshots:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -fsanitize=address,undefined testy/test_splash_snapshots.cpp -o .wm-test/splash-snapshots
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) .wm-test/splash-snapshots

# Restricted ptrace environments may override only leak checking; ASan/UBSan
# remain compiled into all of these startup verification binaries.
STARTUP_ASAN_OPTIONS ?= detect_leaks=1

.PHONY: test-splash-production-path
STARTUP_HOST_FLAGS := -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -DBURSZTYN_VIRTIO_HOST_TEST -DBURSZTYN_DMA_HOST_TEST -DBURSZTYN_GRAPHICS_HOST_TEST -DBURSZTYN_COMPOSITOR_HOST_TEST -DBURSZTYNDIAGSPLASHRUNTIMEFRAMES=1 -fsanitize=address,undefined -pthread
STARTUP_HOST_SOURCES := testy/test_splash_production_path.cpp sterowniki/grafika/grafika.cpp jadro/gui/ekran_powitalny.cpp jadro/gui/skladacz_obrazu.cpp sterowniki/grafika/uefi_gop.cpp sterowniki/pci/pci.cpp sterowniki/dma.cpp sterowniki/virtio/virtio_pci.cpp sterowniki/virtio/virtqueue.cpp sterowniki/virtio/virtio_rng.cpp sterowniki/virtio/virtio_blk.cpp sterowniki/siec/network_device.cpp sterowniki/virtio/virtio_net.cpp sterowniki/virtio/virtio_gpu.cpp sterowniki/wejscie/input_device.cpp sterowniki/virtio/virtio_input.cpp sterowniki/usb/usb_hid.cpp sterowniki/wejscie/klawiatura.cpp
.wm-test/runtime-host/testy/test_splash_production_path.o .wm-test/runtime-host/pmm.o: STARTUP_HOST_FLAGS += -DBURSZTYN_PMM_HOST_TEST
STARTUP_HOST_OBJECTS := $(addprefix .wm-test/runtime-host/,$(STARTUP_HOST_SOURCES:.cpp=.o))
.wm-test/runtime-host/%.o: %.cpp
	@mkdir -p $(@D)
	$(HOST_CXX) $(HOST_INCLUDES) $(STARTUP_HOST_FLAGS) -MMD -MP -c $< -o $@
-include $(STARTUP_HOST_OBJECTS:.o=.d)
test-splash-production-path: $(STARTUP_HOST_OBJECTS) .wm-test/runtime-host/pmm.o
	@mkdir -p .wm-test
	$(HOST_CXX) $(HOST_INCLUDES) $(STARTUP_HOST_FLAGS) -Wl,--gc-sections $(STARTUP_HOST_OBJECTS) .wm-test/runtime-host/pmm.o -o .wm-test/splash-production-path
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) .wm-test/splash-production-path

# Bootstrap status is shared with kernel early startup; explicit first-build
# edges complement generated dependencies when upgrading an existing worktree.
psf.o kernel.o: jadro/fs/psf.h jadro/fs/psf_bootstrap_status.h
psf.o: jadro/fs/psf_usuwanie.inc jadro/fs/plik_status.h
bursztyn_gui.o syscalls.o: jadro/fs/plik_status.h
kernel.o: jadro/fs/psf_bootstrap.h

PSF_BOOTSTRAP_HOST_FLAGS := -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -Ibiblioteki/mbedtls/include -DBURSZTYN_PSF_HOST_TEST -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined
# aktualizacja.cpp liczy SHA-256 plikow slotu.
PSF_BOOTSTRAP_SHA := $(patsubst %,.brb-build/host/ab/%.c.o,sha256 platform_util)
.PHONY: test-gui-text-input-host test-recursive-delete-host test-file-watch-host
test-file-watch-host:
	@mkdir -p .installertest
	$(HOST_CXX) $(HOST_INCLUDES) $(PSF_BOOTSTRAP_HOST_FLAGS) testy/test_file_watch_host.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp testy/pzb_kontekst_fixture.cpp -o .installertest/test-file-watch
	ASAN_OPTIONS=detect_leaks=0 .installertest/test-file-watch
test-gui-text-input-host:
	@mkdir -p .bursztyn-ui-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined testy/test_gui_text_input.cpp sterowniki/wejscie/klawiatura.cpp -o .bursztyn-ui-test/test-gui-text-input
	ASAN_OPTIONS=detect_leaks=0 .bursztyn-ui-test/test-gui-text-input
test-recursive-delete-host:
	@mkdir -p .installertest
	$(HOST_CXX) $(HOST_INCLUDES) $(PSF_BOOTSTRAP_HOST_FLAGS) testy/test_recursive_delete_host.cpp jadro/fs/storage_format.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp testy/pzb_kontekst_fixture.cpp -o .installertest/test-recursive-delete
	ASAN_OPTIONS=detect_leaks=0 .installertest/test-recursive-delete
.PHONY: test-psf-bootstrap-host
# Faza 4C-D: przenoszenie tworow PSF (migawki wezlow na stercie, wycofanie, fail-closed bez pamieci).
.PHONY: test-psf-przenoszenie-host
test-psf-przenoszenie-host:
	@mkdir -p .installertest
	g++ $(PSF_BOOTSTRAP_HOST_FLAGS) testy/test_psf_przenoszenie_host.cpp jadro/fs/storage_format.cpp -o .installertest/test-psf-przenoszenie
	ASAN_OPTIONS=detect_leaks=1 .installertest/test-psf-przenoszenie
test-psf-bootstrap-host: $(PSF_BOOTSTRAP_SHA)
	@mkdir -p .installertest
	$(HOST_CXX) $(HOST_INCLUDES) $(PSF_BOOTSTRAP_HOST_FLAGS) -DBURSZTYNDIAGPSFBOOTSTRAP=0 testy/test_psf_bootstrap_host.cpp jadro/aktualizacja/aktualizacja.cpp jadro/fs/storage_format.cpp $(PSF_BOOTSTRAP_SHA) -o .installertest/test-psf-bootstrap-normal
	ASAN_OPTIONS=detect_leaks=0 .installertest/test-psf-bootstrap-normal
	$(HOST_CXX) $(HOST_INCLUDES) $(PSF_BOOTSTRAP_HOST_FLAGS) -DBURSZTYNDIAGPSFBOOTSTRAP=1 testy/test_psf_bootstrap_host.cpp jadro/aktualizacja/aktualizacja.cpp jadro/fs/storage_format.cpp $(PSF_BOOTSTRAP_SHA) -o .installertest/test-psf-bootstrap
	ASAN_OPTIONS=detect_leaks=0 .installertest/test-psf-bootstrap


hid_pointer.o: sterowniki/usb/hid_pointer.cpp sterowniki/usb/hid_pointer.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

ohci.o: sterowniki/usb/ohci.cpp sterowniki/usb/ohci.h sterowniki/usb/hid_pointer.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

BURSZTYNDIAGPS2 ?= 0
BURSZTYNDIAGUSBHID ?= 0
ifeq ($(BURSZTYNDIAGPS2),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGPS2=1
endif
ifeq ($(BURSZTYNDIAGUSBHID),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGUSBHID=1
endif

POINTING_HOST_FLAGS := $(if $(filter 1,$(BURSZTYNDIAGXHCIPOINTING)),-DBURSZTYNDIAGXHCIPOINTING=1) $(if $(filter 1,$(BURSZTYNDIAGPS2)),-DBURSZTYNDIAGPS2=1) $(if $(filter 1,$(BURSZTYNDIAGUSBHID)),-DBURSZTYNDIAGUSBHID=1) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -DBURSZTYN_VIRTIO_HOST_TEST -fsanitize=address,undefined -fno-omit-frame-pointer
.PHONY: test-pointing-host
test-pointing-host:
	@mkdir -p .pointingtest
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) testy/test_pointing.cpp sterowniki/usb/hid_pointer.cpp sterowniki/wejscie/input_device.cpp -o .pointingtest/pointing
	.pointingtest/pointing
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) -pthread -DBURSZTYN_PS2_HOST_TEST -DREAL_KEYBOARD=1 testy/test_ps2_controller.cpp sterowniki/wejscie/input_device.cpp sterowniki/wejscie/klawiatura.cpp sterowniki/usb/usb_hid.cpp -o .pointingtest/ps2-controller
	.pointingtest/ps2-controller
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) testy/test_ohci.cpp sterowniki/usb/hid_pointer.cpp sterowniki/wejscie/input_device.cpp -o .pointingtest/ohci
	.pointingtest/ohci
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) -ffunction-sections -fdata-sections -DBURSZTYN_IDT_HOST_TEST testy/test_xhci_pointer.cpp jadro/arch/idt.cpp sterowniki/pci/pci.cpp sterowniki/usb/hid_pointer.cpp sterowniki/usb/xhci_ring.cpp sterowniki/wejscie/input_device.cpp -Wl,--gc-sections -o .pointingtest/xhci-pointer
	.pointingtest/xhci-pointer

mysz.o: jadro/gui/ps2_mouse_parser.h jadro/gui/pointing_diag.h
hid_pointer.o: jadro/gui/pointing_diag.h sterowniki/wejscie/input_device.h
xhci.o usb.o: sterowniki/usb/ohci.h sterowniki/usb/hid_pointer.h

# One bounded shared diagnostic stream; production default is silent.
BURSZTYNDIAGXHCIPOINTING ?= 0
ifeq ($(BURSZTYNDIAGXHCIPOINTING),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGXHCIPOINTING=1
endif
input_device.o mysz.o grafika.o hid_pointer.o xhci.o ohci.o idt.o: jadro/gui/xhci_pointing_diag.h

.PHONY: test-irq-allocation-host
test-irq-allocation-host:
	@mkdir -p .pointingtest
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) -DBURSZTYN_IDT_HOST_TEST -ffunction-sections -fdata-sections jadro/arch/idt.cpp testy/test_irq_allocation.cpp -Wl,--gc-sections -o .pointingtest/irq-allocation
	.pointingtest/irq-allocation

.PHONY: test-pointer-regression-host
test-pointer-regression-host:
	@mkdir -p .pointingtest
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) testy/test_pointer_regression.cpp sterowniki/usb/hid_pointer.cpp sterowniki/wejscie/input_device.cpp -o .pointingtest/pointer-regression
	.pointingtest/pointer-regression
	$(PYTHON) testy/test_pointer_boot_order.py
input_device.o grafika.o hid_pointer.o: jadro/gui/pointer_coordinates.h

.PHONY: test-pointer-graphics-host
test-pointer-graphics-host: $(filter-out .wm-test/runtime-host/testy/test_splash_production_path.o,$(STARTUP_HOST_OBJECTS))
	$(HOST_CXX) $(HOST_INCLUDES) $(STARTUP_HOST_FLAGS) -DBURSZTYN_PMM_HOST_TEST -Wl,--gc-sections testy/test_pointer_graphics.cpp sterowniki/usb/hid_pointer.cpp $^ -o .wm-test/pointer-graphics
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) .wm-test/pointer-graphics

# Host frontend model -> QEMU event -> production InputDevice -> production
# cursor/hit-test, at every supported resolution (docs/virtio-gpu-mouse-reliability-2026-11-11.md).
.PHONY: test-mouse-pipeline-host
test-mouse-pipeline-host: $(filter-out .wm-test/runtime-host/testy/test_splash_production_path.o,$(STARTUP_HOST_OBJECTS))
	$(HOST_CXX) $(HOST_INCLUDES) $(STARTUP_HOST_FLAGS) -DBURSZTYN_PMM_HOST_TEST -Wl,--gc-sections testy/test_mouse_pipeline_host.cpp sterowniki/usb/hid_pointer.cpp $^ -o .wm-test/mouse-pipeline
	@for r in 800x600 1024x768 1280x720 1920x1080 2560x1440; do \
		ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) UBSAN_OPTIONS=halt_on_error=1 .wm-test/mouse-pipeline $${r%x*} $${r#*x} || exit 1; \
	done

# Physical hardware diagnostics: bounded, deferred, no polling or timing changes.
BURSZTYNDIAGXHCIPHYSICALMOUSE ?= 0
ifeq ($(BURSZTYNDIAGXHCIPHYSICALMOUSE),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGXHCIPHYSICALMOUSE=1
endif
xhci.o: sterowniki/usb/xhci_hw.h
xhci.o hid_pointer.o input_device.o: sterowniki/usb/xhci_physical_diag.h

.PHONY: test-xhci-physical-mouse-host
test-xhci-physical-mouse-host:
	@mkdir -p .pointingtest
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) -DBURSZTYN_XHCI_HOST_TEST -DBURSZTYN_IDT_HOST_TEST -DBURSZTYNDIAGXHCIPHYSICALMOUSE=0 -ffunction-sections -fdata-sections testy/test_xhci_physical_mouse.cpp jadro/arch/idt.cpp sterowniki/pci/pci.cpp sterowniki/usb/hid_pointer.cpp sterowniki/usb/xhci_ring.cpp sterowniki/wejscie/input_device.cpp -Wl,--gc-sections -o .pointingtest/xhci-physical-mouse-production
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 .pointingtest/xhci-physical-mouse-production
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) -DBURSZTYN_XHCI_HOST_TEST -DBURSZTYN_IDT_HOST_TEST -DBURSZTYNDIAGXHCIPHYSICALMOUSE=1 -ffunction-sections -fdata-sections testy/test_xhci_physical_mouse.cpp jadro/arch/idt.cpp sterowniki/pci/pci.cpp sterowniki/usb/hid_pointer.cpp sterowniki/usb/xhci_ring.cpp sterowniki/wejscie/input_device.cpp -Wl,--gc-sections -o .pointingtest/xhci-physical-mouse
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 .pointingtest/xhci-physical-mouse

BURSZTYNDIAGINPUTCOEXISTENCE ?= 0
ifeq ($(BURSZTYNDIAGINPUTCOEXISTENCE),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGINPUTCOEXISTENCE=1
endif

.PHONY: test-input-coexistence-host
test-input-coexistence-host:
	python3 testy/test_input_diagnostic_parity.py

BURSZTYNDIAGBOOTXHCITIMING ?= 0
BURSZTYNDIAGVIRTIOINPUTQEMU ?= 0
BURSZTYNDIAGVIRTIOINPUTFORENSIC ?= 0
ifeq ($(BURSZTYNDIAGVIRTIOINPUTFORENSIC),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGVIRTIOINPUTFORENSIC=1
endif
ifeq ($(BURSZTYNDIAGBOOTXHCITIMING),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGBOOTXHCITIMING=1
endif
ifeq ($(BURSZTYNDIAGVIRTIOINPUTQEMU),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGVIRTIOINPUTQEMU=1
endif

.PHONY: test-launcher-parity
test-launcher-parity:
	$(PYTHON) testy/test_launcher_parity.py

.PHONY: test-unix-launcher
test-unix-launcher:
	$(PYTHON) testy/test_unix_launcher.py

# Wybor dzwieku w launcherach (Linux: atrapa QEMU/pactl/pw-cli; Windows: statycznie lub pwsh -PrintArgv).
.PHONY: test-launcher-audio
test-launcher-audio:
	$(PYTHON) testy/test_launcher_audio.py

.PHONY: test-virtio-input-qemu-parity-host
test-virtio-input-qemu-parity-host:
	$(PYTHON) testy/test_virtio_input_qemu_parity.py

.PHONY: test-virtio-input-forensic-host
test-virtio-input-forensic-host:
	@mkdir -p .virtiotest/forensic-validation
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -DBURSZTYN_VIRTIO_HOST_TEST -DBURSZTYN_PMM_HOST_TEST -DBURSZTYN_DMA_HOST_TEST -DBURSZTYNDIAGVIRTIOINPUTFORENSIC=$(BURSZTYNDIAGVIRTIOINPUTFORENSIC) -fsanitize=address,undefined -pthread sterowniki/pci/pci.cpp jadro/mm/pmm.cpp sterowniki/dma.cpp sterowniki/virtio/virtio_pci.cpp sterowniki/virtio/virtqueue.cpp sterowniki/virtio/virtio_rng.cpp sterowniki/virtio/virtio_blk.cpp sterowniki/siec/network_device.cpp sterowniki/virtio/virtio_net.cpp sterowniki/virtio/virtio_gpu.cpp sterowniki/wejscie/input_device.cpp sterowniki/virtio/virtio_input.cpp sterowniki/usb/usb_hid.cpp sterowniki/wejscie/klawiatura.cpp testy/test_virtio_input_forensic.cpp -o .virtiotest/forensic-validation/queue-$(BURSZTYNDIAGVIRTIOINPUTFORENSIC)
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) UBSAN_OPTIONS=halt_on_error=1 .virtiotest/forensic-validation/queue-$(BURSZTYNDIAGVIRTIOINPUTFORENSIC)

.PHONY: test-usb-composite-host
test-usb-composite-host:
	@mkdir -p .pointingtest
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) -no-pie testy/test_usb_composite.cpp sterowniki/usb/hid_pointer.cpp sterowniki/wejscie/input_device.cpp -o .pointingtest/usb-composite
	.pointingtest/usb-composite

.PHONY: test-xhci-multi-host
test-xhci-multi-host:
	@mkdir -p .pointingtest
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) -no-pie -DBURSZTYN_BOOT_TIMING_HOST_TEST -DBURSZTYN_XHCI_HOST_TEST -DBURSZTYN_IDT_HOST_TEST -ffunction-sections -fdata-sections testy/test_xhci_multi.cpp jadro/arch/idt.cpp sterowniki/pci/pci.cpp sterowniki/usb/hid_pointer.cpp sterowniki/usb/xhci_ring.cpp sterowniki/wejscie/input_device.cpp -Wl,--gc-sections -o .pointingtest/xhci-multi
	.pointingtest/xhci-multi

.PHONY: test-xhci-multi-qemu
test-xhci-multi-qemu: all
	$(PYTHON) testy/test_xhci_multi_qemu.py
	$(PYTHON) testy/test_xhci_multi_qemu.py --virtio-input

# Native read-only system diagnostics utility (.cebula / BUR v1).
diagnostyka_tmp.o: programy/diagnostyka/diagnostyka.cpp programy/diagnostyka/model.h jadro/diag/diagnostyka_systemu_abi.h jadro/diag/diagnostyka_systemu_format.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -fstack-usage -c $< -o $@

diagnostyka_blob.o: diagnostyka_tmp.o bursztyn_gui.o programy/diagnostyka/diagnostyka_linker.ld
	$(LD) $(BUR_ORPHANS) -T $(call bur_linker,programy/diagnostyka/diagnostyka_linker.ld) $(RING3_LDFLAGS) diagnostyka_tmp.o bursztyn_gui.o -o diagnostyka.elf
	$(BUR_CONVERT) diagnostyka.elf diagnostyka.bin
	$(PYTHON) narzedzia/kompresuj_blob.py diagnostyka.bin diagnostyka.bin.bz
	$(LD) -r -b binary diagnostyka.bin.bz -o diagnostyka_blob.o

# Menedzer zadan (.cebula / BUR): telemetria procesow BWS 103, zakonczenie BWS 104 (docs/menedzer-zadan.md).
MENEDZER_ZADAN_ZRODLA := programy/menedzer_zadan/menedzer_zadan.cpp programy/menedzer_zadan/okno.h programy/menedzer_zadan/model.h programy/menedzer_zadan/urzadzenia.h jadro/bws/procesy_migawka.h jadro/bws/urzadzenia_telemetria.h jadro/bws/bws_api.h jadro/gui/desktop_entries.h
menedzer_zadan_tmp.o: $(MENEDZER_ZADAN_ZRODLA) $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -fstack-usage -c $< -o $@

menedzer_zadan_blob.o: menedzer_zadan_tmp.o bursztyn_gui.o programy/menedzer_zadan/menedzer_zadan_linker.ld
	$(LD) $(BUR_ORPHANS) -T $(call bur_linker,programy/menedzer_zadan/menedzer_zadan_linker.ld) $(RING3_LDFLAGS) menedzer_zadan_tmp.o bursztyn_gui.o -o menedzer_zadan.elf
	$(BUR_CONVERT) menedzer_zadan.elf menedzer_zadan.bin
	$(PYTHON) narzedzia/kompresuj_blob.py menedzer_zadan.bin menedzer_zadan.bin.bz
	$(LD) -r -b binary menedzer_zadan.bin.bz -o menedzer_zadan_blob.o

# Kalendarz (.cebula / BUR): siatka BursztynUI::Kalendarz, data z BWS 9 (czas lokalny V1), tylko prawo "okna".
KALENDARZ_ZRODLA := programy/kalendarz/kalendarz.cpp programy/kalendarz/okno.h programy/kalendarz/model.h bursztyn_ui/data_systemowa.h jadro/bws/czas_lokalny.h
kalendarz_tmp.o: $(KALENDARZ_ZRODLA) $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -c $< -o $@

kalendarz_blob.o: kalendarz_tmp.o bursztyn_gui.o programy/kalendarz/kalendarz_linker.ld
	$(LD) $(BUR_ORPHANS) -T $(call bur_linker,programy/kalendarz/kalendarz_linker.ld) $(RING3_LDFLAGS) kalendarz_tmp.o bursztyn_gui.o -o kalendarz.elf
	$(BUR_CONVERT) kalendarz.elf kalendarz.bin
	$(PYTHON) narzedzia/kompresuj_blob.py kalendarz.bin kalendarz.bin.bz
	$(LD) -r -b binary kalendarz.bin.bz -o kalendarz_blob.o

# Grajek 1.0 (.cebula / BUR): odtwarzacz muzyki BursztynUI, WAV + MP3 (dr_mp3, public domain / MIT-0), PCM przez
# BWS 110. Tylko dekoder MP3 jest kompilowany z SSE2 (minimp3 liczy w float; tak jak BSF i Husarz). Okladki: wspolny
# dekoder obrazow Ring 3 (image_ring3.o + btp_ring3.o). Prawa: okna, pliki_czytaj, ustawienia_aplikacji.
GRAJEK_NAGLOWKI := $(wildcard programy/grajek/*.h) programy/grajek/zewnetrzne/dr_mp3.h jadro/bws/pcm_api.h obrazy/dekoder_obrazu.h
grajek_tmp.o: programy/grajek/grajek.cpp $(GRAJEK_NAGLOWKI) $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -DGRAJEK_RING3=1 -Os -c $< -o $@

grajek_mp3_tmp.o: programy/grajek/dekoder_mp3.cpp $(GRAJEK_NAGLOWKI)
	$(CXX) $(RING3_FLAGS) -DGRAJEK_RING3=1 -msse2 -mfpmath=sse -mno-avx -Os -c $< -o $@

grajek_blob.o: grajek_tmp.o grajek_mp3_tmp.o image_ring3.o btp_ring3.o bursztyn_gui.o programy/kalendarz/kalendarz_linker.ld
	$(LD) $(BUR_ORPHANS) -T $(call bur_linker,programy/kalendarz/kalendarz_linker.ld) $(RING3_LDFLAGS) grajek_tmp.o grajek_mp3_tmp.o image_ring3.o btp_ring3.o bursztyn_gui.o -o grajek.elf
	$(BUR_CONVERT) grajek.elf grajek.bin
	$(PYTHON) narzedzia/kompresuj_blob.py grajek.bin grajek.bin.bz
	$(LD) -r -b binary grajek.bin.bz -o grajek_blob.o

ikona_app_grajek_blob.o: ikonki/app_grajek.png
	$(LD) -r -b binary $< -o $@

# Grafiki uzytkownika dla Grajka (docs/grajek.md, "Grafiki"): ikony przyciskow z ikonki/grajek/ (nazwy ze spacjami,
# dlatego zaleznosc od katalogu i narzedzia, nie od wildcard) przeskalowane przy budowaniu do 128x128 RGBA
# (narzedzia/przygotuj_zasoby_grajka.py, oryginaly tylko czytane) oraz plyta winylowa ikonki/plyta_winylowa.jpg
# osadzona BEZ zmian. Pliki trafiaja do /ikonki/grajek_*.png i /ikonki/grajek_plyta_winylowa.jpg (live i instalacja).
GRAJEK_ZASOBY_DIR := grajek_zasoby
GRAJEK_IKONY := poprzedni odtworz pauza stop nastepny wycisz odswiez dodaj w_gore w_dol usun wyczysc zapisz wczytaj losowo powtarzanie powtarzanie_jeden w_tle wizualizacja
GRAJEK_IKONY_PNG := $(foreach a,$(GRAJEK_IKONY),$(GRAJEK_ZASOBY_DIR)/grajek_$(a).png)
$(GRAJEK_ZASOBY_DIR)/.gotowe: narzedzia/przygotuj_zasoby_grajka.py ikonki/grajek ikonki/plyta_winylowa.jpg
	$(PYTHON) narzedzia/przygotuj_zasoby_grajka.py $(GRAJEK_ZASOBY_DIR)
	@touch $@
grajek_zasoby_blob.o: $(GRAJEK_ZASOBY_DIR)/.gotowe ikonki/plyta_winylowa.jpg
	$(LD) -r -b binary $(GRAJEK_IKONY_PNG) ikonki/plyta_winylowa.jpg -o $@

# Testy hosta Grajka (ASan/UBSan): logika (WAV, ID3, MP3 z syntetycznych ramek, konwersje, korektor, analiza, silnik na
# mikserze jadra z symulacja BWS 110, biblioteka, kolejka/M3U8, konfiguracja, okladka) oraz okno BursztynUI.
GRAJEK_TEST_ZRODLA := programy/grajek/dekoder_mp3.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp
.PHONY: test-grajek-host test-grajek-ui-host test-grajek-ui-ttf-host test-grajek test-grajek-ciaglosc-host
# Ciaglosc odtwarzania: gleboka kolejka jadra i PCM_PAUSE (prawdziwy mikser), przestoje producenta, pauza, przewijanie
# bez starych probek, scalanie zadan przewijania, przewijanie MP3 (indeks przyrostowy, TOC Xing, uszkodzone pliki).
test-grajek-ciaglosc-host: $(GRAJEK_ZASOBY_DIR)/.gotowe
	@mkdir -p .bsf-test
	g++ -std=c++17 -O1 -g -Wall -Wextra -I. -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_grajek_ciaglosc_host.cpp $(GRAJEK_TEST_ZRODLA) -lz -o .bsf-test/grajek-ciaglosc
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/grajek-ciaglosc

test-grajek-host: $(GRAJEK_ZASOBY_DIR)/.gotowe
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -I. -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_grajek_host.cpp $(GRAJEK_TEST_ZRODLA) -lz -o .bsf-test/grajek
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/grajek

test-grajek-ui-host: $(GRAJEK_ZASOBY_DIR)/.gotowe
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -Ibursztyn_ui -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_grajek_ui_host.cpp $(GRAJEK_TEST_ZRODLA) -lz -o .bsf-test/grajek-ui
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/grajek-ui

# Bursztynowy Importer Plikow (narzedzie hosta, Python + Tkinter): testy na jednorazowych obrazach.
# Narzedzie psf_obraz_host jest budowane z produkcyjnego kodu PSF jadra i sluzy jako niezalezny czytnik.
IMPORTER_TEST_DIR := .importer-test
$(IMPORTER_TEST_DIR)/psf_obraz_host: narzedzia/bursztynowy_importer/psf_obraz_host.cpp jadro/fs/psf.cpp jadro/fs/psf.h jadro/fs/storage_format.cpp jadro/fs/storage_format.h jadro/fs/psf_bootstrap.h
	@mkdir -p $(IMPORTER_TEST_DIR)
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined $< jadro/fs/storage_format.cpp jadro/fs/psf.cpp -lcrypto -o $@

$(IMPORTER_TEST_DIR)/grajek_e2e: testy/test_importer_grajek_host.cpp jadro/fs/psf.cpp jadro/fs/storage_format.cpp programy/grajek/dekoder_mp3.cpp $(wildcard programy/grajek/*.h) testy/grajek_fixtures.h
	@mkdir -p $(IMPORTER_TEST_DIR)
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined $< jadro/fs/storage_format.cpp jadro/fs/psf.cpp programy/grajek/dekoder_mp3.cpp -o $@

# Sterownik Intel ICH AC97 (rdzen + silnik PCM) na emulatorze kontrolera/kodeka; polityka wyboru wyjscia audio.
.PHONY: test-ac97-host
test-ac97-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -I. -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_ac97_host.cpp -o .bsf-test/ac97
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/ac97

.PHONY: test-magazyn-host
test-magazyn-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined testy/test_magazyn_host.cpp jadro/fs/storage_format.cpp jadro/fs/psf.cpp -o .bsf-test/magazyn
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/magazyn
	$(PYTHON) testy/test_muzyka_opcjonalna.py

.PHONY: test-importer
test-importer: $(IMPORTER_TEST_DIR)/psf_obraz_host $(IMPORTER_TEST_DIR)/grajek_e2e
	BURSZTYN_PSF_HOST=$(abspath $(IMPORTER_TEST_DIR)/psf_obraz_host) BURSZTYN_GRAJEK_E2E=$(abspath $(IMPORTER_TEST_DIR)/grajek_e2e) $(PYTHON) testy/test_bursztynowy_importer.py

# Instalator: rzeczywisty manifest instalacji (z kernel.cpp + modulow wpisu instalatora w $(ISO_DIR)) na jednorazowych
# obrazach w .installertest/ - produkcyjny PSF/GPT i modul kontroli plikow (jadro/gui/instalacja_plikow.h).
# Wymaga katalogu plikow ISO (make -j1 drzewo-testowe); nigdy nie dotyka wirtualny_dysk.img.
.PHONY: test-instalacja-host
test-instalacja-host:
	@test -f $(INWENTARZ_ISO) && test -f $(ISO_DIR)/boot/zdjecia.pak || { echo "Brak $(INWENTARZ_ISO): uruchom najpierw make -j1 drzewo-testowe"; exit 1; }
	@mkdir -p .installertest
	rm -rf .installertest/manifest
	$(PYTHON) testy/test_instalator_zrodla_planu.py
	$(PYTHON) narzedzia/instalator/manifest_instalacji.py $(ISO_DIR) .installertest/manifest
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_instalacja_host.cpp jadro/fs/storage_format.cpp jadro/fs/psf.cpp -lcrypto -o .installertest/test-instalacja
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .installertest/test-instalacja .installertest/manifest/manifest.tsv $(ISO_DIR)/boot/zdjecia.pak .installertest
	rm -rf .installertest/manifest

# Pojemnosc planu instalatora: produkcyjne fragmenty kernel.cpp na jednorazowych obrazach, 0-641 plikow, bledy pamieci
# i dysku (ASan/UBSan). Czesc z manifestem produkcyjnym wymaga zbudowanego $(ISO_DIR); bez niego jest pomijana jawnie.
.PHONY: test-instalator-pojemnosc
test-instalator-pojemnosc:
	@mkdir -p .installertest
	@if test -f $(INWENTARZ_ISO); then rm -rf .installertest/manifest-pojemnosc; \
		$(PYTHON) narzedzia/instalator/manifest_instalacji.py $(ISO_DIR) .installertest/manifest-pojemnosc && \
		HOST_CXX="$(HOST_CXX)" $(PYTHON) testy/test_instalator_pojemnosc.py .installertest/manifest-pojemnosc/manifest.tsv; \
	else HOST_CXX="$(HOST_CXX)" $(PYTHON) testy/test_instalator_pojemnosc.py; fi

# Pelny przebieg instalatora na hoscie: kontrola zrodel i tozsamosci dysku przed pierwszym zapisem, galeria, 640 plikow.
# Wymaga zbudowanego $(ISO_DIR); nie uruchamia QEMU, obrazy dyskow sa jednorazowe.
.PHONY: test-instalator-przebieg
test-instalator-przebieg:
	@test -f $(INWENTARZ_ISO) || { echo "Brak $(INWENTARZ_ISO): uruchom najpierw make -j1 drzewo-testowe"; exit 1; }
	@mkdir -p .installertest && rm -rf .installertest/manifest-przebieg
	$(PYTHON) narzedzia/instalator/manifest_instalacji.py $(ISO_DIR) .installertest/manifest-przebieg
	HOST_CXX="$(HOST_CXX)" $(PYTHON) testy/test_instalator_przebieg.py .installertest/manifest-przebieg/manifest.tsv $(ISO_DIR) $(BRB_BUILD)/uefi/brb-x64.efi

# Faza 6-R-P: wiersze '[INSTALL] progress=' instalatora niemalejace (zrodlo + pomocniki postepu; bez ISO i QEMU).
.PHONY: test-instalator-postep-host
test-instalator-postep-host:
	@mkdir -p .installertest
	$(PYTHON) testy/test_instalator_postep_logu.py
	g++ -std=c++17 -O1 -g -Wall -Wextra -I. -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_instalator_postep_host.cpp -o .installertest/test-instalator-postep
	UBSAN_OPTIONS=halt_on_error=1 .installertest/test-instalator-postep

.PHONY: test-ikony-alfa-host
# Ikony PNG z alfa (ASan/UBSan): wspolne skalowanie IkonaPNG/ObrazIkony bez obwodek z koloru spod A=0, kompozycja
# na ciemnym/jasnym/kolorowym tle; syntetyczne i prawdziwe ikony (grajek_zasoby = oryginaly uzytkownika, ikonki).
test-ikony-alfa-host: $(GRAJEK_ZASOBY_DIR)/.gotowe
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -I. -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_ikony_alfa_host.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp -o .bsf-test/ikony-alfa
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/ikony-alfa $(GRAJEK_ZASOBY_DIR) ikonki

.PHONY: test-muzyka-pak-host
test-muzyka-pak-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_muzyka_pak_host.cpp -lcrypto -o .bsf-test/muzyka-pak
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/muzyka-pak

# Okno Aktualizacji z prawdziwymi czcionkami TTF: stany, uklad, przyciski, klawiatura. Podglady: AKTUALIZACJE_PODGLADY=katalog.
# Ocena startow w logach proby A/B: kontrolowana awaria 1.0.3 jest dozwolona, GRUB, inne awarie i ciche restarty nie.
.PHONY: test-proba-ab-starty
test-proba-ab-starty:
	$(PYTHON) testy/test_proba_ab_starty.py

# Czesci sa niezalezne i krotkie; test nie uruchamia maszyny wirtualnej.
AKTUALIZACJE_UI_CZESCI ?= uklad-ciemny uklad-jasny przebieg stabilnosc-ciemny stabilnosc-jasny motyw
.PHONY: test-aktualizacje-ui-ttf-host
test-aktualizacje-ui-ttf-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -Ibursztyn_ui -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections testy/test_aktualizacje_ui_ttf_host.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -lz -Wl,--gc-sections -o .bsf-test/aktualizacje-ui-ttf
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 sh -e -c 'for c in $(AKTUALIZACJE_UI_CZESCI); do .bsf-test/aktualizacje-ui-ttf $$c $(AKTUALIZACJE_PODGLADY); done'

# Uklad okna Grajka z prawdziwymi czcionkami TTF (BSF, DejaVu z czcionki/ttf) - metryki natywnego BursztynUI.
test-grajek-ui-ttf-host: $(GRAJEK_ZASOBY_DIR)/.gotowe
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -Ibursztyn_ui -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections testy/test_grajek_ui_ttf_host.cpp $(GRAJEK_TEST_ZRODLA) bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -lz -Wl,--gc-sections -o .bsf-test/grajek-ui-ttf
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/grajek-ui-ttf

.PHONY: test-zasoby-grajka
test-zasoby-grajka:
	$(PYTHON) testy/test_zasoby_grajka.py

# Punkty kontrolne pracy audio w dlugich petlach jadra (sterta, VirtIO-BLK, AHCI): przerwy w muzyce przy innych
# aplikacjach (jadro/dzwiek/punkt_kontrolny_audio.h).
.PHONY: test-punkt-audio-host
test-punkt-audio-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -I. -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_punkt_kontrolny_audio_host.cpp -o .bsf-test/punkt-audio
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/punkt-audio
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_punkt_audio_ahci_host.cpp -o .bsf-test/punkt-audio-ahci
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/punkt-audio-ahci
	$(PYTHON) testy/test_punkt_kontrolny_audio.py

test-grajek: test-grajek-host test-grajek-ciaglosc-host test-grajek-ui-host test-grajek-ui-ttf-host test-muzyka-pak-host test-zasoby-grajka test-magazyn-host test-punkt-audio-host

# Kalendarz: komponent BursztynUI::Kalendarz (wzgledem niezaleznej referencji dat), ABI BWS 9 (czas lokalny V1),
# aplikacja Kalendarz i polozenie panelu paska zadan (ASan/UBSan).
.PHONY: test-kalendarz-host test-zasobnik-host
# Bursztynowy Zasobnik (docs/bursztynowy-zasobnik.md): rejestr/uklad/glify/panele WM, kolejka powiadomien, glosnosc
# HDA i budowa odpowiedzi BWS 107-109 wobec atrapy jadra.
test-zasobnik-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -Ibursztyn_ui -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_zasobnik_host.cpp -o .bsf-test/zasobnik
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/zasobnik

test-kalendarz-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -Ibursztyn_ui -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_kalendarz_host.cpp -o .bsf-test/kalendarz
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/kalendarz

# Testy hosta Menedzera zadan: czysta logika jadra (rozliczanie CPU, pamiec z tablic stron, polityka zakonczenia,
# ABI BWS 103/104), model aplikacji, rejestracja (pulpit/Start/ikony) i okno BursztynUI z ASan/UBSan.
.PHONY: test-menedzer-zadan-host
test-menedzer-zadan-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -Ibursztyn_ui -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_menedzer_zadan_host.cpp -o .bsf-test/menedzer-zadan
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/menedzer-zadan

# Telemetria urzadzen (BWS 105, docs/menedzer-zadan-monitorowanie.md): liczniki BlockDevice, rejestr NetworkDevice,
# budowa odpowiedzi jadra i model urzadzen Menedzera zadan (ASan/UBSan).
.PHONY: test-telemetria-urzadzen-host
test-telemetria-urzadzen-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -DBURSZTYN_NET_HOST_TEST -fsanitize=address,undefined -fno-omit-frame-pointer sterowniki/siec/network_device.cpp testy/test_telemetria_urzadzen_host.cpp -o .bsf-test/telemetria-urzadzen
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 .bsf-test/telemetria-urzadzen

# Kazda slaba referencja w obiektach jadra musi trafic w definicje w obrazie (regresja zlego linkage hooka
# usun_warstwe, ktory zostawial okna-duchy po BWS 97/104).
.PHONY: test-slabe-hooki-jadra
test-slabe-hooki-jadra: $(KERNEL)
	$(PYTHON) testy/test_slabe_hooki_jadra.py $(KERNEL) $(filter %.o,$(OBJS))

.PHONY: test-diagnostyka-systemu-host
test-diagnostyka-systemu-host:
	@mkdir -p .input-test/diagnostyka
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -pthread $(HOST_INCLUDES) -DDIAG_HOST_TEST -DBURSZTYN_VIRTIO_HOST_TEST -fsanitize=address,undefined jadro/diag/diagnostyka_systemu.cpp jadro/diag/diagnostyka_systemu_bws.cpp sterowniki/wejscie/input_device.cpp testy/test_diagnostyka_systemu.cpp -o .input-test/diagnostyka/host
	ASAN_OPTIONS=detect_leaks=1 .input-test/diagnostyka/host

.PHONY: test-diagnostyka-qemu
test-diagnostyka-qemu: all
	$(PYTHON) testy/test_diagnostyka_qemu.py

.PHONY: test-diagnostyka-xhci-host
test-diagnostyka-xhci-host:
	@mkdir -p .input-test/diagnostyka
	$(HOST_CXX) $(HOST_INCLUDES) $(POINTING_HOST_FLAGS) -no-pie -DDIAG_HOST_TEST -DBURSZTYN_BOOT_TIMING_HOST_TEST -DBURSZTYN_XHCI_HOST_TEST -DBURSZTYN_IDT_HOST_TEST -ffunction-sections -fdata-sections testy/test_diagnostyka_xhci.cpp jadro/diag/diagnostyka_systemu.cpp jadro/arch/idt.cpp sterowniki/pci/pci.cpp sterowniki/usb/hid_pointer.cpp sterowniki/usb/xhci_ring.cpp sterowniki/wejscie/input_device.cpp -Wl,--gc-sections -o .input-test/diagnostyka/xhci
	.input-test/diagnostyka/xhci

.PHONY: test-diagnostyka-packaging
test-diagnostyka-packaging: diagnostyka_blob.o
	$(PYTHON) testy/test_diagnostyka_packaging.py

.PHONY: test-husarz-engine-host test-husarz-runtime-host

test-husarz-engine-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -g -Wall -Wextra -Wpedantic -Werror -fsanitize=address,undefined -fno-omit-frame-pointer $(HOST_INCLUDES) testy/test_husarz_engine.cpp -o .husarz-test/engine
	ASAN_OPTIONS=detect_leaks=1 .husarz-test/engine

test-husarz-runtime-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -fno-inline -g -Wall -Wextra -Wpedantic -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections $(HOST_INCLUDES) testy/test_husarz_runtime.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp -Wl,--gc-sections -o .husarz-test/runtime
	ASAN_OPTIONS=detect_leaks=1 .husarz-test/runtime

.PHONY: test-husarz-qemu
test-husarz-qemu: iso
	$(PYTHON) testy/test_husarz_qemu.py --kernel $(BRB_DEV_DRZEWO)/system_operacyjny.bin

.PHONY: test-user-fault-policy test-user-fault-qemu-build

test-user-fault-policy:
	@mkdir -p .husarz-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined testy/test_user_fault_policy.cpp -o .husarz-test/user-fault-policy
	.husarz-test/user-fault-policy

# Substitute only the browser payload in a separate linked test kernel. The
# production kernel, browser BUR and ordinary ISO are never overwritten.
test-user-fault-qemu-build: all
	@mkdir -p .husarz-test/user-fault
	$(CC) $(ASM_FLAGS) -c narzedzia/fixtures/husarz/user_fault.S -o .husarz-test/user-fault/probe.o
	$(LD) --gc-sections -T $(call bur_linker,$(PRZEGLADARKA_LINKER)) $(RING3_LDFLAGS) .husarz-test/user-fault/probe.o ring3_ssp.o -o .husarz-test/user-fault/probe.elf
	$(BUR_CONVERT) .husarz-test/user-fault/probe.elf .husarz-test/user-fault/przegladarka.bin
	cd .husarz-test/user-fault && $(LD) -r -b binary przegladarka.bin -o probe-blob.o
	$(CXX) $(KERNEL_LDFLAGS) -o .husarz-test/user-fault/kernel.bin $(filter-out przegladarka_blob.o,$(OBJS)) .husarz-test/user-fault/probe-blob.o -lgcc

.PHONY: test-user-page-fault-qemu-build
test-user-page-fault-qemu-build: all
	@mkdir -p .husarz-test/user-page-fault
	$(CC) $(ASM_FLAGS) -DHUSARZ_FAULT_PAGE=1 -c narzedzia/fixtures/husarz/user_fault.S -o .husarz-test/user-page-fault/probe.o
	$(LD) --gc-sections -T $(call bur_linker,$(PRZEGLADARKA_LINKER)) $(RING3_LDFLAGS) .husarz-test/user-page-fault/probe.o ring3_ssp.o -o .husarz-test/user-page-fault/probe.elf
	$(BUR_CONVERT) .husarz-test/user-page-fault/probe.elf .husarz-test/user-page-fault/przegladarka.bin
	cd .husarz-test/user-page-fault && $(LD) -r -b binary przegladarka.bin -o probe-blob.o
	$(CXX) $(KERNEL_LDFLAGS) -o .husarz-test/user-page-fault/kernel.bin $(filter-out przegladarka_blob.o,$(OBJS)) .husarz-test/user-page-fault/probe-blob.o -lgcc

.PHONY: test-husarz-stack
test-husarz-stack: przegladarka_tmp.o
	$(PYTHON) testy/test_husarz_stack.py

.PHONY: test-husarz-fidelity-host
test-husarz-fidelity-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -g -Wall -Wextra -Wpedantic -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie $(HOST_INCLUDES) testy/test_husarz_fidelity.cpp -o .husarz-test/fidelity
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .husarz-test/fidelity

.PHONY: test-husarz-layout-host
test-husarz-layout-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -g -Wall -Wextra -Wpedantic -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie $(HOST_INCLUDES) testy/test_husarz_layout.cpp -o .husarz-test/layout
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .husarz-test/layout

.PHONY: test-husarz-performance-host
test-husarz-performance-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -g -Wall -Wextra -Wpedantic -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie $(HOST_INCLUDES) testy/test_husarz_performance.cpp -o .husarz-test/performance
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .husarz-test/performance

.PHONY: test-husarz-selection-host
test-husarz-selection-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -g -Wall -Wextra -Wpedantic -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie $(HOST_INCLUDES) testy/test_husarz_selection.cpp -o .husarz-test/selection
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .husarz-test/selection

.PHONY: test-husarz-gif-host
test-husarz-gif-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Wno-unused-function -Wno-unused-parameter -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie $(HOST_INCLUDES) testy/test_husarz_gif.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp -o .husarz-test/gif
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .husarz-test/gif

.PHONY: test-husarz-javascript-host
test-husarz-javascript-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -g -Wall -Wextra -Wno-misleading-indentation -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie $(HOST_INCLUDES) testy/test_husarz_javascript.cpp -o .husarz-test/javascript
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .husarz-test/javascript

.PHONY: test-fpu-host
test-fpu-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -O2 -mno-sse -mno-sse2 -mno-mmx $(HOST_INCLUDES) testy/test_fpu_host.cpp -o .husarz-test/fpu
	.husarz-test/fpu

fpu_probe_tmp.o: programy/fpu_probe.cpp jadro/arch/fpu.h jadro/gui/bursztyn_gui.h
	$(CXX) $(RING3_FLAGS) -mgeneral-regs-only -I. -Os -c $< -o $@
fpu_probe_blob.o: fpu_probe_tmp.o bursztyn_gui_minimal.o $(PRZEGLADARKA_LINKER)
	$(LD) --defsym=HUSARZ_WORKER_BUILD=1 --gc-sections -T $(call bur_linker,$(PRZEGLADARKA_LINKER)) $(RING3_LDFLAGS) fpu_probe_tmp.o bursztyn_gui_minimal.o -o fpu_probe.elf
	$(BUR_CONVERT) fpu_probe.elf fpu_probe.bin
	$(PYTHON) narzedzia/kompresuj_blob.py fpu_probe.bin fpu_probe.bin.bz
	$(LD) -r -b binary fpu_probe.bin.bz -o $@

.PHONY: test-kernel-simd
test-kernel-simd: $(KERNEL)
	$(PYTHON) testy/test_kernel_simd.py $(KERNEL)

.PHONY: test-network-lease-host
test-network-lease-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-pie -no-pie $(HOST_INCLUDES) testy/test_network_lease.cpp -o .husarz-test/network-lease
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .husarz-test/network-lease

.PHONY: test-husarz-css-host
test-husarz-css-host:
	@mkdir -p .husarz-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O0 -g -Wall -Wextra -Wpedantic -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie $(HOST_INCLUDES) testy/test_husarz_css_compat.cpp -o .husarz-test/css-compat
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .husarz-test/css-compat

.PHONY: test-husarz-bidi-host
test-husarz-bidi-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections $(HOST_INCLUDES) testy/test_husarz_bidi.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/husarz-bidi
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/husarz-bidi

.PHONY: bench-husarz-bidi
bench-husarz-bidi:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O2 -fno-pie -no-pie -ffunction-sections -fdata-sections $(HOST_INCLUDES) testy/bench_husarz_bidi.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/bench-husarz-bidi
	.bsf-test/bench-husarz-bidi

.PHONY: test-bsf-host
test-bsf-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections testy/test_bsf.cpp bsf/bsf.cpp -Wl,--gc-sections -o .bsf-test/bsf-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/bsf-host

.PHONY: test-bsf-ui-host
test-bsf-ui-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O0 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections $(HOST_INCLUDES) testy/test_bsf_ui.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/ui-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/ui-host

.PHONY: profile-bsf-host
profile-bsf-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O2 -ffunction-sections -fdata-sections narzedzia/profile_bsf.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/profile
	.bsf-test/profile

.PHONY: test-desktop-ttf-host
test-desktop-ttf-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O0 -g0 -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections $(HOST_INCLUDES) testy/test_desktop_ttf.cpp bursztyn_ui/ikona_png.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/desktop-ttf-host
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/desktop-ttf-host

.PHONY: test-slider-pixels-host
test-slider-pixels-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-pie -no-pie -ffunction-sections -fdata-sections testy/test_slider_pixels.cpp -Wl,--gc-sections -o .bsf-test/slider-pixels
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/slider-pixels

.PHONY: test-desktop-rubber-host
test-desktop-rubber-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O0 -g0 -DBURSZTYN_RUBBER_ONLY -fsanitize=address,undefined -fno-pie -no-pie -ffunction-sections -fdata-sections $(HOST_INCLUDES) testy/test_desktop_ttf.cpp bursztyn_ui/ikona_png.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/rubber-interleave-final
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/rubber-interleave-final

wsparcie_mecenasi_blob.o: dane/sponsorze/mecenasi.txt
	$(LD) -r -b binary $< -o $@

wsparcie_sponsorzy_blob.o: dane/sponsorze/sponsorzy.txt
	$(LD) -r -b binary $< -o $@

wsparcie_wkladtworczy_blob.o: dane/sponsorze/wkladtworczy.txt
	$(LD) -r -b binary $< -o $@

.PHONY: test-display-geometry-host test-display-snapshot-host
test-display-geometry-host: $(filter-out .wm-test/runtime-host/testy/test_splash_production_path.o,$(STARTUP_HOST_OBJECTS)) .wm-test/runtime-host/pmm.o
	$(HOST_CXX) $(HOST_INCLUDES) $(STARTUP_HOST_FLAGS) -DBURSZTYN_PMM_HOST_TEST -Wl,--gc-sections testy/test_display_geometry_host.cpp jadro/gui/ekran_format.cpp $^ -o .wm-test/display-geometry
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) UBSAN_OPTIONS=halt_on_error=1 .wm-test/display-geometry

test-display-snapshot-host:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -fsanitize=address,undefined testy/test_display_snapshot.cpp -Wl,--gc-sections jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp testy/pzb_kontekst_fixture.cpp -o .wm-test/display-snapshot
	ASAN_OPTIONS=$(STARTUP_ASAN_OPTIONS) UBSAN_OPTIONS=halt_on_error=1 .wm-test/display-snapshot

# Keep new retained-paint dependencies explicit for checkouts carrying older .d files.
grafika.o syscalls.o bursztyn_gui_base.o bursztyn_gui_minimal.o menedzer_okien_tmp.o: jadro/bws/bws_gui_batch.h
skladacz_obrazu.o: jadro/gui/desktop_modeset.h jadro/gui/display_geometry.h
menedzer_okien_tmp.o: jadro/gui/desktop_selection_paint.h

.PHONY: test-settings-themes-power-host
test-settings-themes-power-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O0 -g -fsanitize=address,undefined -fno-pie -no-pie -ffunction-sections -fdata-sections testy/test_settings_themes_power.cpp bursztyn_ui/ikona_png.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp -Wl,--gc-sections -o .bsf-test/settings-themes-power
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/settings-themes-power

menedzer_okien_tmp.o: jadro/gui/start_menu_ui.h obrazy/dekoder_obrazu.h
# Kalendarz paska zadan (klik zegara) i data z BWS 9.
menedzer_okien_tmp.o: jadro/gui/kalendarz_paska.h jadro/gui/taskbar_clock.h jadro/gui/start_menu_model.h jadro/gui/app_icons.h jadro/gui/app_identity.h jadro/bws/czas_lokalny.h

ikona_zasilania_blob.o: ikonki/przyciskzasilania.png
	$(LD) -r -b binary $< -o $@

ikona_uruchomponownie_blob.o: ikonki/przyciskuruchomponownie.png
	$(LD) -r -b binary $< -o $@

ikona_zamknij_blob.o: ikonki/przyciskzamknij.png
	$(LD) -r -b binary $< -o $@

ikona_uspij_blob.o: ikonki/przyciskuspij.png
	$(LD) -r -b binary $< -o $@

ikona_zablokuj_blob.o: ikonki/przyciskzablokuj.png
	$(LD) -r -b binary $< -o $@

ikona_nav_wstecz_blob.o: ikonki/nav_wstecz.png
	$(LD) -r -b binary $< -o $@

ikona_nav_dalej_blob.o: ikonki/nav_dalej.png
	$(LD) -r -b binary $< -o $@

ikona_nav_wgore_blob.o: ikonki/nav_wgore.png
	$(LD) -r -b binary $< -o $@

ikona_folder_blob.o: ikonki/folder.png
	$(LD) -r -b binary $< -o $@

ikona_plik_blob.o: ikonki/plik.png
	$(LD) -r -b binary $< -o $@

ikona_app_notatnik_blob.o: ikonki/app_notatnik.png
	$(LD) -r -b binary $< -o $@

ikona_app_kalkulator_blob.o: ikonki/app_kalkulator.png
	$(LD) -r -b binary $< -o $@

ikona_app_husarz_blob.o: ikonki/app_husarz.png
	$(LD) -r -b binary $< -o $@

ikona_app_testy_blob.o: ikonki/app_testy.png
	$(LD) -r -b binary $< -o $@

ikona_app_snake_blob.o: ikonki/app_snake.png
	$(LD) -r -b binary $< -o $@

ikona_app_eksplorator_blob.o: ikonki/app_eksplorator.png
	$(LD) -r -b binary $< -o $@

ikona_app_obrazy_blob.o: ikonki/app_obrazy.png
	$(LD) -r -b binary $< -o $@

ikona_app_demo_ui_blob.o: ikonki/app_demo_ui.png
	$(LD) -r -b binary $< -o $@

ikona_app_kontrolki2_blob.o: ikonki/app_kontrolki2.png
	$(LD) -r -b binary $< -o $@

ikona_app_kontrolki3_blob.o: ikonki/app_kontrolki3.png
	$(LD) -r -b binary $< -o $@

ikona_app_kontrolki4_blob.o: ikonki/app_kontrolki4.png
	$(LD) -r -b binary $< -o $@

ikona_app_aktualizacje_blob.o: ikonki/app_aktualizacje.png
	$(LD) -r -b binary $< -o $@

ikona_app_ustawienia_blob.o: ikonki/app_ustawienia.png
	$(LD) -r -b binary $< -o $@

ikona_app_test_dzwieku_blob.o: ikonki/app_test_dzwieku.png
	$(LD) -r -b binary $< -o $@

ikona_app_diagnostyka_blob.o: ikonki/app_diagnostyka.png
	$(LD) -r -b binary $< -o $@

ikona_app_shell_blob.o: ikonki/app_shell.png
	$(LD) -r -b binary $< -o $@

ikona_app_ustawienia_ekranu_blob.o: ikonki/app_ustawienia_ekranu.png
	$(LD) -r -b binary $< -o $@

ikona_app_menedzer_zadan_blob.o: ikonki/app_menedzer_zadan.png
	$(LD) -r -b binary $< -o $@

ikona_app_kalendarz_blob.o: ikonki/app_kalendarz.png
	$(LD) -r -b binary $< -o $@

ikona_app_tapety_blob.o: ikonki/app_tapety.png
	$(LD) -r -b binary $< -o $@

ikona_png_ring3.o: bursztyn_ui/ikona_png.cpp bursztyn_ui/ikona_png.h
	$(CXX) $(RING3_FLAGS) -Os -fstack-usage -c $< -o $@

.PHONY: test-power-png-host
test-power-png-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-pie -no-pie -fno-omit-frame-pointer obrazy/test_ikona_png.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp -o .bsf-test/power-png-decoder
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/power-png-decoder

image_png_ring3.o: obrazy/dekoder_obrazu.cpp obrazy/dekoder_obrazu.h obrazy/vendor/stb_image.h
	$(CXX) $(RING3_FLAGS) -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -Os -DBURSZTYN_PNG_ONLY=1 -fstack-usage -c $< -o $@

.PHONY: test-stack-protector-host test-stack-protector-qemu test-stack-protector test-bws-abuse-qemu test-fuzz-smoke fuzz-extended test-bur-v2-aslr-host test-security-hardening
test-stack-protector-host:
	@mkdir -p .ssp-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -fsanitize=address,undefined testy/test_stack_protector_host.cpp -o .ssp-test/test_ssp_asan
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .ssp-test/test_ssp_asan
	$(HOST_CXX) -std=c++17 -O2 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -fstack-protector-strong -DBURSZTYN_SSP_DEATH_TEST=1 testy/test_stack_protector_host.cpp -o .ssp-test/test_ssp_death
	.ssp-test/test_ssp_death

test-stack-protector-qemu: all drzewo-testowe
	$(PYTHON) testy/test_stack_protector_qemu.py

test-stack-protector: test-stack-protector-host test-stack-protector-qemu

test-bws-abuse-qemu: all drzewo-testowe
	$(PYTHON) testy/test_bws_abuse_qemu.py

test-fuzz-smoke:
	$(PYTHON) narzedzia/run_fuzz_suite.py --mode=smoke

fuzz-extended:
	$(PYTHON) narzedzia/run_fuzz_suite.py --mode=extended

test-bur-v2-aslr-host:
	@mkdir -p .aslr-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Wpedantic $(HOST_INCLUDES) -DBURSZTYN_LOADER_HOST_TEST -fsanitize=address,undefined jadro/fs/loader.cpp testy/test_bur_v2_aslr_host.cpp -o .aslr-test/test_bur_v2_aslr_host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .aslr-test/test_bur_v2_aslr_host

# Host-only security slice (szybki fragment gate'u security).
test-security-host: test-stack-protector-host test-bur-v2-aslr-host test-fuzz-smoke

# Pelny gate bezpieczenstwa: host + QEMU SSP/abuse + guard-page.
# Opcjonalnie: make test-security STACK_AUDIT=1
test-security: test-security-host test-stack-protector-qemu test-bws-abuse-qemu test-guard-page
	@if [ "$(STACK_AUDIT)" = "1" ]; then $(MAKE) audit-stos-jadra; fi

# Alias wstecznie kompatybilny — teraz obejmuje tez QEMU abuse i guard-page.
test-security-hardening: test-security

# Szybki lokalny gate przed commitem (bez fuzz-extended).
test-smoke: test-stack-protector-host test-bur-v2-aslr-host test-fuzz-smoke \
	test-virtio-pci test-motywy-unit test-wm-click-routing test-normal-boot \
	test-startup-visibility test-compositor-cursor test-powitanie

test: test-smoke

# Regresja produktowa (dluzsza matryca QEMU/host).
test-regression: test-virtio-qemu test-virtio-blk-qemu test-virtio-net-qemu \
	test-virtio-gpu-qemu test-virtio-input-qemu \
	test-ota installer-test \
	test-husarz-engine-host test-input-coexistence-host \
	test-hda-regression-qemu

# Nocny przebieg: security + regression + pelny fuzz.
test-nightly: test-security test-regression fuzz-extended

# Orkiestrator z timeoutami i raportem JSON w .local-ci/
MODE ?= smoke
test-local-suite:
	$(PYTHON) narzedzia/run_local_suite.py --mode=$(MODE)


.PHONY: bur-format-force bur-v1 bur-v2 test-bur-v2-qemu test-bur-v2-converter
.bur-format-config: bur-format-force
	@printf '%s\n' '$(BUR_FORMAT)' > $@.tmp
	@cmp -s $@.tmp $@ || mv $@.tmp $@
	@rm -f $@.tmp
aktualizacje_tmp.o bsf_bitmap.o bsf_core.o bsf_runtime.o bsf_terminal.o btp_ring3.o bursztyn_gui_base.o bursztyn_gui_minimal_base.o demo_ui_tmp.o diagnostyka_tmp.o ekran_format_ring3.o ekran_tmp.o eksplorator_tmp.o fpu_probe_tmp.o husarz_worker_tmp.o ikona_png_ring3.o image_png_ring3.o image_ring3.o instalator_tmp.o kalkulator_tmp.o kontrolki2_tmp.o kontrolki3tmp.o kontrolki4tmp.o menedzer_okien_tmp.o menedzer_zadan_tmp.o tarcza_tmp.o kalendarz_tmp.o grajek_tmp.o grajek_mp3_tmp.o notatnik_tmp.o przegladarka_obrazow_tmp.o przegladarka_tmp.o repro_tmp.o ring3_ssp.o shell_tmp.o snake_tmp.o okno_informacyjne_tmp.o tapety_tmp.o test_dzwieku_tmp.o test_tmp.o ustawienia_tmp.o: .bur-format-config
bur-v1:
	$(MAKE) BUR_FORMAT=1 all ustawienia_blob.o
bur-v2:
	$(MAKE) BUR_FORMAT=2 all ustawienia_blob.o

test-bur-v2-qemu: all
	$(PYTHON) narzedzia/test_bur_v2_qemu.py

.PHONY: test-bsf-graphemes-host
test-bsf-graphemes-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-pie -no-pie narzedzia/test_bsf_graphemes.cpp bsf/bsf.cpp -o .bsf-test/graphemes
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/graphemes

bsf_core.o: bsf/unicode.inc bsf/unicode_data.inc

.PHONY: test-notepad-unicode-host
test-notepad-unicode-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -fcoroutines -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections -I. narzedzia/test_notepad_unicode.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/notepad-unicode
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/notepad-unicode

.PHONY: test-notatnik-polski-host
test-notatnik-polski-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -fcoroutines -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections -I. testy/test_notatnik_polski_host.cpp sterowniki/wejscie/klawiatura.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/notatnik-polski
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/notatnik-polski

.PHONY: test-notepad-bidi-host
test-notepad-bidi-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -fcoroutines -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections -I. testy/test_notepad_bidi.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/notepad-bidi
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/notepad-bidi

.PHONY: test-bursztynui-bidi-host
test-bursztynui-bidi-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -fcoroutines -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections -I. testy/test_bursztynui_bidi.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/bursztynui-bidi
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/bursztynui-bidi

.PHONY: bench-notepad-bidi
bench-notepad-bidi:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -fcoroutines -O2 -fno-pie -no-pie -ffunction-sections -fdata-sections -I. testy/bench_notepad_bidi.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/bench-notepad-bidi
	.bsf-test/bench-notepad-bidi

.PHONY: fuzz-bsf-coverage-host
fuzz-bsf-coverage-host:
	@mkdir -p .bsf-test/fuzz-corpus
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fsanitize-coverage=trace-pc -fno-omit-frame-pointer -fno-pie -ffunction-sections -fdata-sections -c bsf/bsf.cpp -o .bsf-test/bsf-coverage.o
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections narzedzia/fuzz_bsf_coverage.cpp .bsf-test/bsf-coverage.o -Wl,--gc-sections -o .bsf-test/fuzz-bsf-coverage
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/fuzz-bsf-coverage czcionki/ttf/DejaVuSans.ttf .bsf-test/fuzz-corpus 10000

.PHONY: bsf-editor-observer
bsf-editor-observer: .bsf-test/editor-observer.json
.bsf-test/editor-observer.json: narzedzia/bsf_editor_observer.cpp programy/notatnik/notatnik.cpp $(wildcard bursztyn_ui/*.h) bsf/edit.h
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -fcoroutines -O0 -ffunction-sections -fdata-sections -Wno-invalid-offsetof $< -Wl,--gc-sections -o .bsf-test/editor-observer
	.bsf-test/editor-observer > $@

.PHONY: test-usb-keyboard-repeat-host
test-usb-keyboard-repeat-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-pie -no-pie -I. narzedzia/test_usb_keyboard_repeat.cpp -o .bsf-test/usb-keyboard-repeat
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/usb-keyboard-repeat

.PHONY: test-bsf-resources-host
test-bsf-resources-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fcheck-new -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections -I. narzedzia/test_bsf_resources.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/resources
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/resources

bsf_terminal.o: bsf/terminal.cpp bsf/terminal.h bsf/terminal_width.inc
	$(CXX) $(RING3_FLAGS) -Os -c $< -o $@

.PHONY: test-shell-ttf-host
test-shell-ttf-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -DBSF_NATIVE=1 -ffunction-sections -fdata-sections -fsanitize=address,undefined -fno-pie -no-pie testy/test_shell_terminal.cpp bsf/bsf.cpp bsf/terminal.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/shell-ttf
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/shell-ttf

.PHONY: bsf-display-layout
bsf-display-layout:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -I. -ffunction-sections -fdata-sections narzedzia/bsf_display_layout.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/display-layout-generator
	.bsf-test/display-layout-generator

.PHONY: bsf-installer-observer
bsf-installer-observer:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -fcoroutines -O0 -ffunction-sections -fdata-sections -I. narzedzia/bsf_installer_observer.cpp -Wl,--gc-sections -o .bsf-test/installer-observer
	.bsf-test/installer-observer > .bsf-test/installer-observer.json

.PHONY: test-package-signature-host
test-package-signature-host: test_dzwieku_blob.o
	$(PYTHON) testy/test_podpis_paczki.py

# Bounded graphics telemetry is shared by production and host fixtures.
grafika.o skladacz_obrazu.o virtio_gpu.o ekran.o: jadro/gui/graphics_perf.h

grafika.o skladacz_obrazu.o ekran.o kernel.o: jadro/gui/display_mode_policy.h

grafika.o skladacz_obrazu.o: jadro/gui/graphics_copy.h

bufory_grafiki.o: jadro/gui/graphics_perf.h
.PHONY: test-display-mode-policy
test-display-mode-policy:
	@mkdir -p .wm-test
	$(HOST_CXX) -std=c++17 -O2 -I. -fsanitize=address,undefined testy/test_display_mode_policy.cpp -o .wm-test/display-mode-policy
	.wm-test/display-mode-policy

# The source moved to jadro/mm; retain the shared host fixture object path.
.wm-test/runtime-host/pmm.o: jadro/mm/pmm.cpp
	@mkdir -p $(@D)
	$(HOST_CXX) $(HOST_INCLUDES) $(STARTUP_HOST_FLAGS) -MMD -MP -c $< -o $@

virtio_gpu.o: jadro/gui/display_mode_policy.h
