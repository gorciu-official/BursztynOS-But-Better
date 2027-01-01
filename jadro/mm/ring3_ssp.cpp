#include <stddef.h>
#include <stdint.h>
#include "stack_protector.h"
#include "bws_api.h"
#include "bursztyn_gui.h"

/*
 * ============================================================================
 *  BURSZTYN OS — RUNTIME OCHRONY STOSU RING 3 (ring3_ssp.cpp)
 * ============================================================================
 *
 *  Kompilowany z `-fno-stack-protector` i dolaczany do `bursztyn_gui.o`
 *  oraz `bursztyn_gui_minimal.o`.
 *
 *  Zmienna `__stack_chk_guard` znajduje sie w prywatnej sekcji `.data` kazdego
 *  programu `.bur`. Przed przekazaniem sterowania do `_start` loader jadra
 *  (`loader.cpp`) podmienia wartosc `BUR_SSP_GUARD_PLACEHOLDER` na unikalny,
 *  losowy 64-bitowy kanarek wygenerowany dla danego procesu.
 *
 *  W przypadku wykrycia przepelnienia bufora na stosie w Ring 3 procedura
 *  `__stack_chk_fail()` wykonuje wywolanie systemowe `BWS_ZAKONCZ_PROCES`
 *  z kodem `BWS_EXIT_STACK_PROTECTOR_VIOLATION` (`0x53535056`), co powoduje
 *  bezpieczne zakonczenie wylacznie uszkodzonego procesu przez jadro.
 * ============================================================================
 */

extern "C" {

__attribute__((section(".data.ssp_guard"), aligned(8), used, visibility("default")))
uintptr_t __stack_chk_guard = BUR_SSP_GUARD_PLACEHOLDER;

[[noreturn]] __attribute__((no_stack_protector, used, visibility("default")))
void __stack_chk_fail(void) {
    for (;;) {
        (void)bws_wywolaj(
            BWS_ZAKONCZ_PROCES,
            BWS_EXIT_STACK_PROTECTOR_VIOLATION,
            0,
            0,
            0
        );
        asm volatile("ud2" ::: "memory");
    }
}

[[noreturn]] __attribute__((no_stack_protector, used, visibility("default")))
void __stack_chk_fail_local(void) {
    __stack_chk_fail();
}

} // extern "C"

/*
 * Nowsze GCC generuje wywolania mem* takze dla kodu, ktory ich jawnie nie
 * uzywa, a w Ring 3 nie ma libc. Symbole slabe: program z wlasna, mocna
 * definicja ja zachowuje. Asembler wyklucza rekurencje.
 */
extern "C" {

__attribute__((weak))
void* memcpy(void* dst, const void* src, size_t n) {
    void* d = dst;
    asm volatile("rep movsb" : "+D"(d), "+S"(src), "+c"(n) :: "memory");
    return dst;
}

__attribute__((weak))
void* memmove(void* dst, const void* src, size_t n) {
    if (reinterpret_cast<uintptr_t>(dst) - reinterpret_cast<uintptr_t>(src) >= n)
        return memcpy(dst, src, n);
    unsigned char* d = static_cast<unsigned char*>(dst) + n - 1;
    const unsigned char* s = static_cast<const unsigned char*>(src) + n - 1;
    asm volatile("std; rep movsb; cld" : "+D"(d), "+S"(s), "+c"(n) :: "memory", "cc");
    return dst;
}

__attribute__((weak))
void* memset(void* dst, int value, size_t n) {
    void* d = dst;
    asm volatile("rep stosb" : "+D"(d), "+c"(n) : "a"(value) : "memory");
    return dst;
}

__attribute__((weak))
int memcmp(const void* a, const void* b, size_t n) {
    const volatile unsigned char* x = static_cast<const unsigned char*>(a);
    const volatile unsigned char* y = static_cast<const unsigned char*>(b);
    for (size_t i = 0; i < n; ++i) {
        const unsigned char l = x[i], r = y[i];
        if (l != r) return l - r;
    }
    return 0;
}

} // extern "C"
