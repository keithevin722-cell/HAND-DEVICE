// HAND-DEVICE main loop: 1 kHz EMG task (core 0), 200 Hz control loop (core 1), BLE at 5 Hz.
#include <Arduino.h>
#include <esp_task_wdt.h>
#include <WiFi.h>
#include <ArduinoOTA.h>
#include "config.h"
#include "control.h"
#include "hal.h"
#include "ble.h"

static Controller ctl;
static Inputs in{};
static Outputs out{};
static bool otaMode = false;

static void handleCommand(const char* cmd) {
  if (!strcmp(cmd, "cal")) { emg::startCalibration(); ble::log("EMG calibration: relax 3 s, then squeeze hard 3 s"); }
  else if (!strcmp(cmd, "zero")) { hal::zeroTouchBaseline(); ble::log("Touch sensors zeroed"); }
  else if (!strcmp(cmd, "panic")) { in.panic = true; ble::log("Release from app"); }
  else if (!strcmp(cmd, "resetstats")) { ctl.grip_count = 0; ctl.peak_kpa = 0; ble::log("Stats reset"); }
  else if (!strncmp(cmd, "ota:", 4)) {
    // ota:<ssid>:<password>  join Wi-Fi and accept a firmware upload (muscles stay off)
    char ssid[33] = "", pass[65] = "";
    sscanf(cmd + 4, "%32[^:]:%64s", ssid, pass);
    hal::allOff(); otaMode = true;
    WiFi.begin(ssid, pass);
    ArduinoOTA.setHostname("hand-device");
    ArduinoOTA.begin();
    ble::log("OTA mode: upload with  pio run -t upload --upload-port hand-device.local");
  } else ble::log("Unknown command");
}

void setup() {
  Serial.begin(115200);
  bool ok = hal::begin();
  ble::begin(ctl.settings);
  emg::beginTask();
  hal::startTouchTask();
  if (!ok) { ble::log("Missing devices, muscles disabled:"); ble::log(hal::missingDevices()); }
  else if (strlen(hal::missingDevices())) { ble::log("Not found (non-critical):"); ble::log(hal::missingDevices()); }
  esp_task_wdt_config_t wdt = {.timeout_ms = 300, .idle_core_mask = 0, .trigger_panic = true};
  esp_task_wdt_reconfigure(&wdt);
  esp_task_wdt_add(nullptr);       // if the loop hangs, reset (PWM_OE pull-up keeps muscles limp)
  if (!ok) { for (;;) { hal::allOff(); esp_task_wdt_reset(); delay(100); } }
}

void loop() {
  static uint32_t next = 0, tick = 0;
  uint32_t now = millis();
  if ((int32_t)(now - next) < 0) { delayMicroseconds(200); return; }
  next = now + 1000 / CONTROL_HZ;
  esp_task_wdt_reset();

  if (otaMode) { ArduinoOTA.handle(); return; }

  char cmd[48];
  if (ble::takeCommand(cmd, sizeof(cmd))) handleCommand(cmd);

  in.now_ms = now;
  hal::readFast(in);
  if (tick % (CONTROL_HZ / 20) == 0) hal::readSlow(in);
  emg::envelopes(in.emg);

  if (emg::calibrating()) { hal::allOff(); }
  else { ctl.step(in, out); hal::write(out); }
  in.panic = false;   // app panic is one-shot; the button is re-read every tick

  if (tick % (CONTROL_HZ / STATUS_HZ) == 0) {
    float raw[N_EMG]; for (int i = 0; i < N_EMG; i++) raw[i] = emg::raw(i);
    ble::publish(ctl, in, out, raw);
    digitalWrite(pin::STATUS_LED, ble::connected() ? HIGH : (tick / 100) % 2);
  }
  tick++;
}
