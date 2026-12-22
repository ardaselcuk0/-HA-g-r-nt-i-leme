/*
 * sharp_ir_kayit.ino
 * Sharp GP2Y0A41SK0F (4-30 cm) icin kayit + filtre + mesafe programi.
 *
 * Baglanti (Arduino Nano/Uno):
 *   Sensor Vcc -> 5V, GND -> GND, Vo -> A0
 *   Sensorun hemen yanina, Vcc ile GND arasina en az 10 uF kondansator (uretici onerisi)
 *
 * Seri cikis (115200 baud), her 10 ms'de bir satir, CSV:
 *   t_ms,adc,filtre_x256,mesafe_mm,durum
 *     adc         : ham ADC (0-1023)
 *     filtre_x256 : medyan(3) + EMA(1/4) filtre cikisi * 256 (ir_filtre.h)
 *     mesafe_mm   : kalibrasyon varsa mesafe (mm), yoksa ya da gecersizse -1
 *     durum       : 0 = gecerli, 1 = menzil disi (uzak/hedef yok), 2 = cok yakin, 9 = kalibrasyon yok
 *
 * Kalibrasyon: tests/sharp-ir-sensor/kalibrasyon.m calistirilinca uretilen
 * kalibrasyon_sonuc.h dosyasini bu klasore kopyalayin; program onu otomatik kullanir.
 */
#include "ir_filtre.h"

#if defined(__has_include)
#if __has_include("kalibrasyon_sonuc.h")
#include "kalibrasyon_sonuc.h"
#define KALIBRE 1
#endif
#endif
#ifndef KALIBRE
#define KALIBRE 0
#endif

const uint8_t  SENSOR_PIN = A0;
const uint16_t ORNEK_MS   = 10;   /* ornekleme suresi */

ir_filtre_t filtre;
unsigned long sonraki;

void setup()
{
    Serial.begin(115200);
    ir_filtre_baslat(&filtre);
    Serial.println(F("t_ms,adc,filtre_x256,mesafe_mm,durum"));
    sonraki = millis();
}

void loop()
{
    /* delay() yerine sabit adimli zamanlama: kayma birikmez */
    if ((long)(millis() - sonraki) < 0) return;
    sonraki += ORNEK_MS;

    unsigned long t = millis();
    int16_t adc = (int16_t)analogRead(SENSOR_PIN);
    int32_t q8 = ir_filtre_adim(&filtre, adc);

    long mesafe_mm = -1;
    uint8_t durum = 9;
#if KALIBRE
    float a = (float)q8 / 256.0f;
    if (a < KAL_ADC_MIN) {
        durum = 1;
    } else if (a > KAL_ADC_MAX) {
        durum = 2;
    } else {
        float d_cm = KAL_K / (a - KAL_C) - KAL_D0;
        mesafe_mm = (long)(d_cm * 10.0f + 0.5f);
        durum = 0;
    }
#endif

    Serial.print(t);
    Serial.print(',');
    Serial.print(adc);
    Serial.print(',');
    Serial.print(q8);
    Serial.print(',');
    Serial.print(mesafe_mm);
    Serial.print(',');
    Serial.println(durum);
}
