# ============================================================================
# 9. REGULY OGOLNE
# ============================================================================

%.o: %.cpp $(TOOLCHAIN_CONFIG)
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

%.o: %.S $(TOOLCHAIN_CONFIG)
	$(CC) $(ASM_FLAGS) -c $< -o $@

biblioteki/mbedtls/library/%.o: biblioteki/mbedtls/library/%.c $(TOOLCHAIN_CONFIG)
	$(CC) $(MBEDTLS_CFLAGS) -c $< -o $@

# ============================================================================
# 10. OBIEKTY ZE SPECJALNYMI SCIEZKAMI
# ============================================================================


# --- jadro/* explicit object rules (wariant B) ---
backend.o: jadro/gui/backend.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
bezpieczenstwo.o: jadro/bws/bezpieczenstwo.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
boot.o: jadro/arch/boot.S
	$(CC) $(ASM_FLAGS) -c $< -o $@
# Faza R1B: natywne wejscie 64-bit (metadane w .boot, wejscie_jadra64) i jego czesc C++.
wejscie64.o: jadro/arch/wejscie64.S jadro/arch/metadane_jadra_asm.h
	$(CC) $(ASM_FLAGS) -c $< -o $@
start_natywny.o: jadro/rdzen/start_natywny.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
bufory_grafiki.o: jadro/gui/bufory_grafiki.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
czcionka_systemowa.o: jadro/gui/czcionka_systemowa.cpp bsf/unicode_layout_data.inc bsf/unicode_layout_index.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
diagnostyka_systemu.o: jadro/diag/diagnostyka_systemu.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
diagnostyka_systemu_boot.o: jadro/diag/diagnostyka_systemu_boot.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
diagnostyka_systemu_bws.o: jadro/diag/diagnostyka_systemu_bws.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
ekran.o: jadro/gui/ekran.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
ekran_format.o: jadro/gui/ekran_format.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
ekran_powitalny.o: jadro/gui/ekran_powitalny.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
fpu.o: jadro/arch/fpu.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
frontend.o: jadro/gui/frontend.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
gdt.o: jadro/arch/gdt.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
gui_image.o: jadro/gui/gui_image.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
heap.o: jadro/mm/heap.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
idt.o: jadro/arch/idt.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
instalator.o: jadro/gui/instalator.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
kernel.o: jadro/rdzen/kernel.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -Os -c $< -o $@
loader.o: jadro/fs/loader.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
podpis_paczki.o: jadro/fs/podpis_paczki.cpp jadro/fs/podpis_paczki.h jadro/aktualizacja/aktualizacja_klucz.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
missing_backend.o: jadro/gui/missing_backend.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
motyw.o: jadro/gui/motyw.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
pmm.o: jadro/mm/pmm.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
przerwania.o: jadro/arch/przerwania.S
	$(CC) $(ASM_FLAGS) -c $< -o $@
psf.o: jadro/fs/psf.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -Os -c $< -o $@
ring3.o: jadro/arch/ring3.S
	$(CC) $(ASM_FLAGS) -c $< -o $@
scheduler.o: jadro/bws/scheduler.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
siec.o: jadro/siec/siec.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
skladacz_obrazu.o: jadro/gui/skladacz_obrazu.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
storage_format.o: jadro/fs/storage_format.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
stos_jadra.o: jadro/mm/stos_jadra.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
syscall.o: jadro/arch/syscall.S
	$(CC) $(ASM_FLAGS) -c $< -o $@
tapety.o: jadro/gui/tapety.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
test.o: jadro/rdzen/test.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
tls.o: jadro/siec/tls.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
tss.o: jadro/arch/tss.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@
vmm.o: jadro/mm/vmm.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

# ============================================================================
# KONFIGURACJA KLUCZA AKTUALIZACJI
# ============================================================================
# Domyslnie kompilujemy z kluczem wydania (release).
# Opcje: release, test, dev (z BURSZTYN_AKT_KLUCZ_PUBLICZNY=<plik.pem>)
BURSZTYN_AKT_TRUST_ROOT ?= release

# FORCE uruchamia generator za kazdym razem; zapisuje on plik tylko, gdy klucz sie zmienil.
jadro/aktualizacja/aktualizacja_klucz.h: FORCE
	@$(PYTHON) narzedzia/aktualizacje/generuj_naglowek_klucza.py --tryb $(BURSZTYN_AKT_TRUST_ROOT) $(if $(BURSZTYN_AKT_KLUCZ_PUBLICZNY),--publiczny $(BURSZTYN_AKT_KLUCZ_PUBLICZNY),) --wyjscie jadro/aktualizacja/aktualizacja_klucz.h

aktualizacja.o: jadro/aktualizacja/aktualizacja.cpp jadro/aktualizacja/aktualizacja.h jadro/aktualizacja/aktualizacja_format.h jadro/aktualizacja/aktualizacja_klucz.h
	$(CXX) $(KERNEL_CXXFLAGS) -Os -c $< -o $@

mbedtls_port.o: biblioteki/mbedtls/mbedtls_port.cpp biblioteki/mbedtls/bursztyn_mbedtls_config.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

# Bounded resource tables in the modern BWS layer are intentionally dynamic;
# optimize its dispatcher for size so the fixed pre-Ring3 kernel VA contract
# (kernel <= 14 MiB with >= 2 MiB guard below RING3_BASE at 16 MiB) remains intact.
bws_nowoczesne.o: jadro/bws/bws_nowoczesne.cpp jadro/bws/bws_nowoczesne.h jadro/bws/bws_api.h jadro/bws/bws_hda_diag.h sterowniki/dzwiek/hda.h sterowniki/dzwiek/hda_diag.h sterowniki/dzwiek/hda_diag_format.h
	$(CXX) $(KERNEL_CXXFLAGS) -Os -c $< -o $@

syscalls.o: jadro/bws/syscalls.cpp jadro/bws/bws_api.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

hda.o: sterowniki/dzwiek/hda.cpp sterowniki/dzwiek/hda_pcm_aplikacji.h sterowniki/dzwiek/hda_pcm_ring.h jadro/dzwiek/pcm_jadro.h jadro/dzwiek/mikser_pcm.h sterowniki/dzwiek/hda_transport.h sterowniki/dzwiek/hda.h sterowniki/dzwiek/hda_wewnetrzny.h sterowniki/dzwiek/hda_diag_format.h jadro/mm/pamiec.h sterowniki/pci/pci.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

hda_transport.o: sterowniki/dzwiek/hda_transport.cpp sterowniki/dzwiek/hda_transport.h sterowniki/dzwiek/hda_diag_format.h jadro/mm/pamiec.h sterowniki/pci/pci.h sterowniki/dma.h sterowniki/czas/hpet.h
	$(CXX) $(KERNEL_CXXFLAGS) -c sterowniki/dzwiek/hda_transport.cpp -o $@

ac97.o: sterowniki/dzwiek/ac97.cpp sterowniki/dzwiek/ac97.h sterowniki/dzwiek/ac97_rdzen.h sterowniki/dzwiek/ac97_pcm.h sterowniki/dzwiek/ac97_rejestry.h jadro/dzwiek/mikser_pcm.h sterowniki/pci/pci.h sterowniki/dma.h sterowniki/czas/hpet.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

wyjscie_audio.o: jadro/dzwiek/wyjscie_audio.cpp jadro/dzwiek/wyjscie_audio.h jadro/dzwiek/wyjscie_audio_polityka.h jadro/dzwiek/pcm_aplikacji.h sterowniki/dzwiek/hda_pcm_aplikacji.h sterowniki/dzwiek/ac97.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

hda_diag.o: sterowniki/dzwiek/hda_diag.cpp sterowniki/dzwiek/hda_transport.h sterowniki/dzwiek/hda_diag.h sterowniki/dzwiek/hda_diag_format.h sterowniki/dzwiek/hda_wewnetrzny.h sterowniki/dzwiek/hda.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

uefi_gop.o: sterowniki/grafika/uefi_gop.cpp sterowniki/grafika/uefi_gop.h
	$(CXX) $(KERNEL_CXXFLAGS) -c $< -o $@

hpet.o: sterowniki/czas/hpet.cpp sterowniki/czas/hpet.h sterowniki/platforma/acpi.h jadro/mm/pamiec.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

dma.o: sterowniki/dma.cpp sterowniki/dma.h jadro/mm/pamiec.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

usb.o: sterowniki/usb/usb.cpp sterowniki/usb/usb.h sterowniki/usb/xhci.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

xhci.o: sterowniki/usb/xhci.cpp sterowniki/usb/xhci.h sterowniki/usb/xhci_ring.h
	$(CXX) $(KERNEL_CXXFLAGS) -Os -I. -c $< -o $@

xhci_ring.o: sterowniki/usb/xhci_ring.cpp sterowniki/usb/xhci_ring.h sterowniki/usb/xhci_trb.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

usb_hid.o: sterowniki/usb/usb_hid.cpp sterowniki/usb/usb_hid.h sterowniki/wejscie/input_device.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

pci.o: sterowniki/pci/pci.cpp sterowniki/pci/pci.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

virtqueue.o: sterowniki/virtio/virtqueue.cpp sterowniki/virtio/virtqueue.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

virtio_pci.o: sterowniki/virtio/virtio_pci.cpp sterowniki/virtio/virtio_pci.h sterowniki/virtio/virtqueue.h sterowniki/pci/pci.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

virtio_gpu.o: sterowniki/virtio/virtio_gpu.cpp sterowniki/virtio/virtio_gpu.h sterowniki/virtio/virtio_pci.h sterowniki/virtio/virtqueue.h sterowniki/pci/pci.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

virtio_rng.o: sterowniki/virtio/virtio_rng.cpp sterowniki/virtio/virtio_rng.h sterowniki/virtio/virtio_pci.h sterowniki/virtio/virtqueue.h sterowniki/pci/pci.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

virtio_blk.o: sterowniki/virtio/virtio_blk.cpp sterowniki/virtio/virtio_blk.h sterowniki/virtio/virtio_pci.h sterowniki/virtio/virtqueue.h sterowniki/pci/pci.h sterowniki/magazyn/blokowy.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

virtio_net.o: sterowniki/virtio/virtio_net.cpp sterowniki/virtio/virtio_net.h sterowniki/virtio/virtio_pci.h sterowniki/virtio/virtqueue.h sterowniki/pci/pci.h sterowniki/siec/network_device.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

virtio_input.o: sterowniki/virtio/virtio_input.cpp sterowniki/virtio/virtio_input.h sterowniki/virtio/virtio_pci.h sterowniki/virtio/virtqueue.h sterowniki/pci/pci.h sterowniki/wejscie/input_device.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

ahci.o: sterowniki/magazyn/ahci.cpp sterowniki/magazyn/ahci.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

blokowy.o: sterowniki/magazyn/blokowy.cpp sterowniki/magazyn/blokowy.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

e1000.o: sterowniki/siec/e1000.cpp sterowniki/siec/e1000.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

network_device.o: sterowniki/siec/network_device.cpp sterowniki/siec/network_device.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

klawiatura.o: sterowniki/wejscie/klawiatura.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

mysz.o: sterowniki/wejscie/mysz.cpp
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

input_device.o: sterowniki/wejscie/input_device.cpp sterowniki/wejscie/input_device.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

acpi.o: sterowniki/platforma/acpi.cpp sterowniki/platforma/acpi.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

apic.o: sterowniki/platforma/apic.cpp sterowniki/platforma/apic.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

grafika.o: sterowniki/grafika/grafika.cpp sterowniki/grafika/grafika.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@

zegar-rtc.o: sterowniki/czas/zegar-rtc.cpp sterowniki/czas/zegar-rtc.h
	$(CXX) $(KERNEL_CXXFLAGS) -I. -c $< -o $@
