/*
 * ir_filtre.h
 * Sharp IR sensor icin nedensel gurultu filtresi: medyan(3) + EMA(1/2^K).
 *
 * tests/sharp-ir-sensor/gurultu_filtresi.m dosyasindaki MATLAB modeliyle
 * bit bit ayni sonucu verir (tests/sharp-ir-sensor/ir_filtre_test.c ile dogrulandi).
 *
 * Saf C'dir: Arduino'da da, PC'de de derlenir. Kayan nokta kullanmaz.
 * Not: Arduino Uno/Nano'da int 16 bittir; ara hesaplar bu yuzden int32_t ile yapilir.
 *
 * Kullanim:
 *   ir_filtre_t f;
 *   ir_filtre_baslat(&f);
 *   int32_t q8 = ir_filtre_adim(&f, analogRead(A0));   // 8 kesir bitli sonuc
 *   int adc_filtreli = (int)(q8 >> 8);                    // tamsayi kismi
 */
#ifndef IR_FILTRE_H
#define IR_FILTRE_H

#include <stdint.h>

#ifndef IR_EMA_K
#define IR_EMA_K 2          /* alfa = 1/2^K = 1/4 -> yaklasik 4,6 Hz kesim (100 Hz ornekleme) */
#endif

typedef struct {
    int16_t buf[3];         /* son 3 ham ornek */
    uint8_t idx;
    uint8_t basladi;
    int32_t acc;            /* EMA durumu, 8 kesir bit (deger * 256) */
} ir_filtre_t;

static inline int16_t ir_medyan3(int16_t a, int16_t b, int16_t c)
{
    if (a > b) { int16_t t = a; a = b; b = t; }
    if (b > c) { b = c; }
    return (a > b) ? a : b;
}

/* Isaretli sayiyi 2^k'ya bolup asagi yuvarlar (MATLAB floor ile ayni). */
static inline int32_t ir_floor_kaydir(int32_t d, uint8_t k)
{
    if (d >= 0) return d >> k;
    return -(((-d) + ((int32_t)1 << k) - 1) >> k);
}

static inline void ir_filtre_baslat(ir_filtre_t *f)
{
    f->idx = 0;
    f->basladi = 0;
    f->acc = 0;
    f->buf[0] = f->buf[1] = f->buf[2] = 0;
}

/* Bir ham ADC ornegi (0-1023) alir, filtreli degeri 8 kesir bitli dondurur. */
static inline int32_t ir_filtre_adim(ir_filtre_t *f, int16_t x)
{
    int16_t m;
    if (!f->basladi) {
        /* Pencere ilk ornekle doldurulur (MATLAB modeliyle ayni) */
        f->buf[0] = f->buf[1] = f->buf[2] = x;
        f->acc = (int32_t)x * 256;
        f->basladi = 1;
    }
    f->buf[f->idx] = x;
    f->idx = (uint8_t)((f->idx + 1) % 3);
    m = ir_medyan3(f->buf[0], f->buf[1], f->buf[2]);
    f->acc += ir_floor_kaydir((int32_t)m * 256 - f->acc, IR_EMA_K);
    return f->acc;
}

#endif /* IR_FILTRE_H */
