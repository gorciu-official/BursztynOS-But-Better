# Sledzenie zaleznosci. Musi byc wlaczane jako ostatnie (flagi sa wtedy kompletne).
ASM_FLAGS += -MMD -MP

# Stempel flag: zmienia sie tylko, gdy zmieni sie kompilator (lub jego wersja), flagi lub pliki make.
FLAGS_STAMP := .build-config/flags
# Dry-run (-n, -q) i zapytania print-* niczego nie zapisuja.
ZAPYTANIE := $(findstring n,$(firstword -$(MAKEFLAGS)))$(findstring q,$(firstword -$(MAKEFLAGS)))$(filter print-%,$(MAKECMDGOALS))
ifeq ($(strip $(ZAPYTANIE)),)
$(shell mkdir -p .build-config)
$(file >$(FLAGS_STAMP).new,$(CC) $(CXX) $(shell $(CC) --version | head -n1) $(shell $(CXX) --version | head -n1) $(KERNEL_CXXFLAGS) $(MBEDTLS_CFLAGS) $(RING3_FLAGS) $(ASM_FLAGS) $(shell cat $(MAKE_SOURCES) | cksum))
$(shell cmp -s $(FLAGS_STAMP).new $(FLAGS_STAMP) && rm -f $(FLAGS_STAMP).new || mv -f $(FLAGS_STAMP).new $(FLAGS_STAMP))
endif

# Naglowki wykryte przez kompilator (-MMD -MP).
DEPFILES := $(wildcard *.d jadro/*/*.d biblioteki/mbedtls/library/*.d .ring3-brotli/*/*.d)
-include $(DEPFILES)

# Obiekty z plikiem .d sa przebudowywane po zmianie flag.
$(wildcard $(DEPFILES:.d=.o)): $(FLAGS_STAMP)

# Obiekty BPR nie maja .d (ich reguly zaleza od wszystkich naglowkow), ale tez zaleza od kompilatora.
$(BRB_OBIEKTY): $(FLAGS_STAMP)

# Bloby pakowane skryptem przebudowuja sie po jego zmianie.
BLOBY_KOMPRESOWANE := instalator_blob.o shell_blob.o przegladarka_blob.o husarz_worker_blob.o notatnik_blob.o eksplorator_blob.o kalkulator_blob.o test_blob.o demo_ui_blob.o kontrolki2_blob.o kontrolki3blob.o kontrolki4blob.o okno_informacyjne_blob.o snake_blob.o przegladarka_obrazow_blob.o aktualizacje_blob.o test_dzwieku_blob.o repro_blob.o menedzer_okien_blob.o pcm440_blob.o pcm660_blob.o tarcza_blob.o tapety_blob.o ekran_blob.o diagnostyka_blob.o menedzer_zadan_blob.o kalendarz_blob.o grajek_blob.o fpu_probe_blob.o
$(BLOBY_KOMPRESOWANE): narzedzia/kompresuj_blob.py

# "make clean all -jN" nie moze sprzatac rownolegle z budowaniem.
ifneq ($(filter clean clear distclean rm,$(MAKECMDGOALS)),)
ifneq ($(words $(MAKECMDGOALS)),1)
.NOTPARALLEL:
endif
endif

# Odczyt zmiennych przez narzedzia i testy: make -s print-OBJS
print-%:
	@: $(info $($*))
