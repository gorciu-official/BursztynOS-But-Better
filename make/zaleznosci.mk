# Sledzenie zaleznosci. Musi byc wlaczane jako ostatnie (flagi sa wtedy kompletne).
ASM_FLAGS += -MMD -MP

# Stempel flag: zmienia sie tylko, gdy zmieni sie kompilator, flagi lub pliki make.
FLAGS_STAMP := .build-config/flags
# Dry-run (-n, -q) i zapytania print-* niczego nie zapisuja.
ZAPYTANIE := $(findstring n,$(firstword -$(MAKEFLAGS)))$(findstring q,$(firstword -$(MAKEFLAGS)))$(filter print-%,$(MAKECMDGOALS))
ifeq ($(strip $(ZAPYTANIE)),)
$(shell mkdir -p .build-config)
$(file >$(FLAGS_STAMP).new,$(CC) $(CXX) $(KERNEL_CXXFLAGS) $(MBEDTLS_CFLAGS) $(RING3_FLAGS) $(ASM_FLAGS) $(shell cat $(MAKE_SOURCES) | cksum))
$(shell cmp -s $(FLAGS_STAMP).new $(FLAGS_STAMP) && rm -f $(FLAGS_STAMP).new || mv -f $(FLAGS_STAMP).new $(FLAGS_STAMP))
endif

# Naglowki wykryte przez kompilator (-MMD -MP).
DEPFILES := $(wildcard *.d jadro/*/*.d biblioteki/mbedtls/library/*.d .ring3-brotli/*/*.d)
-include $(DEPFILES)

# Obiekty z plikiem .d sa przebudowywane po zmianie flag.
$(wildcard $(DEPFILES:.d=.o)): $(FLAGS_STAMP)

# "make clean all -jN" nie moze sprzatac rownolegle z budowaniem.
ifneq ($(filter clean clear distclean rm,$(MAKECMDGOALS)),)
ifneq ($(words $(MAKECMDGOALS)),1)
.NOTPARALLEL:
endif
endif

# Odczyt zmiennych przez narzedzia i testy: make -s print-OBJS
print-%:
	@: $(info $($*))
