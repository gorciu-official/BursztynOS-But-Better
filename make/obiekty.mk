# ============================================================================
# 5. LINKERY APLIKACJI .bur
# ============================================================================

#
# Shell, Kalkulator i Menedzer Okien maja obecnie identyczny kontrakt BUR:
#
#   TEXT off 0x1000, size 0x8000, VA 0x1001000
#   DATA off 0x9000, size 0x20000, VA 0x1009000
#
# Dlatego korzystaja ze wspolnego, zweryfikowanego shell_linker.ld.
#
RING3_STD_LINKER := programy/shell/shell_linker.ld

NOTATNIK_LINKER := programy/notatnik/notatnik_linker.ld

KALKULATOR_LINKER := programy/kalkulator/kalkulator_linker.ld

EKSPLORATOR_LINKER := programy/eksplorator/eksplorator_linker.ld

PRZEGLADARKA_LINKER := programy/przegladarka/przegladarka_linker.ld

AKTUALIZACJE_LINKER := programy/aktualizacje/aktualizacje_linker.ld

USTAWIENIA_LINKER := programy/ustawienia/ustawienia_linker.ld

MENEDZER_OKIEN_LINKER := programy/menedzer_okien/menedzer_okien_linker.ld

# ============================================================================
# 6. MBEDTLS
# ============================================================================

MBEDTLS_SRCS := $(wildcard biblioteki/mbedtls/library/*.c)
MBEDTLS_OBJS := pzb_domeny.o pzb_delegacja.o $(MBEDTLS_SRCS:.c=.o)

# ============================================================================
# 7. OBIEKTY JADRA
# ============================================================================

OBJS := entropia.o instalator.o instalator_blob.o storage_format.o blokowy.o ekran_blob.o ekran.o ekran_format.o bufory_grafiki.o bochs_vbe.o tapety_blob.o tapety.o btp.o \
	boot.o \
	wejscie64.o \
	start_natywny.o \
	gdt.o \
	tss.o \
	acpi.o \
	hpet.o \
	dma.o \
	usb.o \
	xhci.o \
	xhci_ring.o \
	usb_hid.o \
	hid_pointer.o \
	ohci.o \
	apic.o \
	idt.o \
	przerwania.o \
	network_device.o \
	e1000.o \
	siec.o \
	hda.o \
	hda_diag.o \
	hda_transport.o \
	ac97.o \
	wyjscie_audio.o \
	klawiatura.o \
	przegladarka_blob.o \
	husarz_worker_blob.o \
	fpu_probe_blob.o \
	mysz.o \
	zegar-rtc.o \
	pmm.o \
	vmm.o \
	psf.o \
	grafika.o \
	ekran_powitalny.o \
	syscall.o \
	syscalls.o \
	bws_nowoczesne.o \
	pci.o \
	virtio_pci.o \
	virtqueue.o \
	virtio_rng.o \
	virtio_blk.o \
	virtio_net.o \
	virtio_gpu.o \
	virtio_input.o \
	input_device.o \
	ahci.o \
	ring3.o \
	stos_jadra.o \
	stack_protector.o \
	notatnik_blob.o \
	eksplorator_blob.o \
	kalkulator_blob.o \
	loader.o \
	podpis_paczki.o \
	tozsamosc_produktu.o \
	czcionka_systemowa.o \
	kernel.o \
	shell_blob.o \
	menedzer_okien_blob.o \
	uefi_gop.o \
	dzwiek_blob.o \
	cytaty_blob.o \
	sponsorzy_blob.o \
	programisci_blob.o \
	testerzy_blob.o \
	wsparcie_mecenasi_blob.o \
	wsparcie_sponsorzy_blob.o \
	wsparcie_wkladtworczy_blob.o \
	ikona_zasilania_blob.o \
	ikona_uruchomponownie_blob.o \
	ikona_zamknij_blob.o \
	ikona_uspij_blob.o \
	ikona_zablokuj_blob.o \
	ikona_nav_wstecz_blob.o \
	ikona_nav_dalej_blob.o \
	ikona_nav_wgore_blob.o \
	ikona_folder_blob.o \
	ikona_plik_blob.o \
	ikona_app_notatnik_blob.o \
	ikona_app_kalkulator_blob.o \
	ikona_app_husarz_blob.o \
	ikona_app_testy_blob.o \
	ikona_app_snake_blob.o \
	ikona_app_eksplorator_blob.o \
	ikona_app_obrazy_blob.o \
	ikona_app_demo_ui_blob.o \
	ikona_app_kontrolki2_blob.o \
	ikona_app_kontrolki3_blob.o \
	ikona_app_kontrolki4_blob.o \
	ikona_app_aktualizacje_blob.o \
	ikona_app_ustawienia_blob.o \
	ikona_app_test_dzwieku_blob.o \
	ikona_app_diagnostyka_blob.o \
	ikona_app_shell_blob.o \
	ikona_app_tapety_blob.o \
	ikona_app_ustawienia_ekranu_blob.o \
	ikona_app_menedzer_zadan_blob.o \
	ikona_app_tarcza_blob.o \
	ikona_app_kalendarz_blob.o \
	ikona_app_grajek_blob.o \
	grajek_zasoby_blob.o \
	heap.o \
	scheduler.o \
	fpu.o \
	skladacz_obrazu.o \
 mbedtls_port.o \
 tls.o \
 bezpieczenstwo.o \
 aktualizacja.o \
	test_blob.o \
	demo_ui_blob.o \
	kontrolki2_blob.o \
	kontrolki3blob.o \
	kontrolki4blob.o \
	repro_blob.o \
	snake_blob.o \
	okno_informacyjne_blob.o \
	przegladarka_obrazow_blob.o \
	aktualizacje_blob.o \
	motyw.o \
	test_dzwieku_blob.o \
	diagnostyka_systemu.o diagnostyka_systemu_bws.o diagnostyka_systemu_boot.o diagnostyka_blob.o \
	menedzer_zadan_blob.o \
	tarcza_blob.o \
	kalendarz_blob.o \
	grajek_blob.o \
	pcm440_blob.o pcm660_blob.o \
	logo_png_blob.o \
	$(MBEDTLS_OBJS)
