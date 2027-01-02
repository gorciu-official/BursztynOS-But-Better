# ============================================================================
# 8. CELE GLOWNE
# ============================================================================

.PHONY: \
	all kernel iso iso-dev iso8k bios uefi \
	run run-dev runuefi runuefi-dev run-legacy runuefi-legacy run-installed run-installed-legacy \
	run8k run-test run-geom-trace runusb runusbkbd runusbmouse runusbhid \
	check-kernel check-test8k check-tools check-toolchain check-ovmf \
	toolchain-config-force prepare-disk prepare-disk-dev clean clear distclean cdysk rm help \
	test test-smoke test-security test-security-host test-regression test-nightly \
	test-local-suite

toolchain-config-force:

check-toolchain:
	@$(PYTHON) narzedzia/check_toolchain.py \
		--cc "$(CC)" --cxx "$(CXX)" \
		--host-cc "$(HOST_CC)" --host-cxx "$(HOST_CXX)" \
		--verbose

$(TOOLCHAIN_CONFIG): toolchain-config-force
	@mkdir -p .build-config
	@$(PYTHON) narzedzia/check_toolchain.py \
		--cc "$(CC)" --cxx "$(CXX)" \
		--stamp "$@" \
		--check-objects

all: $(KERNEL) $(TAPETY_PAK)

kernel: $(KERNEL)


# Compiler-generated header dependencies cover PSF, kernel and embedded Ring3.
BURSZTYNDIAGVIRTIOINPUTINIT ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYNDIAGVIRTIOINPUTINIT)),)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGVIRTIOINPUTINIT=1
endif

KERNEL_CXXFLAGS += -MMD -MP
RING3_FLAGS += -MMD -MP
MBEDTLS_CFLAGS += -MMD -MP

# Targeted base-tree diagnostics only; no normal filesystem-operation logging.
BURSZTYNDIAGPSFBOOTSTRAP ?= 0
ifeq ($(BURSZTYNDIAGPSFBOOTSTRAP),1)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGPSFBOOTSTRAP=1
endif

# Faza R1B: WYLACZNIE wariant testowy - uprzaz przenoszaca obraz fizycznie i wchodzaca przez wejscie_jadra64
# (jadro/rdzen/start_natywny.cpp). Nigdy w produkcji; obiekty kernel.o, start_natywny.o, wejscie64.o trzeba
# przebudowac (make -B) przy zmianie wariantu, bo make nie sledzi flag.
BURSZTYN_TEST_WEJSCIE64 ?= 0
ifeq ($(BURSZTYN_TEST_WEJSCIE64),1)
KERNEL_CXXFLAGS += -DBURSZTYN_TEST_WEJSCIE64=1
ASM_FLAGS += -DBURSZTYN_TEST_WEJSCIE64=1
endif
