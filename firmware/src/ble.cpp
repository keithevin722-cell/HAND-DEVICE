// Bluetooth LE link to the companion app (docs/site/app.html). NimBLE-Arduino 1.4.x API.
// Status = JSON notify at 5 Hz; Settings = JSON read/write; Command = text write; Log = text notify.
#include "ble.h"
#include <Arduino.h>
#include <NimBLEDevice.h>
#include <ArduinoJson.h>
#include <Preferences.h>

static NimBLECharacteristic *chStatus, *chSettings, *chCommand, *chLog;
static Settings* settings = nullptr;
static volatile bool isConnected = false;
static char pendingCmd[48] = "";
static portMUX_TYPE cmdLock = portMUX_INITIALIZER_UNLOCKED;

static void settingsToJson(const Settings& s, String& out) {
  JsonDocument d;
  d["lifelike"] = s.lifelike; d["nails"] = s.nails; d["flash"] = s.flashlight;
  d["buzz"] = s.buzzers; d["buzzStr"] = s.buzz_strength; d["slip"] = s.slip_reflex;
  d["sens"] = s.sensitivity; d["maxGrip"] = s.max_grip; d["gentle"] = s.gentle; d["cool"] = s.cooling;
  serializeJson(d, out);
}

// Only fields that are present are changed; values are clamped to safe ranges here too.
static void applyJson(Settings& s, const std::string& txt) {
  JsonDocument d;
  if (deserializeJson(d, txt)) return;
  if (d["lifelike"].is<bool>()) s.lifelike = d["lifelike"];
  if (d["nails"].is<bool>()) s.nails = d["nails"];
  if (d["flash"].is<bool>()) s.flashlight = d["flash"];
  if (d["buzz"].is<bool>()) s.buzzers = d["buzz"];
  if (d["buzzStr"].is<int>()) s.buzz_strength = constrain((int)d["buzzStr"], 0, 100);
  if (d["slip"].is<bool>()) s.slip_reflex = d["slip"];
  if (d["sens"].is<int>()) s.sensitivity = constrain((int)d["sens"], 10, 100);
  if (d["maxGrip"].is<int>()) s.max_grip = constrain((int)d["maxGrip"], 10, 100);
  if (d["gentle"].is<bool>()) s.gentle = d["gentle"];
  if (d["cool"].is<int>()) s.cooling = constrain((int)d["cool"], 0, 2);
}

class ServerCB : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer*) override { isConnected = true; }
  void onDisconnect(NimBLEServer*) override { isConnected = false; NimBLEDevice::startAdvertising(); }
};
class SettingsCB : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic* c) override {
    applyJson(*settings, c->getValue());
    ble::saveSettings(*settings);
    String j; settingsToJson(*settings, j); c->setValue(j.c_str());
  }
};
class CommandCB : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic* c) override {
    std::string v = c->getValue();
    portENTER_CRITICAL(&cmdLock);
    strncpy(pendingCmd, v.c_str(), sizeof(pendingCmd) - 1);
    pendingCmd[sizeof(pendingCmd) - 1] = 0;
    portEXIT_CRITICAL(&cmdLock);
  }
};

void ble::saveSettings(const Settings& s) {
  Preferences p; p.begin("set", false); p.putBytes("s", &s, sizeof(s)); p.end();
}

void ble::begin(Settings& s) {
  settings = &s;
  Preferences p; p.begin("set", true);
  if (p.getBytesLength("s") == sizeof(Settings)) p.getBytes("s", &s, sizeof(s));
  p.end();

  NimBLEDevice::init(BLE_DEVICE_NAME);
  NimBLEDevice::setPower(ESP_PWR_LVL_P6);
  NimBLEDevice::setMTU(247);
  NimBLEServer* srv = NimBLEDevice::createServer();
  srv->setCallbacks(new ServerCB());
  NimBLEService* svc = srv->createService(UUID_SERVICE);
  chStatus = svc->createCharacteristic(UUID_STATUS, NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::NOTIFY);
  chSettings = svc->createCharacteristic(UUID_SETTINGS, NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::WRITE);
  chCommand = svc->createCharacteristic(UUID_COMMAND, NIMBLE_PROPERTY::WRITE);
  chLog = svc->createCharacteristic(UUID_LOG, NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::NOTIFY);
  chSettings->setCallbacks(new SettingsCB());
  chCommand->setCallbacks(new CommandCB());
  String j; settingsToJson(s, j); chSettings->setValue(j.c_str());
  chLog->setValue("boot");
  svc->start();
  NimBLEAdvertising* adv = NimBLEDevice::getAdvertising();
  adv->addServiceUUID(UUID_SERVICE);
  adv->setScanResponse(true);
  adv->start();
}

bool ble::connected() { return isConnected; }

bool ble::takeCommand(char* out, size_t len) {
  bool have = false;
  portENTER_CRITICAL(&cmdLock);
  if (pendingCmd[0]) { strncpy(out, pendingCmd, len - 1); out[len - 1] = 0; pendingCmd[0] = 0; have = true; }
  portEXIT_CRITICAL(&cmdLock);
  return have;
}

void ble::log(const char* line) {
  if (!chLog) return;
  chLog->setValue(line);
  if (isConnected) chLog->notify();
}

void ble::publish(const Controller& c, const Inputs& in, const Outputs& o, const float emg_raw[N_EMG]) {
  if (!isConnected) return;
  JsonDocument d;
  d["bat"] = (int)c.battery_pct;
  d["v"] = serialized(String(in.battery_v, 2));
  d["a"] = serialized(String(in.battery_a, 2));
  float hottest = 0; for (int m = 0; m < N_MUSCLES; m++) hottest = fmaxf(hottest, in.wire_c[m]);
  d["tw"] = serialized(String(hottest, 1));
  d["tc"] = serialized(String(in.coolant_c, 1));
  d["tb"] = serialized(String(in.battery_c, 1));
  d["grips"] = c.grip_count;
  d["peak"] = serialized(String(c.peak_kpa, 1));
  d["fault"] = c.fault_flags;
  d["pump"] = o.pump;
  d["pelt"] = (int)(o.peltier * 100);
  int fib = 0; for (int m = 0; m < N_MUSCLES; m++) fib += o.fibers[m];
  d["fib"] = fib;                    // fibers working right now (of 414)
  JsonArray z = d["z"].to<JsonArray>();
  for (int i = 0; i < N_ZONES; i++) z.add((int)fminf(100, in.touch_kpa[i] / limit::MAX_GRIP_KPA * 100));
  JsonArray e = d["emg"].to<JsonArray>();
  for (int i = 0; i < N_EMG; i++) e.add((int)emg_raw[i]);
  d["up"] = millis() / 1000;
  String s; serializeJson(d, s);
  chStatus->setValue(s.c_str());
  chStatus->notify();
}
