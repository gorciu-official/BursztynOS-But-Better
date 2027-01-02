# ============================================================================
# 17. DZWIEK WAV OSADZONY W JADRZE
# ============================================================================

dzwiek.wav:
	@echo "UWAGA: brak dzwiek.wav - tworze pusty plik zastepczy."
	@touch $@

dzwiek_blob.o: dzwiek.wav
	$(LD) -r -b binary $< -o $@

cytaty_blob.o: cytaty.txt
	$(LD) -r -b binary $< -o $@

sponsorzy_blob.o: dane/sponsorze/sponsorzy
	$(LD) -r -b binary $< -o $@

kernel.o aktualizacja.o: jadro/rdzen/wersja_systemu.h

# ============================================================================
# 18. LINKOWANIE JADRA
# ============================================================================

$(GRANICA_LD): jadro/mm/pamiec.h narzedzia/granica_obrazu_ld.py narzedzia/brb/granica_obrazu_kvm3v4.py
	$(PYTHON) narzedzia/granica_obrazu_ld.py jadro/mm/pamiec.h $@

# BOOT-SAFE (H2): obraz po linkowaniu przechodzi bramke granicy (PT_LOAD z BSS, zaokraglenie do strony, symbole
# __kernel_start/__kernel_end, limit z pamiec.h) ZANIM stanie sie celem $(KERNEL) - zaden konsument (ISO, CI,
# instalator) nie dostanie obrazu przekraczajacego kontrakt. Porazka usuwa obraz tymczasowy.
$(KERNEL): $(OBJS) jadro/arch/linker.ld $(GRANICA_LD) jadro/mm/pamiec.h narzedzia/brb/granica_obrazu_kvm3v4.py $(TOOLCHAIN_CONFIG)
	$(CXX) $(KERNEL_LDFLAGS) -o $@.tmp $(OBJS) -lgcc
	@$(PYTHON) narzedzia/brb/granica_obrazu_kvm3v4.py $@.tmp --pamiec-h jadro/mm/pamiec.h --wyjscie $(GRANICA_JSON) >/dev/null \
		|| { echo "[GRANICA] BLAD: obraz jadra narusza kontrakt granicy (szczegoly: $(GRANICA_JSON))"; rm -f $@.tmp; exit 1; }
	@mv -f $@.tmp $@
	@echo "[GRANICA] PASS: $(KERNEL) miesci sie w KERNEL_MAX_END_ALLOWED ($(GRANICA_JSON))"

# ============================================================================
# 19. KONTROLA MULTIBOOT2
# ============================================================================

check-kernel: $(KERNEL)
	@$(PYTHON) narzedzia/sprawdz_multiboot2.py $(KERNEL)
