# ============================================================================
# 11. BIBLIOTEKA GUI RING 3
# ============================================================================

stack_protector.o: jadro/mm/stack_protector.cpp jadro/mm/stack_protector.h jadro/mm/stos_jadra.h jadro/bws/scheduler.h
	$(CXX) $(KERNEL_CXXFLAGS) -fno-stack-protector -c $< -o $@

ring3_ssp.o: jadro/mm/ring3_ssp.cpp jadro/mm/stack_protector.h jadro/bws/bws_api.h
	$(CXX) $(RING3_FLAGS) -fno-stack-protector -Os -ffunction-sections -fdata-sections -c $< -o $@

# BSF 2.0 text layout (UAX #9, OpenType GSUB/GPOS, shared layout). Ring 3
# only; no libc mem* symbols exist there, so loop->memcpy idioms are disabled.
# Host builds link the static Unicode blob; Ring 3 fetches it via BWS 51/2.
BSF2_CORE := bsf/unicode_props.cpp bsf/bidi.cpp bsf/otl.cpp bsf/shape.cpp bsf/layout.cpp
BSF2_SOURCES := $(BSF2_CORE) bsf/unicode_layout_static.cpp
BSF2_HEADERS := bsf/text.h bsf/otl.h bsf/shape.h bsf/layout.h bsf/bsf.h bsf/unicode_layout.h bsf/unicode_layout_index.h
BSF2_OBJECTS := bsf2_props.o bsf2_bidi.o bsf2_otl.o bsf2_shape.o bsf2_layout.o bsf2_unicode_bws.o
BSF2_FLAGS = $(RING3_FLAGS) -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -fno-tree-loop-distribute-patterns -Os -fstack-usage
bsf2_unicode_bws.o: bsf/unicode_layout_bws.cpp $(BSF2_HEADERS) jadro/gui/bursztyn_gui.h
	$(CXX) $(BSF2_FLAGS) -c $< -o $@
bsf2_props.o: bsf/unicode_props.cpp $(BSF2_HEADERS)
	$(CXX) $(BSF2_FLAGS) -c $< -o $@
bsf2_bidi.o: bsf/bidi.cpp $(BSF2_HEADERS)
	$(CXX) $(BSF2_FLAGS) -c $< -o $@
# BSF 2.2: GPOS VariationIndex deltas use the float ItemVariationStore code
# (same SSE policy as bsf_core.o).
bsf2_otl.o: bsf/otl.cpp $(BSF2_HEADERS)
	$(CXX) $(BSF2_FLAGS) -msse2 -mfpmath=sse -mno-avx -c $< -o $@
bsf2_shape.o: bsf/shape.cpp $(BSF2_HEADERS)
	$(CXX) $(BSF2_FLAGS) -c $< -o $@
bsf2_layout.o: bsf/layout.cpp $(BSF2_HEADERS)
	$(CXX) $(BSF2_FLAGS) -c $< -o $@

bursztyn_gui.o: bursztyn_gui_base.o bsf_core.o bsf_runtime.o bsf_bitmap.o $(BSF2_OBJECTS) ring3_ssp.o
	$(LD) -r bursztyn_gui_base.o bsf_core.o bsf_runtime.o bsf_bitmap.o $(BSF2_OBJECTS) ring3_ssp.o -o $@

# Legacy LTR-only GUI library (BSF_COMPLEX_TEXT=0), kept as an explicit
# per-app opt-out. Every app is embedded in the kernel image, which must end
# below 15 MiB (RING3_BASE - 1 MiB guard). Since the desktop sample BMPs moved
# to Multiboot2 modules (2026-11-11) there is room for the BSF 2.0 engine in
# every GUI app, so the list is empty: to opt an app out, add its *_tmp.o
# here AND link it with $(BSF_APP_GUI) instead of $(BSF_APP_GUI).
BSF_LTR_APPS_TMP :=
BSF_APP_GUI := bursztyn_gui.o
$(BSF_LTR_APPS_TMP): RING3_FLAGS += -DBSF_COMPLEX_TEXT=0
bursztyn_gui_base_ltr.o: jadro/gui/bursztyn_gui.cpp jadro/gui/bursztyn_gui.h bsf/runtime.h
	$(CXX) $(RING3_FLAGS) -DBSF_COMPLEX_TEXT=0 -Os -ffunction-sections -fdata-sections -c $< -o $@
bsf_runtime_ltr.o: bsf/runtime.cpp bsf/runtime.h bsf/config.h $(BSF2_HEADERS)
	$(CXX) $(RING3_FLAGS) -DBSF_COMPLEX_TEXT=0 -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -Os -fstack-usage -c $< -o $@
bursztyn_gui_ltr.o: bursztyn_gui_base_ltr.o bsf_core.o bsf_runtime_ltr.o bsf_bitmap.o ring3_ssp.o
	$(LD) -r bursztyn_gui_base_ltr.o bsf_core.o bsf_runtime_ltr.o bsf_bitmap.o ring3_ssp.o -o $@

bursztyn_gui_base.o: jadro/gui/bursztyn_gui.cpp jadro/gui/bursztyn_gui.h bsf/runtime.h
	$(CXX) $(RING3_FLAGS) -Os -ffunction-sections -fdata-sections -c $< -o $@

# Background resource workers/FPU probes have no font renderer.
bursztyn_gui_minimal_base.o: jadro/gui/bursztyn_gui.cpp jadro/gui/bursztyn_gui.h
	$(CXX) $(RING3_FLAGS) -UBSF_NATIVE -Os -ffunction-sections -fdata-sections -c $< -o $@

bursztyn_gui_minimal.o: bursztyn_gui_minimal_base.o ring3_ssp.o
	$(LD) -r bursztyn_gui_minimal_base.o ring3_ssp.o -o $@

BSF_CORE_INCLUDES := bsf/cff.inc bsf/variations.inc bsf/inflate.inc bsf/png.inc bsf/color.inc
bsf_core.o: bsf/bsf.cpp bsf/bsf.h bsf/vendor/stb_truetype.h $(BSF_CORE_INCLUDES)
	$(CXX) $(RING3_FLAGS) -msse2 -mfpmath=sse -mno-avx -Os -fstack-usage -c $< -o $@

bsf_runtime.o: bsf/runtime.cpp bsf/runtime.h bsf/config.h $(BSF2_HEADERS)
	$(CXX) $(RING3_FLAGS) -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -Os -fstack-usage -c $< -o $@

bsf_bitmap.o: bsf/bitmap.cpp bsf/runtime.h
	$(CXX) $(RING3_FLAGS) -Os -c $< -o $@


# ============================================================================
# 12. SHELL .bur
# ============================================================================

shell_tmp.o: programy/shell/shell.cpp programy/shell/shell_terminal.h programy/shell/shell_context.h programy/shell/shell_sponsors.h jadro/rdzen/wersja_systemu.h jadro/gui/bursztyn_gui.h bursztyn_ui/czcionka.h bursztyn_ui/rysowanie.h bursztyn_ui/pasek_przewijania.h bursztyn_ui/menu_kontekstowe.h
	$(CXX) $(RING3_FLAGS) -I. -Os -fstack-usage -c $< -o $@

.PHONY: shellblob.o
shellblob.o: shell_blob.o

shell_blob.o: shell_tmp.o bsf_terminal.o bursztyn_gui.o programy/shell/shell_bsf_linker.ld
	$(LD) -T $(call bur_linker,programy/shell/shell_bsf_linker.ld) $(RING3_LDFLAGS) \
		shell_tmp.o bsf_terminal.o bursztyn_gui.o -o shell.elf
	$(BUR_CONVERT) shell.elf shell.bin
	$(PYTHON) narzedzia/kompresuj_blob.py shell.bin shell.bin.bz
	$(LD) -r -b binary shell.bin.bz -o shell_blob.o

# ============================================================================
# 13. PRZEGLADARKA HUSSAR .bur
# ============================================================================

HUSARZ_DEBUG ?= 0
HUSARZ_RESOURCE_DEBUG ?= $(HUSARZ_DEBUG)
HUSARZ_PERF ?= 0
BSF_PROFILE ?= 0
.PHONY: bsf-profile-config-force
.bsf-test/profile-build-config: bsf-profile-config-force
	@mkdir -p .bsf-test
	@$(PYTHON) -c "from pathlib import Path; p=Path('$@'); v='profile=$(BSF_PROFILE)'; p.write_text(v) if not p.exists() or p.read_text()!=v else None"
menedzer_okien_tmp.o: .bsf-test/profile-build-config
.PHONY: husarz-build-config-force
.husarz-test/build-config: husarz-build-config-force
	@mkdir -p .husarz-test
	@$(PYTHON) -c "from pathlib import Path; p=Path('$@'); v='debug=$(HUSARZ_RESOURCE_DEBUG) perf=$(HUSARZ_PERF)'; p.write_text(v) if not p.exists() or p.read_text()!=v else None"
przegladarka_tmp.o husarz_worker_tmp.o: .husarz-test/build-config jadro/siec/http_target.h
tls.o: jadro/siec/http_target.h
przegladarka_tmp.o: programy/przegladarka/przegladarka.cpp $(MAKE_SOURCES) programy/http_kody.h jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h) $(wildcard programy/husarz/*.h) $(wildcard programy/husarz/*.inc)
	$(CXX) $(RING3_FLAGS) -msse2 -mfpmath=sse -mno-avx -fcoroutines -fcheck-new -DHUSARZ_DEBUG_RESOURCES=$(HUSARZ_RESOURCE_DEBUG) -DHUSARZ_PERF=$(HUSARZ_PERF) -I. -Os -fstack-usage -ffunction-sections -fdata-sections -c $< -o $@

przegladarka_blob.o: przegladarka_tmp.o bursztyn_gui.o image_ring3.o btp_ring3.o $(PRZEGLADARKA_LINKER)
	$(LD) --gc-sections -T $(call bur_linker,$(PRZEGLADARKA_LINKER)) $(RING3_LDFLAGS) \
		przegladarka_tmp.o bursztyn_gui.o image_ring3.o btp_ring3.o -o przegladarka.elf
	$(BUR_CONVERT) przegladarka.elf przegladarka.bin
	$(PYTHON) narzedzia/kompresuj_blob.py przegladarka.bin przegladarka.bin.bz
	$(LD) -r -b binary przegladarka.bin.bz -o przegladarka_blob.o

husarz_worker_tmp.o: programy/przegladarka/przegladarka.cpp $(MAKE_SOURCES) $(wildcard programy/husarz/*.h) $(wildcard programy/husarz/*.inc)
	$(CXX) $(RING3_FLAGS) -msse2 -mfpmath=sse -mno-avx -fcoroutines -fcheck-new -DHUSARZ_DEBUG_RESOURCES=$(HUSARZ_RESOURCE_DEBUG) -DHUSARZ_PERF=$(HUSARZ_PERF) -DHUSARZ_WORKER_ONLY=1 -Wno-unused-function -I. -Os -fstack-usage -ffunction-sections -fdata-sections -c $< -o $@

# BSF 2.2: the resource worker decodes WOFF/WOFF2 (web fonts are parsed in
# this separate low-privilege process; Brotli is linked nowhere else).
# Vendored Brotli decoder (bsf/vendor/brotli, v1.1.0, MIT) — WOFF2 only.
BROTLI_DEC_SOURCES := $(wildcard bsf/vendor/brotli/dec/*.c) $(addprefix bsf/vendor/brotli/common/,constants.c context.c dictionary.c platform.c shared_dictionary.c transform.c)
RING3_CFLAGS = $(filter-out -std=gnu++17 -fno-rtti -fno-threadsafe-statics -fcheck-new $(WARN_CXX),$(RING3_FLAGS)) -std=gnu11 -w
BROTLI_RING3_OBJECTS := $(patsubst bsf/vendor/brotli/%.c,.ring3-brotli/%.o,$(BROTLI_DEC_SOURCES))
.ring3-brotli/%.o: bsf/vendor/brotli/%.c $(TOOLCHAIN_CONFIG)
	@mkdir -p $(dir $@)
	$(CC) $(RING3_CFLAGS) -Ibsf/vendor/brotli/include -Os -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -c $< -o $@
webfont_ring3.o: bsf/webfont.cpp bsf/webfont.h bsf/bsf.h
	$(CXX) $(RING3_FLAGS) -Ibsf/vendor/brotli/include -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 -Os -c $< -o $@
HUSARZ_WORKER_FONT_OBJECTS := bsf_core.o webfont_ring3.o $(BROTLI_RING3_OBJECTS)
husarz_worker_blob.o: husarz_worker_tmp.o bursztyn_gui_minimal.o image_ring3.o btp_ring3.o $(HUSARZ_WORKER_FONT_OBJECTS) $(PRZEGLADARKA_LINKER)
	$(LD) --defsym=HUSARZ_WORKER_BUILD=1 --gc-sections -T $(call bur_linker,$(PRZEGLADARKA_LINKER)) $(RING3_LDFLAGS) husarz_worker_tmp.o bursztyn_gui_minimal.o image_ring3.o btp_ring3.o $(HUSARZ_WORKER_FONT_OBJECTS) -o husarz_worker.elf
	$(BUR_CONVERT) husarz_worker.elf husarz_worker.bin
	$(PYTHON) narzedzia/kompresuj_blob.py husarz_worker.bin husarz_worker.bin.bz
	$(LD) -r -b binary husarz_worker.bin.bz -o husarz_worker_blob.o

# ============================================================================
# 14. NOTATNIK .bur
# ============================================================================

notatnik_tmp.o: programy/notatnik/notatnik.cpp jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c $< -o $@

notatnik_blob.o: notatnik_tmp.o bursztyn_gui.o $(NOTATNIK_LINKER)
	$(LD) --gc-sections -T $(call bur_linker,$(NOTATNIK_LINKER)) $(RING3_LDFLAGS) \
		notatnik_tmp.o bursztyn_gui.o -o notatnik.elf
	$(BUR_CONVERT) notatnik.elf notatnik.bin
	$(PYTHON) narzedzia/kompresuj_blob.py notatnik.bin notatnik.bin.bz
	$(LD) -r -b binary notatnik.bin.bz -o notatnik_blob.o

# ============================================================================
# 15. EKSPLORATOR PLIKOW .bur
# ============================================================================

eksplorator_tmp.o: programy/eksplorator/eksplorator-plikow.cpp jadro/gui/desktop_entries.h jadro/gui/bursztyn_gui.h jadro/gui/plik_popup_ui.h jadro/gui/plik_operacje_ui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -ffunction-sections -fdata-sections -fstack-usage -c $< -o $@

eksplorator_blob.o: eksplorator_tmp.o bursztyn_gui.o $(EKSPLORATOR_LINKER)
	$(LD) -T $(call bur_linker,$(EKSPLORATOR_LINKER)) $(RING3_LDFLAGS) \
		eksplorator_tmp.o bursztyn_gui.o -o eksplorator.elf
	$(BUR_CONVERT) eksplorator.elf eksplorator.bin
	$(PYTHON) narzedzia/kompresuj_blob.py eksplorator.bin eksplorator.bin.bz
	$(LD) -r -b binary eksplorator.bin.bz -o eksplorator_blob.o

# ============================================================================
# 16. KALKULATOR .bur
# ============================================================================

kalkulator_tmp.o: programy/kalkulator/kalkulator.cpp jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c $< -o $@

kalkulator_blob.o: kalkulator_tmp.o $(BSF_APP_GUI) $(KALKULATOR_LINKER)
	$(LD) --gc-sections -T $(call bur_linker,$(KALKULATOR_LINKER)) $(RING3_LDFLAGS) \
		kalkulator_tmp.o $(BSF_APP_GUI) -o kalkulator.elf
	$(BUR_CONVERT) kalkulator.elf kalkulator.bin
	$(PYTHON) narzedzia/kompresuj_blob.py kalkulator.bin kalkulator.bin.bz
	$(LD) -r -b binary kalkulator.bin.bz -o kalkulator_blob.o

# Test
test_tmp.o: programy/test/test.cpp jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c $< -o $@

test_blob.o: test_tmp.o ekran_format_ring3.o btp_ring3.o $(BSF_APP_GUI) programy/test/test_linker.ld
	$(LD) --gc-sections -T $(call bur_linker,programy/test/test_linker.ld) $(RING3_LDFLAGS) \
		test_tmp.o ekran_format_ring3.o btp_ring3.o $(BSF_APP_GUI) -o test.elf
	$(BUR_CONVERT) test.elf test.bin
	$(PYTHON) narzedzia/kompresuj_blob.py test.bin test.bin.bz
	$(LD) -r -b binary test.bin.bz -o test_blob.o

# BursztynUI Demo
demo_ui_tmp.o: programy/demo_ui/demo_ui.cpp jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -ffunction-sections -fdata-sections -c $< -o $@

demo_ui_blob.o: demo_ui_tmp.o $(BSF_APP_GUI) programy/demo_ui/demo_ui_linker.ld
	$(LD) --gc-sections -T $(call bur_linker,programy/demo_ui/demo_ui_linker.ld) $(RING3_LDFLAGS) \
		demo_ui_tmp.o $(BSF_APP_GUI) -o demo_ui.elf
	$(BUR_CONVERT) demo_ui.elf demo_ui.bin
	$(PYTHON) narzedzia/kompresuj_blob.py demo_ui.bin demo_ui.bin.bz
	$(LD) -r -b binary demo_ui.bin.bz -o demo_ui_blob.o

# BursztynUI Kontrolki 2
kontrolki2_tmp.o: programy/kontrolki2/kontrolki2.cpp jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -ffunction-sections -fdata-sections -c $< -o $@

kontrolki2_blob.o: kontrolki2_tmp.o $(BSF_APP_GUI) programy/demo_ui/demo_ui_linker.ld
	$(LD) --gc-sections -T $(call bur_linker,programy/demo_ui/demo_ui_linker.ld) $(RING3_LDFLAGS) \
		kontrolki2_tmp.o $(BSF_APP_GUI) -o kontrolki2.elf
	$(BUR_CONVERT) kontrolki2.elf kontrolki2.bin
	$(PYTHON) narzedzia/kompresuj_blob.py kontrolki2.bin kontrolki2.bin.bz
	$(LD) -r -b binary kontrolki2.bin.bz -o kontrolki2_blob.o

# BursztynUI Kontrolki 3. Zaleznosc wildcard wymusza przebudowe aplikacji
# po zmianie dowolnej publicznej kontrolki; analogiczna zaleznosc test_tmp.o
# znajduje sie powyzej.
kontrolki3tmp.o: programy/kontrolki3/kontrolki3.cpp jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c $< -o $@

kontrolki3blob.o: kontrolki3tmp.o $(BSF_APP_GUI) programy/kontrolki3/kontrolki3_linker.ld
	$(LD) --gc-sections -T $(call bur_linker,programy/kontrolki3/kontrolki3_linker.ld) $(RING3_LDFLAGS) \
		kontrolki3tmp.o $(BSF_APP_GUI) -o kontrolki3.elf
	$(BUR_CONVERT) kontrolki3.elf kontrolki3.bin
	$(PYTHON) narzedzia/kompresuj_blob.py kontrolki3.bin kontrolki3.bin.bz
	$(LD) -r -b binary kontrolki3.bin.bz -o kontrolki3blob.o

# BursztynUI Kontrolki 4 - Showroom nowych komponentow retained-mode.
kontrolki4tmp.o: programy/kontrolki4/kontrolki4.cpp jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c $< -o $@

kontrolki4blob.o: kontrolki4tmp.o $(BSF_APP_GUI) programy/kontrolki4/kontrolki4_linker.ld
	$(LD) --gc-sections -T $(call bur_linker,programy/kontrolki4/kontrolki4_linker.ld) $(RING3_LDFLAGS) \
		kontrolki4tmp.o $(BSF_APP_GUI) -o kontrolki4.elf
	$(BUR_CONVERT) kontrolki4.elf kontrolki4.bin
	$(PYTHON) narzedzia/kompresuj_blob.py kontrolki4.bin kontrolki4.bin.bz
	$(LD) -r -b binary kontrolki4.bin.bz -o kontrolki4blob.o


# Logo systemu logo.png
logo_png_blob.o: obrazy/logo.png
	$(LD) -r -b binary obrazy/logo.png -o logo_png_blob.o

# Maska pokrycia logotypu dla ekranu powitalnego. Jadro nie dekoduje PNG na
# sciezce startu: naglowek jest generowany z obrazy/logo.png i wersjonowany.
LOGO_MASKA_H := jadro/gui/logo_maska_dane.h
$(LOGO_MASKA_H): obrazy/logo.png narzedzia/generuj_maske_logo.py
	$(PYTHON) narzedzia/generuj_maske_logo.py --zrodlo obrazy/logo.png --wyjscie $@

# Maski napisow ekranu powitalnego. Jadro nie parsuje TTF/OTF w Ring 0, a ekran
# startuje przed systemem plikow: kontury Noto Sans sa rasteryzowane podczas
# budowania rasteryzatorem BSF (stb_truetype); naglowek jest wersjonowany.
NAPISY_POWITANIA_H := jadro/gui/napisy_powitania_dane.h
NAPISY_POWITANIA_CZCIONKA := czcionki/otf/NotoSans-Regular.otf
# Kompilator hosta generatora (Faza 6-S.4-R): domyslnie HOST_CXX; np. make NAPISY_POWITANIA_HOSTCXX=g++.
NAPISY_POWITANIA_HOSTCXX ?= $(HOST_CXX)
$(NAPISY_POWITANIA_H): $(NAPISY_POWITANIA_CZCIONKA) narzedzia/generuj_napisy_powitania.cpp bsf/vendor/stb_truetype.h
	@mkdir -p .wm-test
	$(NAPISY_POWITANIA_HOSTCXX) -std=c++17 -O2 -I. -Wno-unused-function narzedzia/generuj_napisy_powitania.cpp -o .wm-test/generuj-napisy-powitania
	.wm-test/generuj-napisy-powitania --czcionka $(NAPISY_POWITANIA_CZCIONKA) --wyjscie $@




# Okno informacyjne (okna podrzedne BursztynUI; uruchamiane wylacznie przez BWS 101)
OKNO_INFORMACYJNE_LINKER := programy/okno_informacyjne/okno_informacyjne_linker.ld
okno_informacyjne_tmp.o: programy/okno_informacyjne/okno_informacyjne.cpp bursztyn_ui/okno_podrzedne.h bursztyn_ui/tresc_uklad.h jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c $< -o $@

okno_informacyjne_blob.o: okno_informacyjne_tmp.o $(BSF_APP_GUI) $(OKNO_INFORMACYJNE_LINKER)
	$(LD) --gc-sections -T $(call bur_linker,$(OKNO_INFORMACYJNE_LINKER)) $(RING3_LDFLAGS) \
		okno_informacyjne_tmp.o $(BSF_APP_GUI) -o okno_informacyjne.elf
	$(BUR_CONVERT) okno_informacyjne.elf okno_informacyjne.bin
	$(PYTHON) narzedzia/kompresuj_blob.py okno_informacyjne.bin okno_informacyjne.bin.bz
	$(LD) -r -b binary okno_informacyjne.bin.bz -o okno_informacyjne_blob.o

# Snake (BursztynUI)
SNAKE_LINKER := gry/snake/snake_linker.ld
snake_tmp.o: gry/snake/snake.cpp gry/snake/snake_logika.h jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Os -ffunction-sections -fdata-sections -c $< -o $@

snake_blob.o: snake_tmp.o $(BSF_APP_GUI) $(SNAKE_LINKER)
	$(LD) --gc-sections -T $(call bur_linker,$(SNAKE_LINKER)) $(RING3_LDFLAGS) \
		snake_tmp.o $(BSF_APP_GUI) -o snake.elf
	$(BUR_CONVERT) snake.elf snake.bin
	$(PYTHON) narzedzia/kompresuj_blob.py snake.bin snake.bin.bz
	$(LD) -r -b binary snake.bin.bz -o snake_blob.o

# Przegladarka Obrazow (BursztynUI + silnik BMP w silnik_obrazu.h)
PRZEGLADARKA_OBRAZOW_LINKER := programy/przegladarka-obrazow/przegladarka_obrazow_linker.ld
podglad_jpeg_ring3.o: obrazy/podglad_jpeg.cpp obrazy/podglad_jpeg.h obrazy/dekoder_obrazu.h
	$(CXX) $(RING3_FLAGS) -O2 -ffunction-sections -fdata-sections -Wno-unused-function -Wno-unused-parameter -c $< -o $@

przegladarka_obrazow_tmp.o: programy/przegladarka-obrazow/przegladarka-obrazow.cpp programy/przegladarka-obrazow/silnik_obrazu.h programy/przegladarka-obrazow/galeria.h programy/przegladarka-obrazow/powiekszenie.h obrazy/dekoder_obrazu.h obrazy/podglad_jpeg.h jadro/gui/bursztyn_gui.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -Iprogramy/przegladarka-obrazow -Os -ffunction-sections -fdata-sections -c $< -o $@

przegladarka_obrazow_blob.o: przegladarka_obrazow_tmp.o btp_ring3.o image_ring3.o podglad_jpeg_ring3.o $(BSF_APP_GUI) $(PRZEGLADARKA_OBRAZOW_LINKER)
	$(LD) --gc-sections -T $(call bur_linker,$(PRZEGLADARKA_OBRAZOW_LINKER)) $(RING3_LDFLAGS) \
		przegladarka_obrazow_tmp.o btp_ring3.o image_ring3.o podglad_jpeg_ring3.o $(BSF_APP_GUI) -o przegladarka_obrazow.elf
	$(BUR_CONVERT) przegladarka_obrazow.elf przegladarka_obrazow.bin
	$(PYTHON) narzedzia/kompresuj_blob.py przegladarka_obrazow.bin przegladarka_obrazow.bin.bz
	$(LD) -r -b binary przegladarka_obrazow.bin.bz -o przegladarka_obrazow_blob.o

# Aktualizacje Systemu
aktualizacje_tmp.o: programy/aktualizacje/aktualizacje.cpp programy/aktualizacje/okno.h jadro/gui/bursztyn_gui.h jadro/bws/bws_ota.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -c $< -o $@

aktualizacje_blob.o: aktualizacje_tmp.o bursztyn_gui.o $(AKTUALIZACJE_LINKER)
	$(LD) -T $(call bur_linker,$(AKTUALIZACJE_LINKER)) $(RING3_LDFLAGS) \
		aktualizacje_tmp.o bursztyn_gui.o -o aktualizacje.elf
	$(BUR_CONVERT) aktualizacje.elf aktualizacje.bin
	$(PYTHON) narzedzia/kompresuj_blob.py aktualizacje.bin aktualizacje.bin.bz
	$(LD) -r -b binary aktualizacje.bin.bz -o aktualizacje_blob.o


# Test dźwięku — diagnostyka HDA
BURSZTYNDIAGTESTDZWIEKU ?= 0
ifeq ($(BURSZTYNDIAGTESTDZWIEKU),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGTESTDZWIEKU=1
RING3_FLAGS += -DBURSZTYNDIAGTESTDZWIEKU=1
endif

test_dzwieku_tmp.o: programy/test_dzwieku/test_dzwieku.cpp jadro/gui/bursztyn_gui.h jadro/bws/bws_hda_diag.h jadro/bws/bws_czcionka.h jadro/gui/test_dzwieku_trace.h \
		sterowniki/dzwiek/hda_diag_format.h jadro/rdzen/wersja_systemu.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -fstack-usage -c $< -o $@

test_dzwieku_blob.o: test_dzwieku_tmp.o $(BSF_APP_GUI) programy/test_dzwieku/test_dzwieku_linker.ld testy/test_dzwieku_size.py
	$(LD) $(BUR_ORPHANS) -T $(call bur_linker,programy/test_dzwieku/test_dzwieku_linker.ld) $(RING3_LDFLAGS) \
		test_dzwieku_tmp.o $(BSF_APP_GUI) -o test_dzwieku.elf
	$(BUR_CONVERT) test_dzwieku.elf test_dzwieku.bin
	$(PYTHON) testy/test_dzwieku_size.py test_dzwieku.bin
	$(PYTHON) narzedzia/kompresuj_blob.py test_dzwieku.bin test_dzwieku.bin.bz
	$(LD) -r -b binary test_dzwieku.bin.bz -o test_dzwieku_blob.o

ustawienia_tmp.o: programy/ustawienia/ustawienia.cpp $(wildcard programy/ustawienia/*.h) $(wildcard bursztyn_ui/*.h) bsf/runtime.h
	$(CXX) $(RING3_FLAGS) -Os -fstack-usage -c $< -o $@

ustawienia_blob.o: ustawienia_tmp.o bursztyn_gui.o $(USTAWIENIA_LINKER)
	$(LD) --gc-sections -T $(call bur_linker,$(USTAWIENIA_LINKER)) $(RING3_LDFLAGS) ustawienia_tmp.o bursztyn_gui.o -o ustawienia.elf
	$(BUR_CONVERT) ustawienia.elf ustawienia.bin
	$(LD) -r -b binary ustawienia.bin -o $@

# REPRO (tylko diagnostyka BWS2/BWS46)
repro_tmp.o: programy/repro/repro.cpp jadro/gui/bursztyn_gui.h
	$(CXX) $(RING3_FLAGS) -c $< -o $@

repro_blob.o: repro_tmp.o $(BSF_APP_GUI) programy/repro/repro_linker.ld
	$(LD) -T $(call bur_linker,programy/repro/repro_linker.ld) $(RING3_LDFLAGS) \
		repro_tmp.o $(BSF_APP_GUI) -o repro.elf
	$(BUR_CONVERT) repro.elf repro.bin
	$(PYTHON) narzedzia/kompresuj_blob.py repro.bin repro.bin.bz
	$(LD) -r -b binary repro.bin.bz -o repro_blob.o

# ============================================================================
# 16. MENEDZER OKIEN .bur
# ============================================================================

menedzer_okien_tmp.o: programy/menedzer_okien/menedzer_okien.cpp jadro/gui/desktop_entries.h jadro/gui/desktop_layout_settings.h jadro/gui/desktop_layout.h jadro/gui/bursztyn_gui.h jadro/gui/ui_skala.h jadro/gui/pulpit_geometria.h obrazy/png_dekoder.h jadro/gui/plik_popup_ui.h jadro/gui/plik_operacje_ui.h jadro/gui/zasobnik.h jadro/gui/zasobnik_panele.h jadro/bws/zasobnik_api.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -I. -DBSF_PROFILE=$(BSF_PROFILE) -Os -fstack-usage -c $< -o $@

menedzer_okien_blob.o: menedzer_okien_tmp.o bursztyn_gui.o ikona_png_ring3.o image_png_ring3.o btp_ring3.o $(MENEDZER_OKIEN_LINKER)
	$(LD) -T $(call bur_linker,$(MENEDZER_OKIEN_LINKER)) $(RING3_LDFLAGS) \
		menedzer_okien_tmp.o bursztyn_gui.o ikona_png_ring3.o image_png_ring3.o btp_ring3.o -o menedzer_okien.elf
	$(BUR_CONVERT) menedzer_okien.elf menedzer_okien.bin
	$(PYTHON) narzedzia/kompresuj_blob.py menedzer_okien.bin menedzer_okien.bin.bz
	$(LD) -r -b binary menedzer_okien.bin.bz -o menedzer_okien_blob.o
