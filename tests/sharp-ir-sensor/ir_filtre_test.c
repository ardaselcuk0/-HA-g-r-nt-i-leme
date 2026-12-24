/*
 * ir_filtre_test.c
 * arduino/sharp_ir_kayit/ir_filtre.h dosyasini PC'de calistirir:
 * CSV kaydini (t_ms,adc) okur, her ornegi filtreden gecirir ve
 * 8 kesir bitli sonucu (deger * 256) satir satir yazar.
 * MATLAB tarafi (filtre_c_karsilastir.m) bu ciktiyi kendi modeliyle karsilastirir.
 *
 * Derleme:  gcc -O2 -Wall -Wextra -I../../arduino/sharp_ir_kayit -o ir_filtre_test ir_filtre_test.c
 * Calisma:  ./ir_filtre_test hareket_5_25cm.csv c_cikis.txt
 */
#include <stdio.h>
#include "ir_filtre.h"

int main(int argc, char **argv)
{
    const char *giris = (argc > 1) ? argv[1] : "hareket_5_25cm.csv";
    const char *cikis = (argc > 2) ? argv[2] : "c_cikis.txt";
    FILE *fi = fopen(giris, "r");
    FILE *fo;
    char satir[128];
    long t;
    int adc, n = 0;
    ir_filtre_t f;

    if (!fi) { fprintf(stderr, "Giris acilamadi: %s\n", giris); return 1; }
    fo = fopen(cikis, "w");
    if (!fo) { fprintf(stderr, "Cikis acilamadi: %s\n", cikis); fclose(fi); return 1; }

    ir_filtre_baslat(&f);
    if (!fgets(satir, sizeof satir, fi)) { fclose(fi); fclose(fo); return 1; }  /* baslik */
    while (fgets(satir, sizeof satir, fi)) {
        if (sscanf(satir, "%ld,%d", &t, &adc) == 2) {
            fprintf(fo, "%ld\n", (long)ir_filtre_adim(&f, (int16_t)adc));
            n++;
        }
    }
    fclose(fi);
    fclose(fo);
    printf("%d ornek filtrelendi -> %s\n", n, cikis);
    return 0;
}
