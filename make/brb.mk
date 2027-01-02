# ============================================================================
# BRB (BPR) - Bursztynowy Program Rozruchowy: jedyny program rozruchowy ISO i systemu instalowanego
# ============================================================================
# Program buduje brb-uefi, a ISO sklada iso-brb-live (= iso). Pozostale cele to testy. Wyniki trafiaja do .brb-build/.
#   make brb-uefi          -> .brb-build/uefi/brb-x64.efi (PE32+, IMAGE_SUBSYSTEM_EFI_APPLICATION)
#   make test-brb-host     -> testy hosta (ASan/UBSan) + walidator PE (T-PE) + mutacje obrazu
#   make brb-uefi-wolumin  -> .brb-build/wolumin-testowy/EFI/BOOT/BOOTX64.EFI (katalog testowy BRB)
# Metoda budowy (docs/brb/architektura-uefi.md, sekcja 12): GCC (obiekty ELF64, SysV + ms_abi na granicy
# firmware) -> GNU ld -m i386pep z wlasnym skryptem. BEZ --gc-sections i BEZ konwersji objcopy ELF->COFF
# (oba warianty daja bledne obrazy - opis w dokumentacji).
BRB_BUILD      := .brb-build
BRB_UEFI_DIR   := $(BRB_BUILD)/uefi
BRB_UEFI_OBJ   := $(BRB_UEFI_DIR)/obj
BRB_HOST_DIR   := $(BRB_BUILD)/host
BRB_WOLUMIN    := $(BRB_BUILD)/wolumin-testowy
BRB_EFI        := $(BRB_UEFI_DIR)/brb-x64.efi
BRB_EFI_DEBUG  := $(BRB_UEFI_DIR)/brb-x64.debug.efi
BRB_OBJDUMP    := $(CROSS)objdump
BRB_LDS        := rozruch/brb/uefi/brb_uefi.ld
# Faza 4B: normalizacja mapy, MBI (format zgodny z MB2), GOP, ACPI, moduly, kontrakt natywny, finalizacja mapy.
BRB_ZRODLA_4B  := rozruch/brb/uefi/faza_4b.cpp rozruch/brb/wspolne/mapa_normalizowana.cpp \
                  rozruch/brb/wspolne/informacje_mb2.cpp rozruch/brb/wspolne/weryfikacja_informacji.cpp \
                  rozruch/brb/wspolne/acpi_rsdp.cpp rozruch/brb/wspolne/grafika_tryb.cpp \
                  rozruch/brb/wspolne/moduly_rozruchu.cpp rozruch/brb/wspolne/kontrakt_natywny.cpp \
                  rozruch/brb/wspolne/finalizacja_mapy.cpp rozruch/brb/wspolne/wyjscie_uslug.cpp \
                  rozruch/brb/wspolne/srodowisko_przejscia.cpp rozruch/brb/wspolne/konfiguracja.cpp \
                  rozruch/brb/wspolne/iso9660.cpp rozruch/brb/uefi/blok_iso.cpp
# Faza R2: metadane natywnego wejscia, elastyczne umieszczenie, rejestr zasobow, weryfikacja tablic przejscia.
BRB_ZRODLA_R2  := rozruch/brb/uefi/ladowanie_natywne.cpp rozruch/brb/wspolne/metadane_jadra.cpp \
                  rozruch/brb/wspolne/umiejscowienie.cpp rozruch/brb/wspolne/rejestr_zasobow.cpp \
                  rozruch/brb/wspolne/weryfikacja_tablic.cpp $(BRB_ZRODLA_4B)
# Menu rozruchu: wspolny stan i klawiatura, widok tekstowy i graficzny.
BRB_ZRODLA_MENU := rozruch/brb/uefi/menu_rozruchu.cpp rozruch/brb/uefi/ekran_graficzny.cpp rozruch/brb/wspolne/plotno.cpp
# System zainstalowany (wpis rodzaj = zainstalowany): identyfikacja dysku, stan rozruchu, SHA-256 jadra.
BRB_ZRODLA_ZAINST := rozruch/brb/uefi/cel_zainstalowany.cpp rozruch/brb/wspolne/zainstalowany.cpp \
                  rozruch/brb/wspolne/sha256.cpp
# Faza 4C: blok przejscia (asembler: lgdt/ltr/lidt/CR3, procedury wyjatkow z in/out) - TYLKO obraz UEFI.
BRB_ZRODLA     := rozruch/brb/uefi/efi_main.cpp rozruch/brb/uefi/przejscie_4c.cpp \
                  rozruch/brb/uefi/program.cpp $(BRB_ZRODLA_MENU) rozruch/brb/uefi/plik_jadra.cpp \
                  rozruch/brb/uefi/mapa_uefi.cpp rozruch/brb/uefi/ladowanie_jadra.cpp \
                  rozruch/brb/wspolne/pamiec_podstawowa.cpp rozruch/brb/wspolne/utf8.cpp \
                  rozruch/brb/wspolne/log_szeregowy.cpp rozruch/brb/wspolne/elf64.cpp \
                  rozruch/brb/wspolne/mapa_pamieci.cpp rozruch/brb/wspolne/ladowanie.cpp \
                  $(BRB_ZRODLA_ZAINST) $(BRB_ZRODLA_R2)
BRB_ZRODLA_HOSTA := rozruch/brb/uefi/program.cpp $(BRB_ZRODLA_MENU) rozruch/brb/uefi/plik_jadra.cpp rozruch/brb/uefi/mapa_uefi.cpp \
                  rozruch/brb/uefi/ladowanie_jadra.cpp rozruch/brb/wspolne/utf8.cpp \
                  rozruch/brb/wspolne/log_szeregowy.cpp rozruch/brb/wspolne/pamiec_podstawowa.cpp \
                  rozruch/brb/wspolne/elf64.cpp rozruch/brb/wspolne/mapa_pamieci.cpp rozruch/brb/wspolne/ladowanie.cpp \
                  $(BRB_ZRODLA_ZAINST) $(BRB_ZRODLA_R2)
BRB_NAGLOWKI   := $(wildcard rozruch/brb/uefi/*.h rozruch/brb/wspolne/*.h) jadro/aktualizacja/aktualizacja_rozruch.h
BRB_OBIEKTY    := $(patsubst rozruch/brb/%.cpp,$(BRB_UEFI_OBJ)/%.o,$(BRB_ZRODLA))
BRB_GCC_INC    := $(shell $(CC) -print-file-name=include)
BRB_OBRAZ_BAZA := 0x10000000

# -nostdinc + tylko katalog naglowkow GCC: zadnych naglowkow glibc. -fpie: adresowanie wzgledem RIP
# (bez relokacji 32-bitowych). -mgeneral-regs-only: brak SSE/x87, wiec XMM6-15 (nieulotne w ms_abi)
# nigdy nie sa modyfikowane przez kod BRB. -fno-gnu-unique: ld przy wyjsciu PE nie rozwiazuje odwolan do symboli
# STB_GNU_UNIQUE (zmienne inline z naglowkow) w drugim i kolejnych obiektach; pilnuje tego sprawdz_obiekty_brb.py.
BRB_CXXFLAGS := -std=c++17 -O2 -g0 -nostdinc -isystem $(BRB_GCC_INC) \
	-ffreestanding -fno-builtin -fno-tree-loop-distribute-patterns -fno-strict-aliasing \
	-fno-exceptions -fno-rtti -fno-threadsafe-statics -fno-use-cxa-atexit \
	-fno-asynchronous-unwind-tables -fno-unwind-tables -fno-ident -fno-gnu-unique \
	-fno-stack-protector -fno-stack-clash-protection -fcf-protection=none \
	-mno-red-zone -mgeneral-regs-only -mcmodel=small -fpie \
	-Wall -Wextra -Wpedantic -Werror -Wvla -Wshadow

BRB_LDFLAGS := -m i386pep --oformat pei-x86-64 -T $(BRB_LDS) -nostdlib \
	--subsystem 10 -e efi_main --image-base $(BRB_OBRAZ_BAZA) \
	--file-alignment 0x200 --section-alignment 0x1000 \
	--dynamicbase --nxcompat --enable-reloc-section --no-insert-timestamp

BRB_HOST_CXXFLAGS := -std=c++17 -O1 -g -Wall -Wextra -Wpedantic -Werror -Wshadow \
	-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer

# Faza 3: kopia jadra produkcyjnego do testow (T-ELF-PROD, wolumin OVMF). Zrodlo podaje sie jawnie, np.
#   make brb-jadro-testowe BRB_JADRO_ZRODLO=.release-private/<sha256>/kernel.elf
# Kopia jest okrajana tak samo jak w narzedzia/package_release_kernel.py (objcopy --strip-all) i trafia
# wylacznie do .brb-build/jadro/ - zrodlo nie jest modyfikowane.
BRB_JADRO_ZRODLO ?= system_operacyjny.bin
BRB_JADRO        ?= $(BRB_BUILD)/jadro/system_operacyjny.bin
BRB_FUZZ_ITERACJE ?= 200000
BRB_TESTY_ELF_ZRODLA := rozruch/brb/wspolne/elf64.cpp rozruch/brb/wspolne/pamiec_podstawowa.cpp
BRB_TESTY_LAD_ZRODLA := $(BRB_TESTY_ELF_ZRODLA) rozruch/brb/wspolne/mapa_pamieci.cpp rozruch/brb/wspolne/ladowanie.cpp

# Faza 4A: wariant TESTOWY (osobny katalog, osobny plik) z prawowitym zajeciem strony z zakresu jadra przed
# ladowaniem - sprawdza wykrycie konfliktu, wycofanie i nienaruszenie cudzej strony. Nie jest brb-x64.efi.
BRB_KONFLIKT_STRONA ?= 0x200000
BRB_KONFLIKT_DIR    := $(BRB_BUILD)/uefi-konflikt
BRB_KONFLIKT_EFI    := $(BRB_KONFLIKT_DIR)/brb-x64-test-konflikt.efi
BRB_KONFLIKT_OBIEKTY := $(patsubst rozruch/brb/%.cpp,$(BRB_KONFLIKT_DIR)/obj/%.o,$(BRB_ZRODLA) rozruch/brb/uefi/test_konflikt.cpp)

.PHONY: brb-uefi test-brb-host brb-uefi-wolumin brb-jadro-testowe test-brb-jadro brb-uefi-test-konflikt

$(BRB_UEFI_OBJ)/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -c $< -o $@

$(BRB_EFI): $(BRB_OBIEKTY) $(BRB_LDS) narzedzia/brb/sprawdz_obiekty_brb.py $(MAKE_SOURCES)
	$(PYTHON) narzedzia/brb/sprawdz_obiekty_brb.py --readelf $(READELF) --objdump $(BRB_OBJDUMP) \
		--wynik $(BRB_UEFI_DIR)/relokacje_elf.txt $(BRB_OBIEKTY)
	$(LD) $(BRB_LDFLAGS) -o $(BRB_EFI_DEBUG) $(BRB_OBIEKTY)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_OBIEKTY)
	@$(NM) $(BRB_EFI_DEBUG) | awk '$$3 == "efi_main" { print $$1 }' > $(BRB_UEFI_DIR)/efi_main.va
	@test -s $(BRB_UEFI_DIR)/efi_main.va || { echo "[BRB] BLAD: brak symbolu efi_main"; exit 1; }
	$(BRB_OBJDUMP) -h -p $@ > $(BRB_UEFI_DIR)/brb-x64.objdump.txt
	@echo "[BRB] Zbudowano $@ ($$(stat -c %s $@) B); naglowki: $(BRB_UEFI_DIR)/brb-x64.objdump.txt"

brb-uefi: $(BRB_EFI)

$(BRB_KONFLIKT_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_DIAG_STARY_4A -DBRB_TEST_KONFLIKT_STRONA=$(BRB_KONFLIKT_STRONA)ull -c $< -o $@

$(BRB_KONFLIKT_EFI): $(BRB_KONFLIKT_OBIEKTY) $(BRB_LDS) $(MAKE_SOURCES)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_KONFLIKT_OBIEKTY)
	@echo "[BRB] Wariant testowy konfliktu (strona $(BRB_KONFLIKT_STRONA)): $@"

brb-uefi-test-konflikt: $(BRB_KONFLIKT_EFI)

# Faza 5: eksperymentalne ISO UEFI z oryginalnym BRB (BEZ GRUB w lancuchu rozruchu). Odizolowane: zaden cel
# produkcyjny nie zalezy od iso-brb, a iso-brb nie dotyka $(ISO) ani obrazow produkcyjnych. Wynik wylacznie w
# .brb-build/5/. Jadro: zaakceptowane jadro 4C-S2 (stripped, SHA-256 75668e08...). Opis: docs/brb/faza-5-eksperymentalne-iso.md
#   make iso-brb                 -> .brb-build/5/BursztynOS-BRB-eksperymentalny.iso (+ walidacja niezalezna)
#   make test-brb-konfiguracja   -> testy hosta parsera BRB.CFG (ASan/UBSan) + plik z generatora
BRB5_DIR    := $(BRB_BUILD)/5
BRB5_ISO    := $(BRB5_DIR)/BursztynOS-BRB-eksperymentalny.iso
BRB5_CFG    := $(BRB5_DIR)/BRB.CFG
BRB5_JADRO  ?= $(BRB_BUILD)/4c-s2/jadro-v1/system_operacyjny.stripped
BRB5_EPOKA  ?= $(shell git log -1 --format=%ct 2>/dev/null || echo 0)
BRB5_WIDEO  ?= $(BURSZTYN_VIDEO_MODE)
BRB5_ODSW   ?= $(BURSZTYN_REFRESH_HZ)

.PHONY: iso-brb test-brb-konfiguracja

BRB_KONF_ZRODLA := rozruch/brb/wspolne/konfiguracja.cpp rozruch/brb/wspolne/zainstalowany.cpp rozruch/brb/wspolne/iso9660.cpp \
		rozruch/brb/wspolne/moduly_rozruchu.cpp rozruch/brb/wspolne/pamiec_podstawowa.cpp
$(BRB_HOST_DIR)/test-brb-konfiguracja: testy/test_brb_konfiguracja.cpp $(BRB_KONF_ZRODLA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_konfiguracja.cpp $(BRB_KONF_ZRODLA) -o $@

$(BRB5_CFG): narzedzia/brb/generuj_brb_cfg.py $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(PYTHON) narzedzia/brb/generuj_brb_cfg.py --wyjscie $@ --wideo $(BRB5_WIDEO) --odswiezanie $(BRB5_ODSW) \
		--modul '\boot\tapety.pak:tapety.pak:wymagany'

$(BRB_HOST_DIR)/test-brb-konfiguracja-testowa: testy/test_brb_konfiguracja.cpp $(BRB_KONF_ZRODLA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -Wno-unused-function -DBRB_TEST_HOSTA -DBRB_KONFIGURACJA_DIAGNOSTYCZNA -I. testy/test_brb_konfiguracja.cpp \
		$(BRB_KONF_ZRODLA) -o $@

test-brb-konfiguracja: $(BRB_HOST_DIR)/test-brb-konfiguracja $(BRB_HOST_DIR)/test-brb-konfiguracja-testowa $(BRB5_CFG)
	$(BRB_HOST_DIR)/test-brb-konfiguracja-testowa
	BRB_FUZZ_CFG=$(BRB_FUZZ_CFG) ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-brb-konfiguracja $(BRB5_CFG)

# Menu rozruchu na modelu konsoli tekstowej (rozmiary, klawiatura, awarie konsoli). Opis: docs/brb/brb-boot-menu-ui.md
#   make test-brb-menu [BRB_MENU_CFG=plik BRB.CFG w pelnym formacie]
BRB_MENU_CFG ?= $(wildcard $(BRB_DEV_DRZEWO)/lokalne/BRB.CFG)
BRB_MENU_ZRODLA := $(BRB_ZRODLA_MENU) rozruch/brb/wspolne/utf8.cpp rozruch/brb/wspolne/grafika_tryb.cpp \
		rozruch/brb/uefi/mapa_uefi.cpp rozruch/brb/wspolne/mapa_pamieci.cpp \
		rozruch/brb/wspolne/log_szeregowy.cpp $(BRB_KONF_ZRODLA)
$(BRB_HOST_DIR)/test-brb-menu: testy/test_brb_menu.cpp $(BRB_MENU_ZRODLA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_menu.cpp $(BRB_MENU_ZRODLA) -o $@
.PHONY: test-brb-menu
test-brb-menu: $(BRB_HOST_DIR)/test-brb-menu
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-brb-menu $(BRB_MENU_CFG)

# Menu graficzne: rysowanie, walidacja bufora ramki, powrot do tekstu. Opis: docs/brb/brb-uefi-graphical-menu.md
$(BRB_HOST_DIR)/test-brb-grafika: testy/test_brb_grafika.cpp testy/brb_obraz_efi.h $(BRB_MENU_ZRODLA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_grafika.cpp $(BRB_MENU_ZRODLA) -o $@
.PHONY: test-brb-grafika brb-zasoby-grafiki
test-brb-grafika: $(BRB_HOST_DIR)/test-brb-grafika $(BRB_HOST_DIR)/generuj-zasoby-grafiki
	$(BRB_HOST_DIR)/generuj-zasoby-grafiki $(BRB_CZCIONKI) $(BRB_HOST_DIR)/zasoby_grafiki_dane.h >/dev/null
	cmp $(BRB_HOST_DIR)/zasoby_grafiki_dane.h rozruch/brb/wspolne/zasoby_grafiki_dane.h
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-brb-grafika

# Ten sam test na produkcyjnym obrazie EFI: jego wlasny kod rysuje na modelu firmware, a klatki musza byc takie same.
# Wykrywa bledy laczenia i flag kompilacji, ktorych nie widac w testach zrodel.
.PHONY: test-brb-grafika-efi
test-brb-grafika-efi: $(BRB_HOST_DIR)/test-brb-grafika $(BRB_EFI)
	$(NM) -C $(BRB_EFI_DEBUG) > $(BRB_HOST_DIR)/brb-x64.symbole.txt
	$(BRB_HOST_DIR)/test-brb-grafika --efi $(BRB_EFI) $(BRB_HOST_DIR)/brb-x64.symbole.txt

# Logo i glify menu graficznego: naglowek wersjonowany, odtwarzany tylko tym celem (zgodnosc sprawdza test-brb-grafika).
BRB_CZCIONKI := czcionki/otf/NotoSans-Regular.otf czcionki/otf/NotoSans-Bold.otf czcionki/ttf/DejaVuSans.ttf
$(BRB_HOST_DIR)/generuj-zasoby-grafiki: narzedzia/brb/generuj_zasoby_grafiki.cpp jadro/gui/logo_maska_dane.h \
		bsf/vendor/stb_truetype.h $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(HOST_CXX) -std=c++17 -O2 -I. -Wno-unused-function $< -o $@
brb-zasoby-grafiki: $(BRB_HOST_DIR)/generuj-zasoby-grafiki
	$< $(BRB_CZCIONKI) rozruch/brb/wspolne/zasoby_grafiki_dane.h

iso-brb: $(BRB_EFI) $(TAPETY_PAK) $(BRB5_CFG) test-brb-konfiguracja
	@test -f $(BRB5_JADRO) || { echo "[ISO-BRB] BLAD: brak jadra $(BRB5_JADRO)"; exit 1; }
	$(PYTHON) narzedzia/brb/zbuduj_iso_brb.py --brb $(BRB_EFI) --jadro $(BRB5_JADRO) --tapety $(TAPETY_PAK) \
		--cfg $(BRB5_CFG) --katalog $(BRB5_DIR) --iso $(BRB5_ISO) --epoka $(BRB5_EPOKA)
	$(PYTHON) narzedzia/brb/waliduj_iso_brb.py $(BRB5_ISO) --raport $(BRB5_DIR)/walidacja-iso.json \
		--oczekiwany '/EFI/BOOT/BOOTX64.EFI=$(BRB_EFI)' --oczekiwany '/EFI/BURSZTYN/BRB.CFG=$(BRB5_CFG)' \
		--oczekiwany '/boot/system_operacyjny.bin=$(BRB5_JADRO)' --oczekiwany '/boot/tapety.pak=$(TAPETY_PAK)'
	$(PYTHON) testy/test_waliduj_iso_brb.py $(BRB5_ISO) $(BRB_EFI) $(BRB5_CFG) $(BRB5_JADRO) $(TAPETY_PAK)
	@echo "[ISO-BRB] Gotowe: $(BRB5_ISO) (glowne ISO nie jest modyfikowane)"

# Faza 6: pelne srodowisko Live z BRB - maly efi.img (BRB + BRB.CFG), jadro i WSZYSTKIE moduly Live w ISO 9660 czytane
# przez czytnik BRB z urzadzenia nadrzednego. Opis: docs/brb/faza-6-pelne-srodowisko-live.md. Wynik wylacznie w .brb-build/6/.
#   make iso-brb6           -> .brb-build/6/BursztynOS-BRB-eksperymentalny.iso (+ walidacja niezalezna Fazy 6)
#   make test-brb-iso9660   -> T-ISO: fikstury xorriso + mutacje + fuzzing (BRB_FUZZ_ISO wykonan, ziarno BRB_FUZZ_ZIARNO)
BRB6_DIR    := $(BRB_BUILD)/6
BRB6_ISO    := $(BRB6_DIR)/BursztynOS-BRB-eksperymentalny.iso
BRB6_JADRO  ?= $(BRB_BUILD)/4c-s2/jadro-v1/system_operacyjny.stripped
BRB_FUZZ_ISO ?= 1000000
BRB_FUZZ_CFG ?= 1000000
BRB_FUZZ_ZIARNO ?= 0x42524236

.PHONY: iso-brb6 test-brb-iso9660

$(BRB_HOST_DIR)/test-brb-iso9660: testy/test_brb_iso9660.cpp rozruch/brb/wspolne/iso9660.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_iso9660.cpp rozruch/brb/wspolne/iso9660.cpp -o $@

$(BRB6_DIR)/fikstury/manifest.txt: narzedzia/brb/fikstury_iso_brb.py
	$(PYTHON) narzedzia/brb/fikstury_iso_brb.py $(BRB6_DIR)/fikstury

test-brb-iso9660: $(BRB_HOST_DIR)/test-brb-iso9660 $(BRB6_DIR)/fikstury/manifest.txt
	sha256sum $(BRB6_DIR)/fikstury/*.iso $(BRB6_DIR)/fikstury/manifest.txt
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-brb-iso9660 $(BRB6_DIR)/fikstury \
		$(BRB_FUZZ_ISO) $(BRB_FUZZ_ZIARNO)

$(BRB_HOST_DIR)/test-brb-blok-iso: testy/test_brb_blok_iso.cpp rozruch/brb/uefi/blok_iso.cpp rozruch/brb/wspolne/iso9660.cpp \
		rozruch/brb/wspolne/pamiec_podstawowa.cpp rozruch/brb/wspolne/log_szeregowy.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_blok_iso.cpp rozruch/brb/uefi/blok_iso.cpp \
		rozruch/brb/wspolne/iso9660.cpp rozruch/brb/wspolne/pamiec_podstawowa.cpp rozruch/brb/wspolne/log_szeregowy.cpp -o $@

.PHONY: test-brb-blok-iso
test-brb-blok-iso: $(BRB_HOST_DIR)/test-brb-blok-iso $(BRB6_DIR)/fikstury/manifest.txt
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-brb-blok-iso $(BRB6_DIR)/fikstury

iso-brb6: $(BRB_EFI) $(TAPETY_PAK)
	@test -f $(BRB6_JADRO) || { echo "[ISO-BRB6] BLAD: brak jadra $(BRB6_JADRO)"; exit 1; }
	$(PYTHON) narzedzia/brb/zbuduj_iso_brb6.py --brb $(BRB_EFI) --jadro $(BRB6_JADRO) --tapety $(TAPETY_PAK) \
		--katalog $(BRB6_DIR) --iso $(BRB6_ISO) --epoka $(BRB5_EPOKA) \
		--wideo $(BRB5_WIDEO) --odswiezanie $(BRB5_ODSW)
	$(PYTHON) narzedzia/brb/waliduj_iso_brb.py $(BRB6_ISO) --faza6 $(BRB6_DIR)/iso-brb6-manifest.json \
		--raport $(BRB6_DIR)/walidacja-iso6.json
	@echo "[ISO-BRB6] Gotowe: $(BRB6_ISO) (glowne ISO i ISO Fazy 5 nie sa modyfikowane)"

# Lokalne środowisko deweloperskie BRB (osobne drzewo budowy i ISO).
BRB_DEV_CC = $(if $(filter command line,$(origin CC)),$(CC),gcc)
BRB_DEV_CXX = $(if $(filter command line,$(origin CXX)),$(CXX),g++)
BRB_DEV_ARGS = --cc "$(BRB_DEV_CC)" --cxx "$(BRB_DEV_CXX)" --qemu "$(QEMU)" \
	--code "$(OVMF_CODE)" --vars "$(OVMF_VARS)" --wideo "$(BURSZTYN_VIDEO_MODE)" \
	--odswiezanie "$(BURSZTYN_REFRESH_HZ)" --muzyka "$(MUZYKA_W_ISO)" --interfejs '$(INTERFEJS)'
# Wygląd menu w lokalnym ISO: auto (domyślnie: grafika, a gdy ekran jej nie obsłuży - tekst), grafika, tekst (tryb
# awaryjny). Dotyczy tylko iso-brb-live i runuefi-brb. Opis: docs/brb/brb-uefi-graphical-menu.md
INTERFEJS ?= auto

.PHONY: iso-brb-live runuefi-brb runuefi-brb-argv
# ISO powstaje w osobnym drzewie ze stalym zestawem flag; flaga diagnostyczna bylaby cicho pominieta.
ISO_FLAGI_DIAG = $(filter-out %=0,$(filter BURSZTYN_DIAG% BURSZTYN_DEBUG% BURSZTYNDIAG% BURSZTYN_TESTY%,$(MAKEOVERRIDES)))
iso-brb-live:
	$(if $(ISO_FLAGI_DIAG),$(error ISO Live nie przyjmuje flag diagnostycznych: $(ISO_FLAGI_DIAG). Uzyj: make iso-testowe $(ISO_FLAGI_DIAG)))
	$(PYTHON) narzedzia/brb/dev_workflow.py buduj $(BRB_DEV_ARGS)

# Pamięć gościa [MiB]; wartości i limity sprawdza dev_workflow.py.
RAM ?= 2048
# Tylko maszyna robocza; zmiana tych opcji nie przebudowuje jądra ani ISO.
# SIEC: 1 = sieć użytkownika QEMU (domyślnie), 0 = brak karty sieciowej.
# DZWIEK: auto = włączony, gdy host ma działające wyjście (domyślnie), 1 = wymagany, 0 = brak kontrolera dźwięku.
# AUDIO_BACKEND: wyjście hosta (auto, pipewire, pa, alsa, sdl). Kontroler gościa: QEMU_GUEST_AUDIO (hda, ac97).
SIEC ?= 1
DZWIEK ?= auto
AUDIO_BACKEND ?= auto
BRB_DEV_MASZYNA = --ram '$(RAM)' --siec '$(SIEC)' --dzwiek '$(DZWIEK)' --wyjscie-dzwieku '$(AUDIO_BACKEND)' \
	--karta-dzwieku '$(QEMU_GUEST_AUDIO)'
runuefi-brb:
	$(PYTHON) narzedzia/brb/dev_workflow.py uruchom $(BRB_DEV_MASZYNA) $(BRB_DEV_ARGS)

runuefi-brb-argv:
	$(PYTHON) narzedzia/brb/dev_workflow.py polecenie $(BRB_DEV_MASZYNA) $(BRB_DEV_ARGS)



# Faza R2: WARIANT DIAGNOSTYCZNY historycznej sciezki adresu stalego (Faza 4A) dla jader BEZ metadanych natywnych
# (fixture'y syntetyczne, dowody 4A-R). Zwykly brb-x64.efi nigdy nie probuje adresu stalego.
BRB_DIAG4A_DIR      := $(BRB_BUILD)/uefi-diag-4a
BRB_DIAG4A_EFI      := $(BRB_DIAG4A_DIR)/brb-x64-diag-4a.efi
BRB_DIAG4A_OBIEKTY  := $(patsubst rozruch/brb/%.cpp,$(BRB_DIAG4A_DIR)/obj/%.o,$(BRB_ZRODLA))
$(BRB_DIAG4A_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_DIAG_STARY_4A -c $< -o $@
$(BRB_DIAG4A_EFI): $(BRB_DIAG4A_OBIEKTY) $(BRB_LDS) $(MAKE_SOURCES)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_DIAG4A_OBIEKTY)
	@echo "[BRB] Wariant diagnostyczny 4A (adres staly, jadra bez metadanych): $@"
.PHONY: brb-uefi-diag-4a brb-uefi-test-r2
brb-uefi-diag-4a: $(BRB_DIAG4A_EFI)

# Wariant dla testow QEMU (nigdy w brb-x64.efi): przyjmuje wpisy rodzaj = diagnostyczny z parametrami bursztyn.test*.
BRB_TEST_DIR      := $(BRB_BUILD)/uefi-testowy
BRB_TEST_EFI      := $(BRB_TEST_DIR)/brb-x64-testowy.efi
BRB_TEST_OBIEKTY  := $(patsubst rozruch/brb/%.cpp,$(BRB_TEST_DIR)/obj/%.o,$(BRB_ZRODLA))
$(BRB_TEST_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_KONFIGURACJA_DIAGNOSTYCZNA -c $< -o $@
$(BRB_TEST_EFI): $(BRB_TEST_OBIEKTY) $(BRB_LDS) narzedzia/brb/sprawdz_obiekty_brb.py $(MAKE_SOURCES)
	$(PYTHON) narzedzia/brb/sprawdz_obiekty_brb.py --readelf $(READELF) --objdump $(BRB_OBJDUMP) \
		--wynik $(BRB_TEST_DIR)/relokacje_elf.txt $(BRB_TEST_OBIEKTY)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_TEST_OBIEKTY)
	@echo "[BRB] Wariant dla testow QEMU: $@"
.PHONY: brb-uefi-testowy
brb-uefi-testowy: $(BRB_TEST_EFI)

# Faza R2: WARIANTY TESTOWE ze wstrzykiwaniem bledow (nigdy w brb-x64.efi). BRB_R2_TEST:
#   1 = zadanie podkladu przekraczajace pamiec (prawdziwa odmowa firmware), 2 = wstrzyknieta odmowa podkladu,
#   3 = wstrzyknieta odmowa puli tablic, 4 = prawowity straznik zajety przed przydzialem, 5 = uszkodzony bajt obrazu.
BRB_R2_TEST         ?= 4
BRB_R2T_DIR         := $(BRB_BUILD)/r2/uefi-test-$(BRB_R2_TEST)
BRB_R2T_EFI         := $(BRB_R2T_DIR)/brb-x64-test-r2-$(BRB_R2_TEST).efi
BRB_R2T_OBIEKTY     := $(patsubst rozruch/brb/%.cpp,$(BRB_R2T_DIR)/obj/%.o,$(BRB_ZRODLA))
$(BRB_R2T_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_TEST_R2=$(BRB_R2_TEST) -c $< -o $@
$(BRB_R2T_EFI): $(BRB_R2T_OBIEKTY) $(BRB_LDS) $(MAKE_SOURCES)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_R2T_OBIEKTY)
	@echo "[BRB] Wariant testowy R2 nr $(BRB_R2_TEST): $@"
brb-uefi-test-r2: $(BRB_R2T_EFI)

# Faza 4B: WARIANTY TESTOWE ze wstrzykiwaniem bledow (nigdy w brb-x64.efi). BRB_4B_TEST (faza_4b.cpp):
#  1 brak wymaganego modulu, 3 odmowa przydzialu modulu (prawdziwa odmowa firmware), 4 GOP tylko XBGR8888,
#  5 bufor ramki za maly, 6 RSDP z bledna suma (lokalna kopia), 7 brak wpisow ACPI, 8 wyczerpanie pojemnosci mapy,
#  9 odmowa przydzialu strony kontraktu, 10 kontrakt uszkodzony po zapisie, 11 kolizja tozsamosci z oknem VA,
#  13 blad pozny po pelnej weryfikacji (wycofanie), 14 TABLICE w kontrakcie tylko korzen CR3 (PDPT/PD/PT bez
#  wlasnosci), 15 FreePages w sprzataniu zglasza blad (raport porzucenia, brak deklaracji pelnego sprzatania).
BRB_4B_TEST         ?= 1
BRB_4BT_DIR         := $(BRB_BUILD)/4b/uefi-test-$(BRB_4B_TEST)
BRB_4BT_EFI         := $(BRB_4BT_DIR)/brb-x64-test-4b-$(BRB_4B_TEST).efi
BRB_4BT_OBIEKTY     := $(patsubst rozruch/brb/%.cpp,$(BRB_4BT_DIR)/obj/%.o,$(BRB_ZRODLA))
$(BRB_4BT_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_TEST_4B=$(BRB_4B_TEST) -c $< -o $@
$(BRB_4BT_EFI): $(BRB_4BT_OBIEKTY) $(BRB_LDS) $(MAKE_SOURCES)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_4BT_OBIEKTY)
	@echo "[BRB] Wariant testowy 4B nr $(BRB_4B_TEST): $@"
.PHONY: brb-uefi-test-4b
brb-uefi-test-4b: $(BRB_4BT_EFI)

# Faza 4B: wariant diagnostyczny PROFIL MINIMALNY (tapety.pak opcjonalny; jadro startuje bez niego).
BRB_4BMIN_DIR       := $(BRB_BUILD)/4b/uefi-profil-minimalny
BRB_4BMIN_EFI       := $(BRB_4BMIN_DIR)/brb-x64-profil-minimalny.efi
BRB_4BMIN_OBIEKTY   := $(patsubst rozruch/brb/%.cpp,$(BRB_4BMIN_DIR)/obj/%.o,$(BRB_ZRODLA))
$(BRB_4BMIN_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_PROFIL_MINIMALNY -c $< -o $@
$(BRB_4BMIN_EFI): $(BRB_4BMIN_OBIEKTY) $(BRB_LDS) $(MAKE_SOURCES)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_4BMIN_OBIEKTY)
	@echo "[BRB] Wariant diagnostyczny 4B - profil minimalny: $@"
.PHONY: brb-uefi-profil-minimalny
brb-uefi-profil-minimalny: $(BRB_4BMIN_EFI)

# Faza 4C: WARIANT DIAGNOSTYCZNY 4B (rownowaznik zaakceptowanego brb-x64.efi Fazy 4B): pakiet budowany i
# weryfikowany, tryb GOP przywracany, powrot do firmware - bez ExitBootServices i bez skoku do jadra.
BRB_DIAG4B_DIR      := $(BRB_BUILD)/4c/uefi-diag-4b
BRB_DIAG4B_EFI      := $(BRB_DIAG4B_DIR)/brb-x64-diag-4b.efi
BRB_DIAG4B_OBIEKTY  := $(patsubst rozruch/brb/%.cpp,$(BRB_DIAG4B_DIR)/obj/%.o,$(BRB_ZRODLA))
$(BRB_DIAG4B_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_TRYB_DIAG_4B -c $< -o $@
$(BRB_DIAG4B_EFI): $(BRB_DIAG4B_OBIEKTY) $(BRB_LDS) $(MAKE_SOURCES)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_DIAG4B_OBIEKTY)
	@echo "[BRB] Wariant diagnostyczny 4B (bez EBS): $@"
.PHONY: brb-uefi-diag-4b
brb-uefi-diag-4b: $(BRB_DIAG4B_EFI)

# EKSPERYMENTALNA Faza 8-R0: wariant BRB rozruchu ZAINSTALOWANEGO systemu z osobnego nosnika (wpis
# rodzaj = zainstalowany, BRB_ZAINSTALOWANY_8R0). Osobny katalog i plik - nigdy brb-x64.efi, nigdy BOOTX64.EFI
# instalacji. Opis: docs/brb/faza-8-r0-rozruch-zainstalowanego.md.
#   make brb-uefi-8r0      -> .brb-build/8r0/uefi/brb-x64-8r0.efi
#   make test-brb-8r0-host -> testy hosta 8-R0 (ASan/UBSan): konfiguracja, GPT, stan, sciezki, SHA-256, cel UEFI (atrapa)
BRB_8R0_DIR      := $(BRB_BUILD)/8r0/uefi
BRB_8R0_EFI      := $(BRB_8R0_DIR)/brb-x64-8r0.efi
BRB_8R0_ZRODLA   := $(BRB_ZRODLA)
BRB_8R0_OBIEKTY  := $(patsubst rozruch/brb/%.cpp,$(BRB_8R0_DIR)/obj/%.o,$(BRB_8R0_ZRODLA))
$(BRB_8R0_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) jadro/aktualizacja/aktualizacja_rozruch.h $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_ZAINSTALOWANY_8R0 -c $< -o $@
$(BRB_8R0_EFI): $(BRB_8R0_OBIEKTY) $(BRB_LDS) narzedzia/brb/sprawdz_obiekty_brb.py $(MAKE_SOURCES)
	$(PYTHON) narzedzia/brb/sprawdz_obiekty_brb.py --readelf $(READELF) --objdump $(BRB_OBJDUMP) \
		--wynik $(BRB_8R0_DIR)/relokacje_elf.txt $(BRB_8R0_OBIEKTY)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_8R0_OBIEKTY)
	$(BRB_OBJDUMP) -h -p $@ > $(BRB_8R0_DIR)/brb-x64-8r0.objdump.txt
	@echo "[BRB] Wariant eksperymentalny 8-R0 (system zainstalowany): $@"
.PHONY: brb-uefi-8r0 test-brb-8r0-host
brb-uefi-8r0: $(BRB_8R0_EFI)
BRB_8R0_HOST_ZRODLA := rozruch/brb/wspolne/konfiguracja.cpp rozruch/brb/wspolne/iso9660.cpp \
                    rozruch/brb/wspolne/moduly_rozruchu.cpp rozruch/brb/wspolne/pamiec_podstawowa.cpp \
                    rozruch/brb/wspolne/zainstalowany.cpp rozruch/brb/wspolne/sha256.cpp \
                    rozruch/brb/uefi/cel_zainstalowany.cpp rozruch/brb/wspolne/log_szeregowy.cpp
BRB_FUZZ_8R0 ?= 200000
BRB_8R0_PLIK_SKROTU ?=
BRB_8R0_CFG ?=
$(BRB_HOST_DIR)/test-brb-8r0: testy/test_brb_8r0_host.cpp $(BRB_8R0_HOST_ZRODLA) $(BRB_NAGLOWKI) \
		jadro/aktualizacja/aktualizacja_rozruch.h $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -DBRB_ZAINSTALOWANY_8R0 -I. testy/test_brb_8r0_host.cpp \
		$(BRB_8R0_HOST_ZRODLA) -o $@
# Ten sam test bez makra 8-R0: polityka programu produkcyjnego (BPR startuje z dysku zainstalowanego systemu).
$(BRB_HOST_DIR)/test-brb-zainstalowany: testy/test_brb_8r0_host.cpp $(BRB_8R0_HOST_ZRODLA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_8r0_host.cpp $(BRB_8R0_HOST_ZRODLA) -o $@
# Instalacja natywna BPR: manifest, BRB.CFG z jadra w parserze BPR, zapis i odczyt kontrolny ESP z usterkami.
BPR_NATYWNY_ZRODLA := testy/test_bpr_natywny.cpp jadro/fs/storage_format.cpp $(BRB_KONF_ZRODLA)
$(BRB_HOST_DIR)/test-bpr-natywny: $(BPR_NATYWNY_ZRODLA) jadro/gui/rozruch_natywny.h jadro/fs/storage_format.h $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(HOST_CXX) -std=gnu++17 -O1 -g -Wall -Wextra $(HOST_INCLUDES) -I. -DBRB_TEST_HOSTA -DBURSZTYN_PSF_HOST_TEST \
		-fsanitize=address,undefined -fno-sanitize-recover=undefined $(BPR_NATYWNY_ZRODLA) -o $@
# Aktualizacje A/B na dysku BPR: produkcyjne aktualizacja.cpp + PSF + ESP na dysku z ulotna pamiecia podreczna i usterkami
# przy kazdym zapisie i FLUSH. AB_KROK=1: kazde zdarzenie (ok. 10 min); domyslnie co 12. AB_TRYBY: rodzaje usterek.
# Czesci "sterta": Sprawdz/Pobierz/Zainstaluj przez BWS na prawdziwym heap.cpp (16 MiB) i podpisany pakiet wielkosci
# prawdziwego. AB_PODPISANY: katalog z bursztyn-X.akt i X.wykaz (klucz testowy), np. katalog proby proba_ab.py.
BPR_AB_DIR := $(BRB_HOST_DIR)/ab
BPR_AB_FLAGI := -O2 -g -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=undefined \
	-ffunction-sections -fdata-sections -Ibiblioteki/mbedtls/include -Itesty/tozsamosc_produktu -DMBEDTLS_CONFIG_FILE='"host_config.h"'
BPR_AB_C := rsa rsa_internal bignum sha256 md oid platform_util constant_time
BPR_AB_CPP := testy/test_bpr_ab_host jadro/aktualizacja/aktualizacja jadro/fs/storage_format jadro/fs/psf \
	sterowniki/magazyn/blokowy rozruch/brb/wspolne/zainstalowany rozruch/brb/wspolne/pamiec_podstawowa jadro/mm/heap
AB_PODPISANY ?= $(BPR_AB_DIR)/podpisany
AB_PODPISANY_WERSJA ?= 1.0.2
AB_KROK_STERTY ?= 4000
AB_KROK ?= 12
AB_TRYBY ?= 1 2 3 4 5 6
$(BPR_AB_DIR)/%.c.o: biblioteki/mbedtls/library/%.c $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	gcc -std=c99 $(BPR_AB_FLAGI) -include limits.h -c $< -o $@
# Klucz testowy tylko w tym tescie: kopia zrodla obok wlasnego naglowka klucza (dyrektywa z cudzyslowem bierze sasiada).
$(BPR_AB_DIR)/klucz/aktualizacja.cpp: jadro/aktualizacja/aktualizacja.cpp narzedzia/aktualizacje/generuj_naglowek_klucza.py $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(PYTHON) narzedzia/aktualizacje/generuj_naglowek_klucza.py --tryb test --wyjscie $(dir $@)aktualizacja_klucz.h
	cp $< $@
$(BPR_AB_DIR)/jadro/aktualizacja/aktualizacja.cpp.o: $(BPR_AB_DIR)/klucz/aktualizacja.cpp
$(BPR_AB_DIR)/jadro/aktualizacja/aktualizacja.cpp.o: AB_ZRODLO = $(BPR_AB_DIR)/klucz/aktualizacja.cpp
$(BPR_AB_DIR)/jadro/mm/heap.cpp.o: BPR_AB_FLAGI += -DBURSZTYN_LOCK_HOST_TEST -Dkmalloc=sterta_kmalloc -Dkfree=sterta_kfree
$(BPR_AB_DIR)/podpisany/1.0.2.wykaz: narzedzia/aktualizacje/podpisz_aktualizacje.py $(MAKE_SOURCES)
	rm -rf $(BPR_AB_DIR)/podpisany && mkdir -p $(BPR_AB_DIR)/podpisany/tresc/jadro $(BPR_AB_DIR)/podpisany/tresc/konfig
	$(PYTHON) -c "import random,struct,sys; n=9908288; d=bytearray(random.Random(1).randbytes(n)); d[:120]=bytes(120); d[:7]=b'\x7fELF\2\1\1'; struct.pack_into('<Q',d,32,64); struct.pack_into('<HH',d,54,56,1); struct.pack_into('<IIQQQQQ',d,64,1,5,4096,0,0,n-4096,n-4096); open(sys.argv[1],'wb').write(d)" $(BPR_AB_DIR)/podpisany/tresc/jadro/system_operacyjny.bin
	echo 'Proba A/B' > $(BPR_AB_DIR)/podpisany/tresc/konfig/proba-ab.txt
	$(PYTHON) $< zbuduj-pakiet --zrodlo $(BPR_AB_DIR)/podpisany/tresc --wyjscie $(BPR_AB_DIR)/podpisany/bursztyn-1.0.2.akt
	$(PYTHON) $< podpisz-wykaz --pakiet $(BPR_AB_DIR)/podpisany/bursztyn-1.0.2.akt --wersja 1.0.2 --minimalna 0.1.0 --kanal stabilny \
		--prywatny narzedzia/aktualizacje/klucz-testowy-prywatny.pem --wyjscie $@
$(BPR_AB_DIR)/podpisany/za-stary.wykaz: $(BPR_AB_DIR)/podpisany/1.0.2.wykaz
	$(PYTHON) narzedzia/aktualizacje/podpisz_aktualizacje.py podpisz-wykaz --pakiet $(BPR_AB_DIR)/podpisany/bursztyn-1.0.2.akt --wersja 1.0.2 --minimalna 1.0.2 \
		--kanal stabilny --prywatny narzedzia/aktualizacje/klucz-testowy-prywatny.pem --wyjscie $@
$(BPR_AB_DIR)/%.cpp.o: %.cpp $(wildcard jadro/aktualizacja/*.h jadro/bws/bws_ota.h jadro/fs/*.h jadro/fs/*.inc jadro/gui/rozruch_natywny.h jadro/gui/cel_instalacji.h jadro/mm/heap.h) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(HOST_CXX) -std=gnu++17 -Wall -Wextra $(BPR_AB_FLAGI) $(HOST_INCLUDES) -Ijadro/aktualizacja \
		-DBURSZTYN_PSF_HOST_TEST -DBURSZTYN_AKT_TEST_HOSTA -DBRB_TEST_HOSTA -c $(or $(AB_ZRODLO),$<) -o $@
$(BPR_AB_DIR)/test-bpr-ab: $(BPR_AB_C:%=$(BPR_AB_DIR)/%.c.o) $(BPR_AB_CPP:%=$(BPR_AB_DIR)/%.cpp.o)
	$(HOST_CXX) -fsanitize=address,undefined -Wl,--gc-sections $^ -o $@
.PHONY: test-bpr-ab-host
test-bpr-ab-host: $(BPR_AB_DIR)/test-bpr-ab $(BPR_AB_DIR)/podpisany/za-stary.wykaz $(if $(filter $(BPR_AB_DIR)/podpisany,$(AB_PODPISANY)),$(BPR_AB_DIR)/podpisany/1.0.2.wykaz)
	ASAN_OPTIONS=detect_leaks=0 $< przebieg
	ASAN_OPTIONS=detect_leaks=0 $< pelne
	ASAN_OPTIONS=detect_leaks=0 $< usterki
	ASAN_OPTIONS=detect_leaks=0 $< start
	AB_PODPISANY=$(AB_PODPISANY) AB_PODPISANY_WERSJA=$(AB_PODPISANY_WERSJA) ASAN_OPTIONS=detect_leaks=0 $< sterta
	AB_ZA_STARY=$(BPR_AB_DIR)/podpisany/za-stary.wykaz AB_PODPISANY=$(AB_PODPISANY) AB_PODPISANY_WERSJA=$(AB_PODPISANY_WERSJA) ASAN_OPTIONS=detect_leaks=0 $< diagnostyka
	AB_ZA_STARY=$(BPR_AB_DIR)/podpisany/za-stary.wykaz AB_PODPISANY=$(AB_PODPISANY) AB_PODPISANY_WERSJA=$(AB_PODPISANY_WERSJA) ASAN_OPTIONS=detect_leaks=0 $< diagnostyka-nosnik
	AB_PODPISANY=$(AB_PODPISANY) AB_PODPISANY_WERSJA=$(AB_PODPISANY_WERSJA) ASAN_OPTIONS=detect_leaks=0 $< sterta-usterki $(AB_KROK_STERTY)
	for t in $(AB_TRYBY); do ASAN_OPTIONS=detect_leaks=0 $< zasilanie $(AB_KROK) $$t || exit 1; done
.PHONY: test-brb-zainstalowany-host test-bpr-natywny-host
test-brb-zainstalowany-host: $(BRB_HOST_DIR)/test-brb-zainstalowany
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-brb-zainstalowany $(BRB_FUZZ_8R0)
test-bpr-natywny-host: $(BRB_HOST_DIR)/test-bpr-natywny
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-bpr-natywny
test-brb-8r0-host: $(BRB_HOST_DIR)/test-brb-8r0
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-brb-8r0 $(BRB_FUZZ_8R0) "$(BRB_8R0_PLIK_SKROTU)" "$(BRB_8R0_CFG)"

# Faza 4C: WARIANTY TESTOWE (nigdy w brb-x64.efi). BRB_4C_TEST (faza_4b.cpp, przejscie_4c.cpp):
#  1 zatrzymanie po udanym EBS (bez przejscia), 2 prawdziwie nieaktualny MapKey przed 1. EBS + zatrzymanie po EBS,
#  3 znacznik po przelaczeniu CR3, 4 #UD, 5 #PF strona straznika IST, 6 #GP adres niekanoniczny, 7 zapis do strony
#  tylko do odczytu (IDT), 8 pobranie instrukcji ze strony NX (stos), 9 #DF (#GP przy nieobecnej bramce #GP),
#  10 oczekiwanie na NMI (QMP inject-nmi), 11 udawane LA57 - odmowa przed EBS, 12 wyczerpanie limitu prob EBS.
BRB_4C_TEST         ?= 1
BRB_4CT_DIR         := $(BRB_BUILD)/4c/uefi-test-$(BRB_4C_TEST)
BRB_4CT_EFI         := $(BRB_4CT_DIR)/brb-x64-test-4c-$(BRB_4C_TEST).efi
BRB_4CT_OBIEKTY     := $(patsubst rozruch/brb/%.cpp,$(BRB_4CT_DIR)/obj/%.o,$(BRB_ZRODLA))
$(BRB_4CT_DIR)/obj/%.o: rozruch/brb/%.cpp $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	$(CXX) $(BRB_CXXFLAGS) -DBRB_TEST_4C=$(BRB_4C_TEST) -c $< -o $@
$(BRB_4CT_EFI): $(BRB_4CT_OBIEKTY) $(BRB_LDS) $(MAKE_SOURCES)
	$(LD) $(BRB_LDFLAGS) --strip-all -o $@ $(BRB_4CT_OBIEKTY)
	@echo "[BRB] Wariant testowy 4C nr $(BRB_4C_TEST): $@"
.PHONY: brb-uefi-test-4c
brb-uefi-test-4c: $(BRB_4CT_EFI)

$(BRB_HOST_DIR)/test-brb-host: testy/test_brb_host.cpp $(BRB_ZRODLA_HOSTA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -DBRB_DIAG_STARY_4A -I. testy/test_brb_host.cpp $(BRB_ZRODLA_HOSTA) -o $@

$(BRB_HOST_DIR)/brb_pe_walidator: testy/brb_pe_walidator.cpp $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) testy/brb_pe_walidator.cpp -o $@

$(BRB_HOST_DIR)/test-brb-elf: testy/test_brb_elf.cpp testy/brb_elf_fixture.h $(BRB_TESTY_ELF_ZRODLA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_elf.cpp $(BRB_TESTY_ELF_ZRODLA) -o $@

$(BRB_HOST_DIR)/brb_fuzz_elf: testy/brb_fuzz_elf.cpp testy/brb_elf_fixture.h $(BRB_TESTY_ELF_ZRODLA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/brb_fuzz_elf.cpp $(BRB_TESTY_ELF_ZRODLA) -o $@

$(BRB_HOST_DIR)/test-brb-ladowanie: testy/test_brb_ladowanie.cpp testy/brb_elf_fixture.h $(BRB_TESTY_LAD_ZRODLA) $(BRB_NAGLOWKI) $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_ladowanie.cpp $(BRB_TESTY_LAD_ZRODLA) -o $@

# Binarium testow hosta nie moze zawierac instrukcji portow we/wy (in/out) - dostep do UART idzie przez model.
# Jadro produkcyjne ($(BRB_JADRO)) jest uzywane, jesli istnieje; w przeciwnym razie testy go pomijaja (NIE URUCHOMIONO).
test-brb-host: $(BRB_HOST_DIR)/test-brb-host $(BRB_HOST_DIR)/test-brb-elf $(BRB_HOST_DIR)/brb_fuzz_elf \
		$(BRB_HOST_DIR)/test-brb-ladowanie $(BRB_HOST_DIR)/brb_pe_walidator $(BRB_EFI)
	@if $(BRB_OBJDUMP) -d --no-show-raw-insn $(BRB_HOST_DIR)/test-brb-host | \
		grep -qE '^ +[0-9a-f]+:[[:space:]]+(in|out|ins|outs)[bwl]?[[:space:]]'; then \
		echo "[BRB] BLAD: binarium testow hosta zawiera instrukcje portow we/wy"; exit 1; fi
	$(BRB_HOST_DIR)/test-brb-host $(wildcard $(BRB_JADRO))
	$(BRB_HOST_DIR)/test-brb-elf
	$(BRB_HOST_DIR)/test-brb-ladowanie $(wildcard $(BRB_JADRO))
	$(BRB_HOST_DIR)/brb_fuzz_elf $(BRB_FUZZ_ITERACJE) 0x42524233 $(wildcard $(BRB_JADRO))
	$(BRB_HOST_DIR)/brb_pe_walidator $(BRB_EFI) \
		--wejscie-rva $$(printf '0x%X' $$(( 0x$$(cat $(BRB_UEFI_DIR)/efi_main.va) - $(BRB_OBRAZ_BAZA) ))) \
		--relokacje-elf $$(cat $(BRB_UEFI_DIR)/relokacje_elf.txt)
	$(BRB_HOST_DIR)/brb_pe_walidator --mutacje $(BRB_EFI)
	@echo "[BRB] test-brb-host: OK"

# Faza R2: elastyczne umieszczenie, rejestr zasobow, tablice przejscia + niezalezna weryfikacja, transakcja R2 na
# symulowanym UEFI (prawdziwe jadro R1B, gdy dostepne). ASan/UBSan, -Werror.
R2_JADRO ?= .brb-build/r1b/produkcyjne/system_operacyjny.stripped
$(BRB_HOST_DIR)/test-brb-r2: testy/test_brb_r2.cpp testy/brb_elf_fixture.h $(BRB_ZRODLA_HOSTA) $(BRB_NAGLOWKI) \
		jadro/mm/plan_przejscia.h jadro/mm/obraz_jadra.h jadro/mm/kontrakt_pamieci.h jadro/arch/metadane_jadra.h $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) -DBRB_TEST_HOSTA -I. testy/test_brb_r2.cpp $(BRB_ZRODLA_HOSTA) -o $@
.PHONY: test-brb-r2
test-brb-r2: $(BRB_HOST_DIR)/test-brb-r2
	$(BRB_HOST_DIR)/test-brb-r2 $(wildcard $(R2_JADRO))

# Faza 4B: normalizacja mapy, GOP, ACPI, moduly, MBI + niezalezny weryfikator, kontrakt kodem jadra, produkcyjny PMM
# (BURSZTYN_PMM_HOST_TEST), finalizacja mapy, transakcja R2+4B na symulowanym UEFI. ASan/UBSan, -Werror.
R4B_JADRO ?= .brb-build/r1b/produkcyjne/system_operacyjny.stripped
R4B_JADRO_ELF ?= .brb-build/r1b/produkcyjne/system_operacyjny.bin
R4B_SYMBOLE := __kernel_start __boot_end __text_start __text_end __rodata_start __rodata_end __data_start \
	__kernel_dynamic_end __kernel_end
$(BRB_HOST_DIR)/test-brb-4b: testy/test_brb_4b.cpp testy/test_brb_4b_e2e.inc testy/test_brb_4c.inc testy/test_brb_4c_e2e.inc \
		testy/brb_elf_fixture.h $(BRB_ZRODLA_HOSTA) $(BRB_NAGLOWKI) jadro/arch/stan_wejscia64.h jadro/mm/pmm.cpp jadro/mm/plan_przejscia.h jadro/mm/obraz_jadra.h jadro/mm/kontrakt_pamieci.h $(MAKE_SOURCES)
	@mkdir -p $(dir $@)
	g++ $(BRB_HOST_CXXFLAGS) $(HOST_INCLUDES) -DBRB_TEST_HOSTA -DBURSZTYN_PMM_HOST_TEST testy/test_brb_4b.cpp \
		$(BRB_ZRODLA_HOSTA) jadro/mm/pmm.cpp -o $@
.PHONY: test-brb-4b
test-brb-4b: $(BRB_HOST_DIR)/test-brb-4b
	ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=halt_on_error=1 $(BRB_HOST_DIR)/test-brb-4b \
		$(if $(wildcard $(R4B_JADRO_ELF)),$(R4B_JADRO) $(foreach s,$(R4B_SYMBOLE),$$($(NM) $(R4B_JADRO_ELF) | awk '$$3=="$(s)"{print $$1}')))

brb-jadro-testowe:
	@test -f "$(BRB_JADRO_ZRODLO)" || { echo "[BRB] BLAD: brak jadra zrodlowego $(BRB_JADRO_ZRODLO) (podaj BRB_JADRO_ZRODLO=...)"; exit 1; }
	@mkdir -p $(dir $(BRB_JADRO))
	$(OBJCOPY) --strip-all "$(BRB_JADRO_ZRODLO)" $(BRB_JADRO)
	@echo "[BRB] Kopia jadra do testow: $(BRB_JADRO) SHA-256 $$(sha256sum $(BRB_JADRO) | cut -c1-64)"

# T-ELF-PROD: parser BRB vs readelf/objdump na prawdziwym jadrze + mutacje jego naglowkow.
test-brb-jadro: $(BRB_HOST_DIR)/test-brb-elf
	@test -f "$(BRB_JADRO)" || { echo "[BRB] BLAD: brak $(BRB_JADRO) (make brb-jadro-testowe BRB_JADRO_ZRODLO=...)"; exit 1; }
	$(PYTHON) narzedzia/brb/porownaj_plan_readelf.py $(BRB_HOST_DIR)/test-brb-elf $(BRB_JADRO) \
		--readelf $(READELF) --objdump $(BRB_OBJDUMP)
	@echo "[BRB] test-brb-jadro: OK"

brb-uefi-wolumin: $(BRB_EFI)
	@mkdir -p $(BRB_WOLUMIN)/EFI/BOOT
	cp $(BRB_EFI) $(BRB_WOLUMIN)/EFI/BOOT/BOOTX64.EFI
	@echo "[BRB] Wolumin testowy: $(BRB_WOLUMIN) (wylacznie EFI/BOOT/BOOTX64.EFI = BRB)"
