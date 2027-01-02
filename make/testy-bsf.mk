# ---------------------------------------------------------------- BSF 2.0
.PHONY: test-bsf2-kernel-abi-host test-bsf-bidi-host test-bsf-shaping-host test-bsf-layout-host test-bsf2-host bsf-shaping-oracle
test-bsf-bidi-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie testy/test_bsf_bidi.cpp $(BSF2_SOURCES) bsf/bsf.cpp -o .bsf-test/bidi
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/bidi
test-bsf-shaping-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie testy/test_bsf_shaping.cpp $(BSF2_SOURCES) bsf/bsf.cpp -o .bsf-test/shaping
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/shaping
test-bsf-layout-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie testy/test_bsf_layout.cpp $(BSF2_SOURCES) bsf/bsf.cpp -o .bsf-test/layout
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/layout
# Regenerate expectations with the host HarfBuzz (development oracle only).
bsf-shaping-oracle:
	$(PYTHON) narzedzia/generate_bsf_shaping_oracle.py
test-bsf2-host: test-bsf-bidi-host test-bsf-shaping-host test-bsf-layout-host test-bsf2-kernel-abi-host
.PHONY: test-bsf21-layout-host
test-bsf21-layout-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie testy/test_bsf21_layout.cpp $(BSF2_SOURCES) bsf/bsf.cpp -o .bsf-test/bsf21-layout
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/bsf21-layout

# ---- BSF 2.2 font formats (host; FreeType/HarfBuzz are test-only oracles) --
BSF22_SAN := -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie
BSF22_ENV := ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1
FREETYPE_CFLAGS = $(shell pkg-config --cflags freetype2)
FREETYPE_LIBS = $(shell pkg-config --libs freetype2)
.PHONY: test-bsf22-cff-host test-bsf22-shaping-host test-bsf22-host test-bsf22-collections-host
test-bsf22-cff-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) $(FREETYPE_CFLAGS) testy/test_bsf22_cff.cpp bsf/bsf.cpp $(FREETYPE_LIBS) -o .bsf-test/bsf22-cff
	$(BSF22_ENV) .bsf-test/bsf22-cff
# Same production shaper as test-bsf-shaping-host, BSF 2.2 format corpora.
test-bsf22-shaping-host: test-bsf-shaping-host
	$(BSF22_ENV) .bsf-test/shaping testy/fixtures/bsf22/shaping_cff.tsv --subset
	$(BSF22_ENV) .bsf-test/shaping testy/fixtures/bsf22/shaping_variations.tsv --subset
	$(BSF22_ENV) .bsf-test/shaping testy/fixtures/bsf22/shaping_emoji.tsv --subset
test-bsf22-collections-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) -fcheck-new $(FREETYPE_CFLAGS) testy/test_bsf22_collections.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp $(FREETYPE_LIBS) -o .bsf-test/bsf22-collections
	$(BSF22_ENV) .bsf-test/bsf22-collections
.PHONY: test-bsf22-font-catalog-host
test-bsf22-font-catalog-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) -fcheck-new $(FREETYPE_CFLAGS) testy/test_bsf22_font_catalog.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp bsf/terminal.cpp $(FREETYPE_LIBS) -o .bsf-test/bsf22-font-catalog
	$(BSF22_ENV) .bsf-test/bsf22-font-catalog
# Vendored Brotli decoder (bsf/vendor/brotli, v1.1.0, MIT) — WOFF2 only.
BROTLI_INCLUDES := -Ibsf/vendor/brotli/include
BROTLI_HOST_OBJECTS := $(patsubst bsf/vendor/brotli/%.c,.bsf-test/brotli-host/%.o,$(BROTLI_DEC_SOURCES))
.bsf-test/brotli-host/%.o: bsf/vendor/brotli/%.c
	@mkdir -p $(dir $@)
	$(HOST_CC) -std=c99 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer $(BROTLI_INCLUDES) -c $< -o $@
.PHONY: test-bsf22-woff-host
test-bsf22-woff-host: $(BROTLI_HOST_OBJECTS)
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) $(BROTLI_INCLUDES) $(FREETYPE_CFLAGS) testy/test_bsf22_woff.cpp bsf/webfont.cpp bsf/bsf.cpp $(BROTLI_HOST_OBJECTS) $(FREETYPE_LIBS) -o .bsf-test/bsf22-woff
	$(BSF22_ENV) .bsf-test/bsf22-woff
test-bsf22-host: test-bsf22-cff-host test-bsf22-shaping-host test-bsf22-collections-host test-bsf22-font-catalog-host test-bsf22-woff-host test-bsf22-husarz-webfonts-host test-bsf22-variations-host test-bsf22-color-host test-bsf22-emoji-host

# BWS 51 (incl. command 2) boundary/negative tests on the production handler
# source with a simulated Ring 3 address space, Ring 3 blob validation and the
# desktop BMP Multiboot2 module validator.
test-bsf2-kernel-abi-host: testy/test_bsf2_kernel_abi.cpp jadro/gui/czcionka_systemowa.cpp jadro/rdzen/obrazy_startowe.h bsf/unicode_layout.h bsf/unicode_layout_index.h bsf/unicode_layout_data.inc
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -I. -Ijadro/bws -Ijadro/gui -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_bsf2_kernel_abi.cpp -o .bsf-test/kernel-abi
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/kernel-abi

# BSF 2.0 coverage-guided fuzzing (ASan + UBSan + trace-pc) on testy/fuzz/fuzz_engine.h.
# Iterations: BSF2_FUZZ_ITERS (default per target below). Corpora: .fuzz-corpus/bsf2.
BSF2_FUZZ_FLAGS := -std=c++17 -O1 -g -I. -fsanitize=address,undefined -fsanitize-coverage=trace-pc -fno-omit-frame-pointer
BSF2_FUZZ_ENV := ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1
.PHONY: fuzz-bsf2-smoke
fuzz-bsf2-smoke:
	@mkdir -p .fuzz-build/bsf2 .fuzz-corpus/bsf2
	$(HOST_CXX) $(BSF2_FUZZ_FLAGS) testy/fuzz/fuzz_bsf_bidi.cpp $(BSF2_SOURCES) bsf/bsf.cpp -o .fuzz-build/bsf2/fuzz_bsf_bidi
	$(HOST_CXX) $(BSF2_FUZZ_FLAGS) testy/fuzz/fuzz_bsf_layout.cpp $(BSF2_SOURCES) bsf/bsf.cpp -o .fuzz-build/bsf2/fuzz_bsf_layout
	$(HOST_CXX) $(BSF2_FUZZ_FLAGS) testy/fuzz/fuzz_bsf_otl.cpp $(BSF2_SOURCES) bsf/bsf.cpp -o .fuzz-build/bsf2/fuzz_bsf_otl
	$(BSF2_FUZZ_ENV) .fuzz-build/bsf2/fuzz_bsf_bidi --iterations=$(or $(BSF2_FUZZ_ITERS),20000) --corpus-out=.fuzz-corpus/bsf2/bidi --metrics-out=.fuzz-build/bsf2/bidi.json
	$(BSF2_FUZZ_ENV) .fuzz-build/bsf2/fuzz_bsf_layout --iterations=$(or $(BSF2_FUZZ_ITERS),5000) --corpus-out=.fuzz-corpus/bsf2/layout --metrics-out=.fuzz-build/bsf2/layout.json
	$(BSF2_FUZZ_ENV) .fuzz-build/bsf2/fuzz_bsf_otl --iterations=$(or $(BSF2_FUZZ_ITERS),3000) --corpus-out=.fuzz-corpus/bsf2/otl --metrics-out=.fuzz-build/bsf2/otl.json

# BSF 2.1 editing and Husarz bidi fuzzers (ASan + UBSan + trace-pc).
.PHONY: fuzz-bsf21-smoke
fuzz-bsf21-smoke:
	@mkdir -p .fuzz-build/bsf21 .fuzz-corpus/bsf21
	$(HOST_CXX) $(BSF2_FUZZ_FLAGS) testy/fuzz/fuzz_bsf21_editing.cpp $(BSF2_SOURCES) bsf/bsf.cpp -o .fuzz-build/bsf21/fuzz_bsf21_editing
	$(HOST_CXX) $(BSF2_FUZZ_FLAGS) -fcoroutines -fno-pie -no-pie -ffunction-sections -fdata-sections $(HOST_INCLUDES) -Itesty testy/fuzz/fuzz_husarz_bidi.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .fuzz-build/bsf21/fuzz_husarz_bidi
	$(BSF2_FUZZ_ENV) .fuzz-build/bsf21/fuzz_bsf21_editing --iterations=$(or $(BSF21_FUZZ_ITERS),4000) --corpus-out=.fuzz-corpus/bsf21/editing --metrics-out=.fuzz-build/bsf21/editing.json
	$(BSF2_FUZZ_ENV) .fuzz-build/bsf21/fuzz_husarz_bidi --iterations=$(or $(BSF21_HUSARZ_FUZZ_ITERS),1500) --corpus-out=.fuzz-corpus/bsf21/husarz --metrics-out=.fuzz-build/bsf21/husarz.json

.PHONY: test-bsf22-husarz-webfonts-host
test-bsf22-husarz-webfonts-host: $(BROTLI_HOST_OBJECTS)
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -fcoroutines -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections $(HOST_INCLUDES) $(BROTLI_INCLUDES) testy/test_bsf22_husarz_webfonts.cpp bsf/webfont.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp $(BROTLI_HOST_OBJECTS) -Wl,--gc-sections -o .bsf-test/bsf22-husarz-webfonts
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/bsf22-husarz-webfonts

.PHONY: test-bsf22-variations-host
test-bsf22-variations-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) $(FREETYPE_CFLAGS) testy/test_bsf22_variations.cpp bsf/bsf.cpp $(FREETYPE_LIBS) -o .bsf-test/bsf22-variations
	$(BSF22_ENV) .bsf-test/bsf22-variations

.PHONY: test-bsf22-color-host
test-bsf22-color-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) $(FREETYPE_CFLAGS) testy/test_bsf22_color.cpp bsf/bsf.cpp $(FREETYPE_LIBS) -o .bsf-test/bsf22-color
	$(BSF22_ENV) .bsf-test/bsf22-color

.PHONY: test-bsf22-emoji-host
test-bsf22-emoji-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) -fcheck-new $(FREETYPE_CFLAGS) testy/test_bsf22_emoji.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp $(FREETYPE_LIBS) -o .bsf-test/bsf22-emoji
	$(BSF22_ENV) .bsf-test/bsf22-emoji

# BSF 2.2 coverage-guided fuzzing: fonts (sfnt/collections/CFF/CFF2/gvar/
# colour), WOFF/WOFF2 and PNG strikes. Iterations: BSF22_FUZZ_ITERS.
.PHONY: fuzz-bsf22
fuzz-bsf22: $(BROTLI_HOST_OBJECTS)
	@mkdir -p .fuzz-build/bsf22 .fuzz-corpus/bsf22
	$(HOST_CXX) $(BSF2_FUZZ_FLAGS) -DBSF22_TARGET=1 testy/fuzz/fuzz_bsf22.cpp bsf/bsf.cpp -o .fuzz-build/bsf22/fuzz_bsf22_font
	$(HOST_CXX) $(BSF2_FUZZ_FLAGS) $(BROTLI_INCLUDES) -DBSF22_TARGET=2 testy/fuzz/fuzz_bsf22.cpp bsf/webfont.cpp bsf/bsf.cpp $(BROTLI_HOST_OBJECTS) -o .fuzz-build/bsf22/fuzz_bsf22_webfont
	$(HOST_CXX) $(BSF2_FUZZ_FLAGS) -DBSF22_TARGET=3 testy/fuzz/fuzz_bsf22.cpp bsf/bsf.cpp -o .fuzz-build/bsf22/fuzz_bsf22_png
	$(BSF2_FUZZ_ENV) .fuzz-build/bsf22/fuzz_bsf22_font --iterations=$(or $(BSF22_FUZZ_ITERS),20000) --corpus-out=.fuzz-corpus/bsf22/font --metrics-out=.fuzz-build/bsf22/font.json
	$(BSF2_FUZZ_ENV) .fuzz-build/bsf22/fuzz_bsf22_webfont --iterations=$(or $(BSF22_FUZZ_ITERS),20000) --corpus-out=.fuzz-corpus/bsf22/webfont --metrics-out=.fuzz-build/bsf22/webfont.json
	$(BSF2_FUZZ_ENV) .fuzz-build/bsf22/fuzz_bsf22_png --iterations=$(or $(BSF22_FUZZ_ITERS),50000) --corpus-out=.fuzz-corpus/bsf22/png --metrics-out=.fuzz-build/bsf22/png.json

.PHONY: bench-bsf22
BROTLI_BENCH_OBJECTS := $(patsubst bsf/vendor/brotli/%.c,.bsf-test/brotli-o2/%.o,$(BROTLI_DEC_SOURCES))
.bsf-test/brotli-o2/%.o: bsf/vendor/brotli/%.c
	@mkdir -p $(dir $@)
	$(HOST_CC) -std=c99 -O2 $(BROTLI_INCLUDES) -c $< -o $@
bench-bsf22: $(BROTLI_BENCH_OBJECTS)
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) $(BROTLI_INCLUDES) -std=c++17 -O2 testy/bench_bsf22.cpp bsf/webfont.cpp bsf/bsf.cpp $(BSF2_SOURCES) $(BROTLI_BENCH_OBJECTS) -o .bsf-test/bench-bsf22
	.bsf-test/bench-bsf22

# Kernel compressed application blobs (jadro/rdzen/blob_skompresowany.h):
# decoder vs zlib on every built application binary + corruption tests.
.PHONY: test-window-geometry-host
test-window-geometry-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_okno_geometria.cpp -o .bsf-test/oknogeo
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/oknogeo

# Tozsamosc aplikacji systemowych: SHA-256 plikow .bur zbudowanych razem z jadrem.
SKROTY_SYSTEMOWE_H := jadro/fs/skroty_systemowe.generated.h
SKROTY_SYSTEMOWE_APPS := tarcza_blob.o ustawienia_blob.o diagnostyka_blob.o test_dzwieku_blob.o aktualizacje_blob.o ekran_blob.o przegladarka_obrazow_blob.o okno_informacyjne_blob.o menedzer_zadan_blob.o
$(SKROTY_SYSTEMOWE_H): $(SKROTY_SYSTEMOWE_APPS) narzedzia/generuj_skroty_systemowe.py
	$(PYTHON) narzedzia/generuj_skroty_systemowe.py $@ \
		/programy/ustawienia.cebula/ustawienia.bur=ustawienia.bin \
		/programy/diagnostyka.cebula/diagnostyka.bur=diagnostyka.bin \
		/programy/test_dzwieku.cebula/test_dzwieku.bur=test_dzwieku.bin \
		/programy/aktualizacje.cebula/aktualizacje.bur=aktualizacje.bin \
		/programy/ekran.cebula/ekran.bur=ekran.bin \
		/programy/przegladarka-obrazow.cebula/przegladarka-obrazow.bur=przegladarka_obrazow.bin \
		/programy/okno-informacyjne.cebula/okno-informacyjne.bur=okno_informacyjne.bin \
		/programy/menedzer_zadan.cebula/menedzer_zadan.bur=menedzer_zadan.bin \
		/programy/tarcza.cebula/tarcza.bur=tarcza.bin
# Kursor zmiany rozmiaru: opcjonalne ikonki/kursor_rozciagania.png (brak pliku nie psuje budowania).
KURSOR_ROZCIAGANIA_H := jadro/gui/kursor_rozciagania.generated.h
KURSOR_ROZCIAGANIA_PNG := ikonki/kursor.png ikonki/kursor_rozciagania.png ikonki/kursorrozciagania.png
.PHONY: FORCE
FORCE:
$(KURSOR_ROZCIAGANIA_H): narzedzia/generuj_kursor_rozciagania.py FORCE
	$(PYTHON) narzedzia/generuj_kursor_rozciagania.py $@ $(KURSOR_ROZCIAGANIA_PNG)
grafika.o: $(KURSOR_ROZCIAGANIA_H) jadro/gui/kursor_rozciagania.h

loader.o: $(SKROTY_SYSTEMOWE_H) jadro/fs/tozsamosc_systemowa.h jadro/fs/tozsamosc_typy.h

.PHONY: test-system-binary-protection-host
test-system-binary-protection-host:
	@mkdir -p .installertest
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O0 -g -ffunction-sections -fdata-sections -Wl,--gc-sections -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined testy/test_system_binary_protection.cpp jadro/fs/storage_format.cpp jadro/fs/psf.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp -o .installertest/test-system-binary-protection
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .installertest/test-system-binary-protection

.PHONY: test-launch-policy-host
test-launch-policy-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -Ijadro/bws testy/test_uruchamianie_polityka.cpp -o .bsf-test/launchpolicy
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/launchpolicy

.PHONY: test-kernel-blobz-host
test-kernel-blobz-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_blob_skompresowany.cpp -lz -o .bsf-test/blobz
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/blobz

# Centralny kursor zmiany rozmiaru: generator (Python) + wybor/zasob (C++, ASan/UBSan).
.PHONY: test-okna-podrzedne-host
test-okna-podrzedne-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_okna_podrzedne_host.cpp -o .bsf-test/okna_podrzedne_host
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/okna_podrzedne_host

.PHONY: test-zakonczenie-procesu-host
test-zakonczenie-procesu-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_zakonczenie_procesu_host.cpp -o .bsf-test/zakonczenie_procesu_host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/zakonczenie_procesu_host

.PHONY: test-punkt-zwrotu-syscalla-host
test-punkt-zwrotu-syscalla-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_punkt_zwrotu_syscalla_host.cpp -o .bsf-test/punkt_zwrotu_syscalla_host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/punkt_zwrotu_syscalla_host

.PHONY: test-zakonczenie-harness-host
test-zakonczenie-harness-host:
	$(PYTHON) testy/test_zakonczenie_klasyfikacja.py

.PHONY: test-tresc-uklad-host
test-tresc-uklad-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_tresc_uklad_host.cpp -o .bsf-test/tresc_uklad_host
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/tresc_uklad_host

.PHONY: test-vmm-synchronizacja-host
test-vmm-synchronizacja-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_vmm_synchronizacja_host.cpp -o .bsf-test/vmm_synchronizacja_host
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/vmm_synchronizacja_host

.PHONY: test-vmm-zakres-host
test-vmm-zakres-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_vmm_zakres_host.cpp -o .bsf-test/vmm_zakres_host
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/vmm_zakres_host

# Faza R1A: rozdzielenie PA/VA jadra - typy adresow, uklad obrazu, plan dolnych 4 GiB, kontrakt pamieci rozruchu,
# adapter MB2 i produkcyjny PMM (BURSZTYN_PMM_HOST_TEST) na symulowanej pamieci fizycznej. Opcjonalnie rzeczywiste
# MBI z GRUB 2.12/OVMF zarejestrowane w Fazie 4A-R (tylko odczyt; brak plikow = NIE URUCHOMIONO).
R1A_DIAG := .brb-build/qemu-diag
R1A_MBI_ARGS := $(foreach s,grub-q35-256 grub-pc-2g grub-pc-2g-prod grub-q35-256-tapety,$(if $(wildcard $(R1A_DIAG)/$(s)/mbi.bin),--mbi $(R1A_DIAG)/$(s)/mbi.bin:2000:NVS)) \
	$(if $(wildcard $(R1A_DIAG)/grub-q35-256-bez-s3/mbi.bin),--mbi $(R1A_DIAG)/grub-q35-256-bez-s3/mbi.bin:2000:OK) \
	$(if $(wildcard $(R1A_DIAG)/r1a-mod-bios-pc-2g-prod/mbi.bin),--mbi $(R1A_DIAG)/r1a-mod-bios-pc-2g-prod/mbi.bin:100080:OK)
.PHONY: test-r1a-pamiec-host
test-r1a-pamiec-host:
	@mkdir -p .brb-build/r1a
	g++ -std=c++17 -O1 -g -Wall -Wextra -Wpedantic -Werror -Wshadow $(HOST_INCLUDES) -DBURSZTYN_PMM_HOST_TEST \
		-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer \
		testy/test_r1a_pamiec_host.cpp jadro/mm/pmm.cpp -o .brb-build/r1a/test-r1a-pamiec-host
	$(PYTHON) narzedzia/skan_instrukcji_uprzywilejowanych.py .brb-build/r1a/test-r1a-pamiec-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .brb-build/r1a/test-r1a-pamiec-host $(R1A_MBI_ARGS)

# Faza 6-S.5a-BOOT-SAFE: kontrakt inicjalizacji pamieci (H1), granica obrazu (H2), pula PT (H3), sanityzacja
# zwalnianych ramek (H4) - naglowki produkcyjne (ASan/UBSan), GNU ld + linker.ld + bramka, niezmienniki integracji.
# Produkcyjny PMM (sekcja J) w test-r1a-pamiec-host. Bez QEMU.
.PHONY: test-6s5a-boot-safe-host
test-6s5a-boot-safe-host:
	@mkdir -p .brb-build/6s5a-boot-safe/host
	g++ $(BRB_HOST_CXXFLAGS) -I. -Ijadro/mm testy/test_6s5a_boot_safe_host.cpp -o .brb-build/6s5a-boot-safe/host/test-bs
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .brb-build/6s5a-boot-safe/host/test-bs
	$(PYTHON) -I testy/test_6s5a_boot_safe_granica.py .brb-build/6s5a-boot-safe/host/granica
	$(PYTHON) -I testy/test_6s5a_boot_safe_struktura.py

# Faza R1B: natywne wejscie 64-bit - kontrakt stanu CPU, metadane wejscia (na planie ELF BRB, plik okrojony i nie),
# tablice przejscia z W^X, analiza aliasow, przyjecie kontraktu natywnego, PMM (BURSZTYN_PMM_HOST_TEST).
R1B_JADRO ?= .brb-build/r1b/produkcyjne/system_operacyjny.bin
R1B_JADRO_OKROJONE ?= .brb-build/r1b/produkcyjne/system_operacyjny.stripped
# Faza 4C-S: polityka uprawnien stron jadra (W^X, aliasy HHDM/tozsamosci, mapowania dynamiczne) na kodzie
# produkcyjnym obraz_jadra.h + niezalezny analizator PP::analizuj. Opcjonalnie ELF jadra (4C-S: utwardzony).
R4CS_JADRO_ELF ?= .brb-build/4c-s/jadro/system_operacyjny.bin
.PHONY: test-4cs-wx-host
test-4cs-wx-host:
	@mkdir -p .brb-build/4c-s
	g++ $(BRB_HOST_CXXFLAGS) $(HOST_INCLUDES) testy/test_4cs_wx_host.cpp -o .brb-build/4c-s/test-4cs-wx-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .brb-build/4c-s/test-4cs-wx-host $(wildcard $(R4CS_JADRO_ELF))

# Faza 4C-S2: cykl zycia ramek kodu aplikacji (ramki_kodu.h), rozbicie 2 MiB (vmm_zakres.h), polityka 4C-S bez zmian.
.PHONY: test-4cs2-ramki-kodu-host
test-4cs2-ramki-kodu-host:
	@mkdir -p .brb-build/4c-s2
	g++ $(BRB_HOST_CXXFLAGS) $(HOST_INCLUDES) testy/test_4cs2_ramki_kodu_host.cpp -o .brb-build/4c-s2/test-4cs2-ramki-kodu-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .brb-build/4c-s2/test-4cs2-ramki-kodu-host
	$(PYTHON) testy/test_audyt_tablic_4cs2.py

.PHONY: test-r1b-wejscie-host
test-r1b-wejscie-host:
	@mkdir -p .brb-build/r1b
	g++ $(BRB_HOST_CXXFLAGS) $(HOST_INCLUDES) -DBURSZTYN_PMM_HOST_TEST -DBRB_TEST_HOSTA \
		testy/test_r1b_wejscie_host.cpp jadro/mm/pmm.cpp rozruch/brb/wspolne/metadane_jadra.cpp \
		$(BRB_TESTY_ELF_ZRODLA) -o .brb-build/r1b/test-r1b-wejscie-host
	$(PYTHON) narzedzia/skan_instrukcji_uprzywilejowanych.py .brb-build/r1b/test-r1b-wejscie-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .brb-build/r1b/test-r1b-wejscie-host \
		$(if $(wildcard $(R1B_JADRO)),$(R1B_JADRO) $(R1B_JADRO_OKROJONE) \
		$$($(NM) $(R1B_JADRO) | awk '$$3=="wejscie_jadra64"{print $$1}') \
		$$($(NM) $(R1B_JADRO) | awk '$$3=="_start"{print $$1}'))

.PHONY: test-rozszerzenie-powierzchni-host
test-rozszerzenie-powierzchni-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_rozszerzenie_powierzchni_host.cpp -o .bsf-test/rozszerzenie_powierzchni_host
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/rozszerzenie_powierzchni_host

.PHONY: test-ikony-aplikacji
test-ikony-aplikacji:
	$(PYTHON) testy/test_ikony_aplikacji.py

.PHONY: test-resize-cursor-host
test-resize-cursor-host: $(KURSOR_ROZCIAGANIA_H)
	$(PYTHON) testy/test_kursor_rozciagania_generator.py
	mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined -I. -Ijadro/gui testy/test_kursor_rozciagania_host.cpp -o .bsf-test/kursor_rozciagania_host
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/kursor_rozciagania_host

.PHONY: test-snake-host
test-snake-host:
	@mkdir -p .bursztyn-ui-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_snake_host.cpp -o .bursztyn-ui-test/test-snake
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bursztyn-ui-test/test-snake

.PHONY: test-przegladarka-obrazow-host
test-przegladarka-obrazow-host:
	@mkdir -p .bursztyn-ui-test
	$(PYTHON) testy/generuj_obrazy_testowe.py .bsf-test/img-fixtures
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -Iprogramy/przegladarka-obrazow -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_przegladarka_obrazow_host.cpp obrazy/dekoder_obrazu.cpp obrazy/podglad_jpeg.cpp narzedzia/tapety-btp/tapetybtp.cpp -o .bursztyn-ui-test/test-przegladarka-obrazow
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bursztyn-ui-test/test-przegladarka-obrazow .bsf-test/img-fixtures

.PHONY: test-taskbar-stacking-host
test-taskbar-stacking-host:
	@mkdir -p .bursztyn-ui-test
	$(HOST_CXX) -std=c++17 -O1 -g $(HOST_INCLUDES) -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_taskbar_stacking_host.cpp -o .bursztyn-ui-test/test-taskbar-stacking
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bursztyn-ui-test/test-taskbar-stacking

.PHONY: test-ustawienia-aplikacji-host
test-ustawienia-aplikacji-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_ustawienia_aplikacji_host.cpp -o .bsf-test/ustawienia-aplikacji
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/ustawienia-aplikacji

.PHONY: test-galeria-pak-host
test-galeria-pak-host:
	@mkdir -p .bsf-test
	$(PYTHON) -c "import sys; sys.path.insert(0,'narzedzia'); import package_galeria as g, pathlib; pathlib.Path('.bsf-test/zdjecia-test.pak').write_bytes(g.zbuduj(g.zbierz()))"
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_galeria_pak_host.cpp -o .bsf-test/galeria-pak
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/galeria-pak .bsf-test/zdjecia-test.pak
	$(PYTHON) narzedzia/test_release_metadata.py

.PHONY: test-galeria-kopiowanie-host
test-galeria-kopiowanie-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_galeria_kopiowanie_host.cpp -o .bsf-test/galeria-kopiowanie
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/galeria-kopiowanie

.PHONY: test-polityka-alokacji-host
test-polityka-alokacji-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_polityka_alokacji_host.cpp -o .bsf-test/polityka-alokacji
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/polityka-alokacji

.PHONY: test-ochrona-sciezek-host
test-ochrona-sciezek-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined testy/test_ochrona_sciezek_host.cpp -o .bsf-test/ochrona-sciezek
	UBSAN_OPTIONS=halt_on_error=1 .bsf-test/ochrona-sciezek


pcm440_tmp.o: programy/pcm_demo/pcm_demo.cpp programy/pcm_demo/refill_policy.h jadro/bws/pcm_api.h bursztyn_ui/aplikacja.h
	$(CXX) $(RING3_FLAGS) -Os -DPCM_HZ=440 -c $< -o $@
pcm660_tmp.o: programy/pcm_demo/pcm_demo.cpp programy/pcm_demo/refill_policy.h jadro/bws/pcm_api.h bursztyn_ui/aplikacja.h
	$(CXX) $(RING3_FLAGS) -Os -DPCM_HZ=660 -c $< -o $@
pcm%_blob.o: pcm%_tmp.o bursztyn_gui.o programy/kalendarz/kalendarz_linker.ld
	$(LD) $(BUR_ORPHANS) -T $(call bur_linker,programy/kalendarz/kalendarz_linker.ld) $(RING3_LDFLAGS) $< bursztyn_gui.o -o pcm$*.elf
	$(BUR_CONVERT) pcm$*.elf pcm$*.bin
	$(PYTHON) narzedzia/kompresuj_blob.py pcm$*.bin pcm$*.bin.bz
	$(LD) -r -b binary pcm$*.bin.bz -o $@
pcm440_tmp.o pcm660_tmp.o: .bur-format-config

# Tarcza uzywa istniejacego skryptu aplikacji; bez zmian ukladu pamieci.
tarcza_tmp.o: programy/tarcza/tarcza.cpp programy/tarcza/okno.h programy/menedzer_zadan/model.h jadro/bws/tarcza.h $(wildcard bursztyn_ui/*.h)
	$(CXX) $(RING3_FLAGS) -Os -fstack-usage -c $< -o $@
tarcza_blob.o: tarcza_tmp.o bursztyn_gui.o programy/menedzer_zadan/menedzer_zadan_linker.ld
	$(LD) $(BUR_ORPHANS) -T $(call bur_linker,programy/menedzer_zadan/menedzer_zadan_linker.ld) $(RING3_LDFLAGS) tarcza_tmp.o bursztyn_gui.o -o tarcza.elf
	$(BUR_CONVERT) tarcza.elf tarcza.bin
	$(PYTHON) narzedzia/kompresuj_blob.py tarcza.bin tarcza.bin.bz
	$(LD) -r -b binary tarcza.bin.bz -o $@
ikona_app_tarcza_blob.o: ikonki/app_tarcza.png
	$(LD) -r -b binary $< -o $@
.PHONY: test-tarcza-host
test-tarcza-host:
	@mkdir -p .tarcza-test
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Ijadro/bws -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_tarcza_host.cpp -o .tarcza-test/host
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/host
.PHONY: test-tarcza-ui-host
test-tarcza-ui-host:
	@mkdir -p .tarcza-test
	$(HOST_CXX) $(HOST_INCLUDES) -Ibursztyn_ui -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_tarcza_ui_host.cpp -o .tarcza-test/ui
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/ui

# Dane polityki PZB, bez modyfikacji deskryptora i mechanizmow pamieci.
pzb_domeny.o: jadro/bws/pzb_domeny.cpp jadro/bws/pzb_domeny.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
.PHONY: test-pzb-domeny-host
test-pzb-domeny-host:
	@mkdir -p .tarcza-test/etap2
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Ijadro/bws -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_pzb_domeny_host.cpp -o .tarcza-test/etap2/domeny-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap2/domeny-host
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_pzb_domeny_runtime.cpp jadro/bws/pzb_domeny.cpp -o .tarcza-test/etap2/domeny-runtime
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap2/domeny-runtime
.PHONY: test-pzb-socket-host
test-pzb-socket-host:
	@mkdir -p .tarcza-test/etap2
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined testy/test_pzb_socket_host.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp -o .tarcza-test/etap2/socket-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap2/socket-host
.PHONY: test-pzb-fs-host
test-pzb-fs-host:
	@mkdir -p .tarcza-test/etap2
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O0 -g -ffunction-sections -fdata-sections -Wl,--gc-sections -DBURSZTYN_PSF_HOST_TEST -fsanitize=address,undefined testy/test_pzb_fs_host.cpp jadro/fs/storage_format.cpp jadro/fs/psf.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp -o .tarcza-test/etap2/fs-host
	ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap2/fs-host

# Wszystkie obiekty docelowe (jadro + Ring 3 + mbedTLS + Brotli) zaleza od
# zweryfikowanego znacznika kompilatora ($(TOOLCHAIN_CONFIG)), dzieki czemu
# zmiana kompilatora albo wykrycie obiektow z innej wersji GCC wymusza przebudowe.
TOOLCHAIN_TRACKED_OBJS := \
	$(filter-out %_blob.o %blob.o,$(OBJS)) \
	$(BSF2_OBJECTS) \
	$(HUSARZ_WORKER_FONT_OBJECTS) \
	aktualizacje_tmp.o bsf_bitmap.o bsf_core.o bsf_runtime.o bsf_runtime_ltr.o bsf_terminal.o \
	btp_ring3.o bursztyn_gui_base.o bursztyn_gui_base_ltr.o bursztyn_gui_minimal_base.o \
	demo_ui_tmp.o diagnostyka_tmp.o ekran_format_ring3.o ekran_tmp.o eksplorator_tmp.o \
	fpu_probe_tmp.o grajek_mp3_tmp.o grajek_tmp.o husarz_worker_tmp.o \
	ikona_png_ring3.o image_png_ring3.o image_ring3.o instalator_tmp.o \
	kalendarz_tmp.o kalkulator_tmp.o kontrolki2_tmp.o kontrolki3tmp.o kontrolki4tmp.o \
	menedzer_okien_tmp.o menedzer_zadan_tmp.o notatnik_tmp.o okno_informacyjne_tmp.o \
	pcm440_tmp.o pcm660_tmp.o podglad_jpeg_ring3.o przegladarka_obrazow_tmp.o przegladarka_tmp.o \
	repro_tmp.o ring3_ssp.o shell_tmp.o snake_tmp.o tapety_tmp.o tarcza_tmp.o \
	test_dzwieku_tmp.o test_tmp.o ustawienia_tmp.o webfont_ring3.o
$(TOOLCHAIN_TRACKED_OBJS): $(TOOLCHAIN_CONFIG)

.PHONY: test-pzb-operator-host
test-pzb-operator-host:
	@mkdir -p .tarcza-test/etap3
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Ijadro/bws -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_pzb_operator_host.cpp -o .tarcza-test/etap3/operator-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap3/operator-host

.PHONY: test-pzb-zarzadzanie-host
test-pzb-zarzadzanie-host:
	@mkdir -p .tarcza-test/etap3
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined testy/test_pzb_zarzadzanie_host.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp -o .tarcza-test/etap3/zarzadzanie-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap3/zarzadzanie-host

.PHONY: test-tarcza-zarzadzanie-ui-host
test-tarcza-zarzadzanie-ui-host:
	@mkdir -p .tarcza-test/etap3
	$(HOST_CXX) $(HOST_INCLUDES) -Ibursztyn_ui -std=c++17 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_tarcza_zarzadzanie_ui.cpp -o .tarcza-test/etap3/zarzadzanie-ui
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap3/zarzadzanie-ui

# Konteksty zlecen PZB, bez zmiany ABI procesu ani profili ISO.
pzb_delegacja.o: jadro/bws/pzb_delegacja.cpp jadro/bws/pzb_delegacja.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

.PHONY: test-pzb-delegacja-host
test-pzb-delegacja-host:
	@mkdir -p .tarcza-test/etap3
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Ijadro/bws -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_pzb_delegacja_host.cpp -o .tarcza-test/etap3/delegacja-host
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap3/delegacja-host

.PHONY: test-tarcza-dziennik-v2-host
test-tarcza-dziennik-v2-host:
	@mkdir -p .tarcza-test/etap4
	$(HOST_CXX) -std=c++17 -O1 -g -Wall -Wextra -Ijadro/bws -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_tarcza_dziennik_v2.cpp -o .tarcza-test/etap4/dziennik-v2
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap4/dziennik-v2

.PHONY: bench-tarcza-etap4-host
bench-tarcza-etap4-host:
	@mkdir -p .tarcza-test/etap4
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O2 -g -ffunction-sections -fdata-sections -Wl,--gc-sections testy/bench_tarcza_etap4.cpp jadro/bws/pzb_domeny.cpp jadro/bws/pzb_delegacja.cpp -o .tarcza-test/etap4/benchmark
	.tarcza-test/etap4/benchmark > .tarcza-test/etap4/benchmark-host.json

# Etap 5A: wspolna inspekcja obrazu, bez magazynu i mutacji polityk.
.PHONY: test-tozsamosc-obrazu-host
test-tozsamosc-obrazu-host:
	@mkdir -p .tarcza-test/etap5a
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O1 -g -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-omit-frame-pointer testy/test_tozsamosc_inspekcja.cpp -o .tarcza-test/etap5a/inspekcja
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap5a/inspekcja

.PHONY: bench-tozsamosc-host
bench-tozsamosc-host:
	@mkdir -p .tarcza-test/etap5a
	@printf '#define MBEDTLS_SHA256_C\n' > .tarcza-test/etap5a/sha-config.h
	$(HOST_CC) -std=c99 -O2 -g -fstack-usage -ffunction-sections -fdata-sections -Ibiblioteki/mbedtls/include -I.tarcza-test/etap5a -DMBEDTLS_CONFIG_FILE='"sha-config.h"' -c biblioteki/mbedtls/library/sha256.c -o .tarcza-test/etap5a/sha.o
	$(HOST_CC) -std=c99 -O2 -g -ffunction-sections -fdata-sections -Ibiblioteki/mbedtls/include -I.tarcza-test/etap5a -DMBEDTLS_CONFIG_FILE='"sha-config.h"' -c biblioteki/mbedtls/library/platform_util.c -o .tarcza-test/etap5a/platform.o
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O2 -g -ffunction-sections -fdata-sections -Ibiblioteki/mbedtls/include -I.tarcza-test/etap5a -DMBEDTLS_CONFIG_FILE='"sha-config.h"' testy/bench_tozsamosc_sha.cpp jadro/fs/podpis_paczki.cpp .tarcza-test/etap5a/sha.o .tarcza-test/etap5a/platform.o -Wl,--gc-sections -o .tarcza-test/etap5a/sha-bench
	.tarcza-test/etap5a/sha-bench tarcza.bin przegladarka.bin husarz_worker.bin > .tarcza-test/etap5a/hash-host.json
	$(HOST_CXX) $(HOST_INCLUDES) -std=c++17 -O2 -g -ffunction-sections -fdata-sections -DBURSZTYN_BENCH_TOZSAMOSC testy/test_tozsamosc_inspekcja.cpp -Wl,--gc-sections -o .tarcza-test/etap5a/inspection-bench
	.tarcza-test/etap5a/inspection-bench > .tarcza-test/etap5a/inspection-host.json

# Etap 5A-S: lokalne granice wlasnosci scratch, bez zmian globalnego audytu.
.PHONY: test-stos-wlasnosc-host
test-stos-wlasnosc-host:
	@mkdir -p .tarcza-test/etap5a-s
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) -ffunction-sections -fdata-sections testy/test_stos_virtio_gpt.cpp -Wl,--gc-sections -o .tarcza-test/etap5a-s/virtio-gpt
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap5a-s/virtio-gpt
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) -DBURSZTYN_BSF_STACK_TEST -fcheck-new $(FREETYPE_CFLAGS) testy/test_bsf22_font_catalog.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp bsf/terminal.cpp $(FREETYPE_LIBS) -Wl,--wrap=_Znam,--wrap=_ZdaPv -o .tarcza-test/etap5a-s/bsf-workspace
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap5a-s/bsf-workspace

.PHONY: test-stos-shell-host
test-stos-shell-host:
	@mkdir -p .tarcza-test/etap5a-s
	$(HOST_CXX) $(HOST_INCLUDES) $(BSF22_SAN) -DBURSZTYN_SHELL_STACK_TEST -fcheck-new -ffunction-sections -fdata-sections testy/test_shell_terminal.cpp bsf/bsf.cpp bsf/terminal.cpp -Wl,--gc-sections,--wrap=_Znam -o .tarcza-test/etap5a-s/shell
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .tarcza-test/etap5a-s/shell

# Etap 5B.2/5B.3: kontrakt tozsamosci produktu, loader, sidecar i BWS 117 v2.
tozsamosc_produktu.o: jadro/fs/tozsamosc_produktu.cpp jadro/fs/tozsamosc_produktu.h jadro/fs/krypto_weryfikacja.h jadro/aktualizacja/aktualizacja_klucz.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
loader.o: jadro/fs/tozsamosc_loader.h jadro/fs/tozsamosc_zaufanie.h jadro/fs/tozsamosc_runtime.h jadro/fs/tozsamosc_obrazu.h jadro/fs/tozsamosc_produktu.h
syscalls.o bws_nowoczesne.o: jadro/fs/tozsamosc_runtime.h jadro/fs/tozsamosc_obrazu.h
podpis_paczki.o aktualizacja.o: jadro/fs/krypto_weryfikacja.h
.PHONY: test-tozsamosc-produktu-host test-ota-s1-host test-tozsamosc-5b3-host
test-tozsamosc-produktu-host:
	$(PYTHON) testy/test_tozsamosc_produktu.py
test-ota-s1-host:
	$(PYTHON) testy/test_ota_s1_mutacje.py --host-only
test-tozsamosc-5b3-host:
	$(PYTHON) testy/test_tozsamosc_5b3.py
testerzy_blob.o: dane/testerzy/testerzy.txt
	$(LD) -r -b binary $< -o $@

programisci_blob.o: dane/programisci/programisci.txt
	$(LD) -r -b binary $< -o $@

.PHONY: test-developers-data-host
test-developers-data-host:
	@mkdir -p .bsf-test
	g++ -std=c++17 -I. -O1 -g -fsanitize=address,undefined -fno-pie -no-pie -ffunction-sections -fdata-sections testy/test_developers_data.cpp bsf/bsf.cpp -Wl,--gc-sections -o .bsf-test/developers-data
	.bsf-test/developers-data

.PHONY: test-settings-stage2-host
test-settings-stage2-host:
	@mkdir -p .bsf-test
	g++ $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-pie -no-pie -ffunction-sections -fdata-sections testy/test_settings_stage2.cpp -Wl,--gc-sections -o .bsf-test/settings-stage2
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/settings-stage2

# Cykl zycia okna Ustawien (_start): okno na stercie, odmowa alokacji, zniszczenie z otwartym dialogiem.
.PHONY: test-ustawienia-start-host
test-ustawienia-start-host:
	@mkdir -p .bsf-test
	$(HOST_CXX) $(HOST_INCLUDES) -Iprogramy/ustawienia -std=c++17 -fcoroutines -fcheck-new -fno-access-control -O0 -g -fsanitize=address,undefined -fno-omit-frame-pointer -fno-pie -no-pie -ffunction-sections -fdata-sections testy/test_ustawienia_start.cpp bursztyn_ui/ikona_png.cpp obrazy/dekoder_obrazu.cpp narzedzia/tapety-btp/tapetybtp.cpp bsf/bsf.cpp bsf/runtime.cpp $(BSF2_SOURCES) bsf/bitmap.cpp -Wl,--gc-sections -o .bsf-test/ustawienia-start
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/ustawienia-start

.PHONY: test-settings-stage2b-host
test-settings-stage2b-host:
	@mkdir -p .bsf-test
	g++ $(HOST_INCLUDES) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-pie -no-pie testy/test_settings_stage2b_core.cpp -o .bsf-test/settings-stage2b-core
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 .bsf-test/settings-stage2b-core

.bsf-test/settings-stage2-layout.json: narzedzia/ustawienia_stage2_layout.cpp $(wildcard programy/ustawienia/*.h) $(wildcard bursztyn_ui/*.h)
	@mkdir -p .bsf-test
	g++ $(HOST_INCLUDES) -std=c++17 -fcoroutines -O0 -ffunction-sections -fdata-sections $< -Wl,--gc-sections -o .bsf-test/settings-stage2-layout
	.bsf-test/settings-stage2-layout > $@
