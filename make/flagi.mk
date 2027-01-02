# ============================================================================
# 4. FLAGI KOMPILACJI
# ============================================================================

CPU_FLAGS := \
	-mcmodel=large \
	-mno-red-zone \
	-mno-mmx \
	-mno-sse \
	-mno-sse2

HARDEN_FLAGS := \
	-fstack-protector-strong \
	-mstack-protector-guard=global \
	-fcf-protection=none \
	-fno-pic \
	-fno-pie

FREESTANDING_FLAGS := \
	-ffreestanding \
	-fno-asynchronous-unwind-tables \
	-fno-unwind-tables

WARN_CXX := \
	-Wall \
	-Wextra \
	-Wpedantic

WARN_C := \
	-Wall \
	-Wextra

MBEDTLS_INCLUDES := \
	-Ibiblioteki/mbedtls/include \
	-Ibiblioteki/mbedtls

# Nagłówki sterowników po przenosinach z korzenia (sterowniki/pci/pci.h, virtio_*.h, …).
STEROWNIKI_INCLUDES := \
	-Isterowniki/pci \
	-Isterowniki/virtio \
	-Isterowniki/magazyn \
	-Isterowniki/siec \
	-Isterowniki/wejscie \
	-Isterowniki/czas \
	-Isterowniki/platforma \
	-Isterowniki/grafika \
	-Isterowniki

# Nagłówki jądra po przenosinach do jadro/ (wariant B).
JADRO_INCLUDES := \
	-Ijadro/arch \
	-Ijadro/mm \
	-Ijadro/fs \
	-Ijadro/bws \
	-Ijadro/gui \
	-Ijadro/siec \
	-Ijadro/aktualizacja \
	-Ijadro/diag \
	-Ijadro/rdzen

# Wspólne -I dla harnessów host (g++ lokalny).
HOST_INCLUDES := -I. $(STEROWNIKI_INCLUDES) $(JADRO_INCLUDES)

MBEDTLS_CONFIG := \
	-DMBEDTLS_USER_CONFIG_FILE=\"bursztyn_mbedtls_config.h\"

KERNEL_CXXFLAGS := \
	-mgeneral-regs-only \
	-std=gnu++17 \
	-O2 -g \
	-I. \
	$(FREESTANDING_FLAGS) \
	$(CPU_FLAGS) \
	$(HARDEN_FLAGS) \
	$(WARN_CXX) \
	-fno-exceptions \
	-fno-rtti \
	-fstack-usage \
	$(MBEDTLS_CONFIG) \
	$(MBEDTLS_INCLUDES) \
	$(STEROWNIKI_INCLUDES) \
	$(JADRO_INCLUDES) \
	-DBURSZTYN_DEFAULT_DISPLAY_720P=1

MBEDTLS_CFLAGS := \
	-std=gnu11 \
	-Os \
	$(FREESTANDING_FLAGS) \
	$(CPU_FLAGS) \
	$(HARDEN_FLAGS) \
	$(WARN_C) \
	-fstack-usage \
	$(MBEDTLS_CONFIG) \
	$(MBEDTLS_INCLUDES)

RING3_FLAGS := \
	-std=gnu++17 \
	-O2 \
	-I. \
	$(FREESTANDING_FLAGS) \
	$(CPU_FLAGS) \
	$(HARDEN_FLAGS) \
	$(WARN_CXX) \
	-ffunction-sections \
	-fdata-sections \
	-fno-exceptions \
	-fno-rtti \
	-fno-threadsafe-statics -DBSF_NATIVE=1 -fcheck-new \
	$(STEROWNIKI_INCLUDES) \
	$(JADRO_INCLUDES)

# Explicit rollout switch: v2 (relocatable PIE + Ring 3 ASLR) is the release default; BUR_FORMAT=1 remains supported.
BUR_FORMAT ?= 2
ifeq ($(filter $(BUR_FORMAT),1 2),)
$(error BUR_FORMAT must be 1 or 2)
endif
ifeq ($(BUR_FORMAT),2)
RING3_FLAGS := $(filter-out -mcmodel=large -fno-pic -fno-pie,$(RING3_FLAGS)) -mcmodel=small -fPIE -fvisibility=hidden
BUR_CONVERT = $(PYTHON) narzedzia/elftoburv2.py
bur_linker = bur_v2_linker.ld
BUR_ORPHANS =
else
BUR_CONVERT = $(OBJCOPY) -O binary
bur_linker = $(1)
BUR_ORPHANS = --orphan-handling=error
endif

BURSZTYN_DIAG_FORCE_TAPETY_PIE_BASE ?=
ifneq ($(strip $(BURSZTYN_DIAG_FORCE_TAPETY_PIE_BASE)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_FORCE_TAPETY_PIE_BASE=$(BURSZTYN_DIAG_FORCE_TAPETY_PIE_BASE)ULL
endif
# Faza 4C-S: WYLACZNIE wariant testowy - sondy sprzetowego egzekwowania W^X (vmm.cpp, hak w idt.cpp). Domyslnie 0.
BURSZTYN_TEST_WX ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_TEST_WX)),)
KERNEL_CXXFLAGS += -DBURSZTYN_TEST_WX=1
endif
# Faza 4C-D: WYLACZNIE diagnostyka - sondy Ring 3 dostepu do stron nadzorcy (testy/ring3_sonda/). Domyslnie 0.
BURSZTYN_TEST_RING3_SONDY ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_TEST_RING3_SONDY)),)
KERNEL_CXXFLAGS += -DBURSZTYN_TEST_RING3_SONDY=1
endif
# Faza 4C-S2: WYLACZNIE wariant testowy (wymaga BURSZTYN_TEST_WX=1) - natywne sondy ramek kodu aplikacji na ramkach
# ofiarnych, kontrole negatywne audytu globalnego i stres cyklu zycia procesow (vmm.cpp, kernel.cpp). Domyslnie 0.
BURSZTYN_TEST_4CS2 ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_TEST_4CS2)),)
KERNEL_CXXFLAGS += -DBURSZTYN_TEST_4CS2=1
endif
# Faza 4C-D: WYLACZNIE diagnostyka - stan naglowka /menedzer_okien.bur w PSF na etapach startu. Domyslnie 0.
BURSZTYN_DIAG_BUR_NAGLOWEK ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_BUR_NAGLOWEK)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_BUR_NAGLOWEK=1
endif
BURSZTYN_DIAG_LATE_KMAP ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_LATE_KMAP)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_LATE_KMAP=1
endif
BURSZTYN_DIAG_VMM_SELFTEST ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_VMM_SELFTEST)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_VMM_SELFTEST=1
endif
BURSZTYN_DIAG_VMM_NO_SYNC ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_VMM_NO_SYNC)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_VMM_NO_SYNC=1
endif
BURSZTYN_DIAG_RESIZE_LATENCY ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_RESIZE_LATENCY)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_RESIZE_LATENCY=1
endif
# Log cyklu zycia procesow (wolne ramki PMM przy zwolnieniu slotu) - pomiar wyciekow w testach natywnych. Domyslnie wylaczone.
BURSZTYN_DIAG_PROC_LIFECYCLE ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_PROC_LIFECYCLE)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_PROC_LIFECYCLE=1
endif
BURSZTYN_DIAG_GEOM_TRACE ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_GEOM_TRACE) $(GEOM_TRACE)),)
RING3_FLAGS += -DBURSZTYN_DIAG_GEOM_TRACE=1
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_GEOM_TRACE=1
endif

# Telemetria startu / WM-BOOT / BOOT-TELEMETRY. Domyslnie wylaczona.
BURSZTYN_DIAG_BOOT ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_BOOT)),)
RING3_FLAGS += -DBURSZTYN_DIAG_BOOT=1
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_BOOT=1
endif

# Szczegolowe logi warstw kompozytora BWS. Domyslnie wylaczone.
BURSZTYN_DEBUG_GUI_LAYERS ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DEBUG_GUI_LAYERS)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DEBUG_GUI_LAYERS=1
endif

# Metryki kosztu skladania/prezentacji sceny. Wylaczone w obrazie produkcyjnym.
BURSZTYN_DEBUG_PERF ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DEBUG_PERF)),)
	KERNEL_CXXFLAGS += -DBURSZTYN_DEBUG_PERF=1
endif

# Metryki ruchu kursora, drag i coalescingu dirty. Wylaczone domyslnie.
BURSZTYN_DEBUG_GUI_PERF ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DEBUG_GUI_PERF)),)
	KERNEL_CXXFLAGS += -DBURSZTYN_DEBUG_GUI_PERF=1
endif

# Pomiar etapow BWS10/BUR bez zmiany semantyki loadera.
BURSZTYN_DEBUG_LOADER_PERF ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DEBUG_LOADER_PERF)),)
	KERNEL_CXXFLAGS += -DBURSZTYN_DEBUG_LOADER_PERF=1
endif

# DIAG: N pustych plikow w /uzytkownicy/Pulpit/duzy (test duzych katalogow Eksploratora).
BURSZTYN_DIAG_FIXTURE_FILES ?= 0
ifneq ($(BURSZTYN_DIAG_FIXTURE_FILES),0)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_FIXTURE_FILES=$(BURSZTYN_DIAG_FIXTURE_FILES)
endif

# A/B: stare aktywne oczekiwanie (pause) na zakonczenie komendy VirtIO-GPU.
BURSZTYN_GPU_POLL_WAIT ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_GPU_POLL_WAIT)),)
KERNEL_CXXFLAGS += -DBURSZTYN_GPU_POLL_WAIT=1
endif
virtio_gpu.o kernel.o: .build-config/gui-perf

# Lokalny serwer HTTPS z testowym root CA (tylko diagnostyka; patrz tls.cpp):
#   make iso BURSZTYN_DIAG_TEST_CA=1  (generuje jadro/siec/tls_test_ca.generated.h z .tls-fixture/ca.pem)
BURSZTYN_DIAG_TEST_CA ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_TEST_CA)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_TEST_CA=1
tls.o: jadro/siec/tls_test_ca.generated.h
jadro/siec/tls_test_ca.generated.h:
	testy/husarz_load/make_tls_fixture.sh
	$(PYTHON) narzedzia/generuj_test_ca.py .tls-fixture/ca.pem $@
endif

# Pomiar kosztu kryptografii handshake'u w gosciu ([TLS COST] w logu szeregowym).
BURSZTYN_DIAG_TLS_COST ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_TLS_COST)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_TLS_COST=1
endif

# A/B pomiarow: wylacza kooperacyjne oddawanie CPU w obliczeniach TLS.
BURSZTYN_DIAG_NO_YIELD ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_NO_YIELD)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_NO_YIELD=1
endif

# A/B pomiarow: wylacza cien warstwy (tear-free prezentacje).
BURSZTYN_DIAG_NO_SHADOW ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_NO_SHADOW)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_NO_SHADOW=1
endif

# Diagnostyczny 16 KiB stos jadra (reprodukcja historycznego overflow).
# Wylacznie do kontrolowanych testow: make iso BURSZTYN_DIAG_STOS16K=1
BURSZTYN_DIAG_STOS16K ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_STOS16K)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_STOS16K=1
endif

# Opcjonalne verbose logi OTA trace i stack metrics (domyslnie wylaczone w wydaniu)
BURSZTYN_OTA_TRACE ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_OTA_TRACE)),)
KERNEL_CXXFLAGS += -DBURSZTYN_OTA_TRACE=1
RING3_FLAGS += -DBURSZTYN_OTA_TRACE=1
endif

BURSZTYN_STACK_TRACE ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_STACK_TRACE)),)
KERNEL_CXXFLAGS += -DBURSZTYN_STACK_TRACE=1
endif

# Bounded early PCI/VirtIO probe tracing. Disabled in production builds.
BURSZTYN_DIAG_PCI_TRACE ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_PCI_TRACE)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_PCI_TRACE=1
endif

# Dokladne znaczniki diagnostyczne wczesnego bootu VirtIO/PCI.  Tryb jest
# wylaczony w obrazie produkcyjnym i sluzy wylacznie do odtworzenia zawieszen.
BURSZTYN_DIAG_VIRTIO_BOOT ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_VIRTIO_BOOT)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_VIRTIO_BOOT=1
endif

BURSZTYN_DIAG_TAPETY ?= 0
BURSZTYNDIAGTAPETY ?= $(BURSZTYN_DIAG_TAPETY)
ifneq ($(filter 1 yes true,$(BURSZTYNDIAGTAPETY) $(BURSZTYN_DIAG_TAPETY)),)
RING3_FLAGS += -DBURSZTYNDIAGTAPETY=1 -DBURSZTYN_DIAG_TAPETY=1
KERNEL_CXXFLAGS += -DBURSZTYNDIAGTAPETY=1 -DBURSZTYN_DIAG_TAPETY=1
endif
BURSZTYN_DIAG_RESIZE_ROUTING ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYN_DIAG_RESIZE_ROUTING)),)
KERNEL_CXXFLAGS += -DBURSZTYN_DIAG_RESIZE_ROUTING=1
endif

BURSZTYNDIAGTAPETYPERF ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYNDIAGTAPETYPERF)),)
RING3_FLAGS += -DBURSZTYNDIAGTAPETYPERF=1
KERNEL_CXXFLAGS += -DBURSZTYNDIAGTAPETYPERF=1
endif

BURSZTYNDIAGREBOOT ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYNDIAGREBOOT) $(BURSZTYN_DIAG_REBOOT)),)
RING3_FLAGS += -DBURSZTYNDIAGREBOOT=1
KERNEL_CXXFLAGS += -DBURSZTYNDIAGREBOOT=1
endif

# Szczegolowe logi kazdego zdarzenia wskaznika. Domyslnie wylaczone;
# jednorazowe logi rejestracji urzadzenia i zmiany wlasciciela pozostaja aktywne.
BURSZTYNDIAGINPUTPOINTER ?= 0
ifneq ($(filter 1 yes true,$(BURSZTYNDIAGINPUTPOINTER)),)
KERNEL_CXXFLAGS += -DBURSZTYNDIAGINPUTPOINTER=1
endif

#
# Pliki .S kompilujemy przez GCC, nie bezposrednio przez `as`.
# Dzieki temu zachowujemy prawidlowa obsluge assembler-with-cpp dla .S.
#
ASM_FLAGS := \
	-ffreestanding \
	-mno-red-zone \
	-fno-pic \
	-fno-pie

# Faza 6-S.5a-BOOT-SAFE (H2): kontrakt granicy obrazu dla linkera generowany z jadro/mm/pamiec.h (jedyne zrodlo).
GRANICA_DIR := .granica-obrazu
GRANICA_LD := $(GRANICA_DIR)/granica_obrazu.ld
GRANICA_JSON := $(GRANICA_DIR)/granica-obrazu.json

KERNEL_LDFLAGS := \
	-T jadro/arch/linker.ld \
	-Wl,-L,$(GRANICA_DIR) \
	-nostdlib \
	-no-pie \
	-static \
	-Wl,-z,noexecstack \
	-Wl,-z,max-page-size=0x1000 \
	-Wl,--build-id=none

RING3_LDFLAGS := \
	-nostdlib \
	-no-pie \
	--gc-sections \
	--undefined=__stack_chk_guard \
	--undefined=__stack_chk_fail

ifeq ($(BUR_FORMAT),2)
RING3_LDFLAGS := $(filter-out -no-pie,$(RING3_LDFLAGS)) -shared -Bsymbolic --no-undefined -z text
endif
