// Hardware layer for the ESP32-S3. Library versions are pinned in platformio.ini.
#include "hal.h"
#include <Arduino.h>
#include <Wire.h>
#include <Preferences.h>
#include <Adafruit_PWMServoDriver.h>
#include <Adafruit_BMP3XX.h>
#include <Adafruit_DRV2605.h>
#include <Adafruit_NeoPixel.h>
#include <SPI.h>
#include <INA228.h>

static TwoWire& busA = Wire;
static TwoWire& busB = Wire1;

static Adafruit_PWMServoDriver pca[2] = {
  Adafruit_PWMServoDriver(addr::PCA9685[0], busA), Adafruit_PWMServoDriver(addr::PCA9685[1], busA)};
static Adafruit_BMP3XX touch[N_ZONES];
static bool touch_ok[N_ZONES] = {};
static float touch_base_pa[N_ZONES] = {};
static Adafruit_DRV2605 haptic[N_ZONES];
static bool haptic_ok[N_ZONES] = {};
static Adafruit_NeoPixel nails(2, pin::NAIL_LED, NEO_GRB + NEO_KHZ800);
static INA228 ina(addr::INA228, &busB);
static SPIClass srSpi(FSPI);
static char missing[160] = "";
static SemaphoreHandle_t busALock;          // touch task + control loop share bus A
static volatile float touch_kpa_live[N_ZONES];
struct LockA { LockA() { xSemaphoreTake(busALock, portMAX_DELAY); } ~LockA() { xSemaphoreGive(busALock); } };

// ---------- small helpers ----------
static void muxSelect(uint8_t mux, int ch) {
  busA.beginTransmission(mux);
  busA.write(ch < 0 ? 0 : (1 << ch));
  busA.endTransmission();
}
static bool present(TwoWire& w, uint8_t a) { w.beginTransmission(a); return w.endTransmission() == 0; }
static void note(const char* what) {
  if (strlen(missing) + strlen(what) + 2 < sizeof(missing)) { strcat(missing, what); strcat(missing, " "); }
}

// ---------- ADS7830 (8-ch 8-bit, Adafruit #5836) ----------
// Command byte: SD=1 (single-ended) | channel bits C2 C1 C0 | PD1 PD0. Single-ended channel order
// in the datasheet is 0,2,4,6,1,3,5,7 for codes 0..7, hence the lookup. PD=01: internal reference
// off, ADC on, so the reference is VDD (3.3 V). Verify the PD bits against your board's REF wiring.
static float adsRead01(TwoWire& w, uint8_t a, uint8_t ch) {
  static const uint8_t code[8] = {0, 4, 1, 5, 2, 6, 3, 7};
  w.beginTransmission(a);
  w.write(0x80 | (code[ch & 7] << 4) | 0x04);
  if (w.endTransmission() != 0) return NAN;
  if (w.requestFrom((int)a, 1) != 1) return NAN;
  return w.read() / 255.0f;
}
static float thermistorC(float v01) {     // 10k NTC to GND, 10k pull-up to 3.3 V, beta 3950
  if (!(v01 > 0.001f && v01 < 0.999f)) return 200.0f;   // open/short reads as hot = safe
  float r = 10000.0f * v01 / (1.0f - v01);
  return 1.0f / (logf(r / 10000.0f) / 3950.0f + 1.0f / 298.15f) - 273.15f;
}

// ---------- init ----------
bool hal::begin() {
  pinMode(pin::PWM_OE, OUTPUT); digitalWrite(pin::PWM_OE, HIGH);     // muscles limp until ready
  pinMode(pin::V5_EN, OUTPUT); digitalWrite(pin::V5_EN, HIGH);
  pinMode(pin::PUMP_EN, OUTPUT); digitalWrite(pin::PUMP_EN, LOW);
  pinMode(pin::PANIC_BTN, INPUT_PULLUP);
  pinMode(pin::STATUS_LED, OUTPUT);
  ledcAttach(pin::FLASHLIGHT, 20000, 10);
  ledcAttach(pin::PELTIER, 20000, 10);
  ledcWrite(pin::FLASHLIGHT, 0); ledcWrite(pin::PELTIER, 0);
  delay(50);

  busALock = xSemaphoreCreateMutex();
  busA.begin(pin::SDA_A, pin::SCL_A, 400000);
  busB.begin(pin::SDA_B, pin::SCL_B, 400000);
  missing[0] = 0;
  bool critical_ok = true;

  // fiber shift-register chain: clear first, outputs disabled until the first write
  pinMode(pin::SR_LATCH, OUTPUT); pinMode(pin::SR_CLR, OUTPUT);
  digitalWrite(pin::SR_CLR, LOW); delayMicroseconds(10); digitalWrite(pin::SR_CLR, HIGH);
  ledcAttach(pin::SR_OE, 2000, 10);
  ledcWrite(pin::SR_OE, 1023);            // G is active LOW: 1023 = all fibers off
  srSpi.begin(pin::SR_CLK, -1, pin::SR_DATA, -1);

  for (int i = 0; i < 2; i++) {
    if (!present(busA, addr::PCA9685[i])) { note("PCA9685"); critical_ok = false; continue; }
    pca[i].begin();
    pca[i].setPWMFreq(1000);              // 1 kHz for the solenoids
    // turn off ALLCALL (0x70) so it can never collide with an I2C multiplexer
    busA.beginTransmission(addr::PCA9685[i]); busA.write(0x00); busA.write(0x20); busA.endTransmission();
    for (int c = 0; c < 16; c++) pca[i].setPin(c, 0);
  }
  for (int i = 0; i < 3; i++) {
    if (!present(busA, addr::ADC_HALL[i])) note("ADS7830-hall");
    if (!present(busB, addr::ADC_TEMP[i])) { note("ADS7830-temp"); critical_ok = false; }
  }
  for (int z = 0; z < N_ZONES; z++) {
    muxSelect(addr::MUX_TOUCH, z);
    touch_ok[z] = touch[z].begin_I2C(0x76, &busA);
    if (touch_ok[z]) {
      touch[z].setPressureOversampling(BMP3_NO_OVERSAMPLING);   // ~2 ms per reading, all 6 zones ~70 Hz
      touch[z].setTemperatureOversampling(BMP3_NO_OVERSAMPLING);
      touch[z].setIIRFilterCoeff(BMP3_IIR_FILTER_DISABLE);
      touch[z].setOutputDataRate(BMP3_ODR_200_HZ);
    } else note("BMP390");
  }
  muxSelect(addr::MUX_TOUCH, -1);
  for (int z = 0; z < N_ZONES; z++) {
    muxSelect(addr::MUX_BUZZ, z);
    haptic_ok[z] = haptic[z].begin(&busA);
    if (haptic_ok[z]) { haptic[z].useLRA(); haptic[z].selectLibrary(6); haptic[z].setMode(DRV2605_MODE_REALTIME); haptic[z].setRealtimeValue(0); }
    else note("DRV2605L");
  }
  muxSelect(addr::MUX_BUZZ, -1);
  if (ina.begin()) ina.setMaxCurrentShunt(10.0f, 0.015f);   // Adafruit INA228 board: 15 mOhm shunt
  else { note("INA228"); critical_ok = false; }
  nails.begin(); nails.clear(); nails.show();

  zeroTouchBaseline();
  return critical_ok;
}

const char* hal::missingDevices() { return missing; }

void hal::zeroTouchBaseline() {
  for (int z = 0; z < N_ZONES; z++) {
    if (!touch_ok[z]) continue;
    LockA l;
    muxSelect(addr::MUX_TOUCH, z);
    float sum = 0; int n = 0;
    for (int i = 0; i < 10; i++) if (touch[z].performReading()) { sum += touch[z].pressure; n++; }
    touch_base_pa[z] = n ? sum / n : 101325.0f;
  }
  muxSelect(addr::MUX_TOUCH, -1);
}

// ---------- reads ----------
// Touch sensors are read continuously by their own task (each reading blocks ~2 ms).
static void touchTask(void*) {
  for (;;) {
    for (int z = 0; z < N_ZONES; z++) {
      if (!touch_ok[z]) continue;
      LockA l;
      muxSelect(addr::MUX_TOUCH, z);
      if (touch[z].performReading()) touch_kpa_live[z] = fmaxf(0, (touch[z].pressure - touch_base_pa[z]) / 1000.0f);
      muxSelect(addr::MUX_TOUCH, -1);
    }
    vTaskDelay(1);
  }
}
void hal::startTouchTask() { xTaskCreatePinnedToCore(touchTask, "touch", 4096, nullptr, 2, nullptr, 0); }

void hal::readFast(Inputs& in) {
  for (int z = 0; z < N_ZONES; z++) in.touch_kpa[z] = touch_kpa_live[z];
  in.panic = digitalRead(pin::PANIC_BTN) == LOW;
  in.battery_a = ina.getCurrent();   // bus B: no lock needed
}

void hal::readSlow(Inputs& in) {
  for (int m = 0; m < N_MUSCLES; m++)
    in.wire_c[m] = thermistorC(adsRead01(busB, addr::ADC_TEMP[m / 8], m % 8));
  in.coolant_c = thermistorC(adsRead01(busB, addr::ADC_TEMP[2], 2));   // channel 18
  in.battery_c = thermistorC(adsRead01(busB, addr::ADC_TEMP[2], 3));   // channel 19
  in.peltier_c = thermistorC(adsRead01(busB, addr::ADC_TEMP[2], 4));   // channel 20 (Peltier hot side / flashlight)
  in.battery_v = ina.getBusVoltage();
}

void hal::readTendons(float pos01[N_MUSCLES]) {
  LockA l;
  for (int m = 0; m < N_MUSCLES; m++) pos01[m] = adsRead01(busA, addr::ADC_HALL[m / 8], m % 8);
}

// ---------- writes ----------
static uint16_t lastPwm[2][16];
static void setDuty(PwmCh c, float duty) {
  uint16_t v = (uint16_t)(fminf(fmaxf(duty, 0), 1) * 4095);
  if (lastPwm[c.board][c.ch] == v) return;            // skip redundant I2C writes
  lastPwm[c.board][c.ch] = v;
  pca[c.board].setPin(c.ch, v);
}

void hal::write(const Outputs& o) {
  static uint32_t pull_in_ms[N_MUSCLES] = {};
  LockA l;
  for (int m = 0; m < N_MUSCLES; m++) {
    // solenoid: full current to pull in, then PWM hold to limit coil heat
    float s = o.solenoid[m];
    if (s > 0 && pull_in_ms[m] == 0) pull_in_ms[m] = millis();
    if (s == 0) pull_in_ms[m] = 0;
    if (s > 0 && millis() - pull_in_ms[m] > limit::SOLENOID_PULLIN_MS) s = fmaxf(limit::SOLENOID_HOLD_DUTY, s * 0.6f);
    setDuty(solenoidCh(m), s);
  }
  digitalWrite(pin::PWM_OE, o.muscles_enabled ? LOW : HIGH);

  // fiber groups: 128 bits, last chip first (bit 127 shifts out first)
  uint8_t bytes[SR_BITS / 8] = {};
  if (o.muscles_enabled)
    for (int m = 0; m < N_MUSCLES; m++)
      for (int g = 0; g < N_GROUPS; g++)
        if (o.groups[m] & (1 << g)) { int b = groupBit(m, g); bytes[b / 8] |= 1 << (b % 8); }
  srSpi.beginTransaction(SPISettings(8000000, MSBFIRST, SPI_MODE0));
  for (int i = SR_BITS / 8 - 1; i >= 0; i--) srSpi.transfer(bytes[i]);
  srSpi.endTransaction();
  digitalWrite(pin::SR_LATCH, HIGH); delayMicroseconds(1); digitalWrite(pin::SR_LATCH, LOW);
  // G is active LOW: duty 1.0 -> ledc 0
  ledcWrite(pin::SR_OE, o.muscles_enabled ? (uint32_t)((1.0f - o.fiber_duty) * 1023) : 1023);

  nails.setPixelColor(0, o.nail_rgb[0][0], o.nail_rgb[0][1], o.nail_rgb[0][2]);
  nails.setPixelColor(1, o.nail_rgb[1][0], o.nail_rgb[1][1], o.nail_rgb[1][2]);
  nails.show();

  static uint8_t lastPattern = 0;
  for (int z = 0; z < N_ZONES; z++) {
    if (!haptic_ok[z]) continue;
    muxSelect(addr::MUX_BUZZ, z);
    if (o.buzz_pattern && o.buzz_pattern != lastPattern) {
      haptic[z].setMode(DRV2605_MODE_INTTRIG);
      haptic[z].setWaveform(0, o.buzz_pattern == 1 ? 10 : (o.buzz_pattern == 2 ? 1 : 47));  // double click / strong click / buzz
      haptic[z].setWaveform(1, 0);
      haptic[z].go();
    } else if (!o.buzz_pattern) {
      haptic[z].setMode(DRV2605_MODE_REALTIME);
      haptic[z].setRealtimeValue((uint8_t)(o.buzz[z] * 127));
    }
  }
  lastPattern = o.buzz_pattern;
  muxSelect(addr::MUX_BUZZ, -1);

  ledcWrite(pin::FLASHLIGHT, (uint32_t)(o.flashlight * 1023));
  ledcWrite(pin::PELTIER, (uint32_t)(o.peltier * 1023));
  digitalWrite(pin::PUMP_EN, o.pump ? HIGH : LOW);
}

void hal::allOff() {
  digitalWrite(pin::PWM_OE, HIGH);
  ledcWrite(pin::SR_OE, 1023);
  digitalWrite(pin::SR_CLR, LOW); delayMicroseconds(2); digitalWrite(pin::SR_CLR, HIGH);
  ledcWrite(pin::FLASHLIGHT, 0); ledcWrite(pin::PELTIER, 0);
  nails.clear(); nails.show();
}

// ================= EMG =================
static volatile float env[N_EMG];
static float cal_rest[N_EMG], cal_max[N_EMG];
static volatile int cal_phase = 0;        // 0 off, 1 rest, 2 max
static uint32_t cal_start;

static void emgTask(void*) {
  float mean[N_EMG], e[N_EMG];
  for (int i = 0; i < N_EMG; i++) { mean[i] = analogReadMilliVolts(pin::EMG[i]); e[i] = 0; }
  TickType_t last = xTaskGetTickCount();
  for (;;) {
    for (int i = 0; i < N_EMG; i++) {
      float v = analogReadMilliVolts(pin::EMG[i]);
      mean[i] += 0.002f * (v - mean[i]);            // remove DC offset (~0.3 Hz high-pass)
      e[i] += 0.02f * (fabsf(v - mean[i]) - e[i]);   // rectify + ~8 Hz envelope
      env[i] = e[i];
    }
    if (cal_phase) {
      uint32_t t = millis() - cal_start;
      for (int i = 0; i < N_EMG; i++) {
        if (cal_phase == 1) cal_rest[i] = fmaxf(cal_rest[i], e[i]);
        else cal_max[i] = fmaxf(cal_max[i], e[i]);
      }
      if (cal_phase == 1 && t > 3000) { cal_phase = 2; cal_start = millis(); }
      else if (cal_phase == 2 && t > 3000) {
        cal_phase = 0;
        Preferences p; p.begin("emg", false);
        p.putBytes("rest", cal_rest, sizeof(cal_rest)); p.putBytes("max", cal_max, sizeof(cal_max)); p.end();
      }
    }
    vTaskDelayUntil(&last, pdMS_TO_TICKS(1));   // 1 kHz (Arduino-ESP32 ticks at 1000 Hz)
  }
}

void emg::beginTask() {
  for (int i = 0; i < N_EMG; i++) { cal_rest[i] = 20; cal_max[i] = 400; }   // defaults until calibrated
  Preferences p; p.begin("emg", true);
  p.getBytes("rest", cal_rest, sizeof(cal_rest)); p.getBytes("max", cal_max, sizeof(cal_max)); p.end();
  for (int i = 0; i < N_EMG; i++) analogSetPinAttenuation(pin::EMG[i], ADC_11db);
  xTaskCreatePinnedToCore(emgTask, "emg", 4096, nullptr, 3, nullptr, 0);
}
void emg::envelopes(float o[N_EMG]) {
  for (int i = 0; i < N_EMG; i++) {
    float span = fmaxf(cal_max[i] - cal_rest[i], 10.0f);
    o[i] = cal_phase ? 0 : fminf(fmaxf((env[i] - cal_rest[i] * 1.2f) / span, 0), 1);  // dead-band just above rest
  }
}
void emg::startCalibration() {
  for (int i = 0; i < N_EMG; i++) { cal_rest[i] = 0; cal_max[i] = 0; }
  cal_start = millis(); cal_phase = 1;
}
bool emg::calibrating() { return cal_phase != 0; }
float emg::raw(int ch) { return env[ch]; }
