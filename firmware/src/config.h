// HAND-DEVICE firmware configuration: pins, addresses, muscles, limits.
// Matches electronics/README.md. Change hardware here, not in the code.
#pragma once
#include <stdint.h>

// ---------------- pins (ESP32-S3-DevKitC-1) ----------------
namespace pin {
constexpr int EMG[6]      = {1, 2, 4, 5, 6, 7};   // ADC1
constexpr int SDA_A = 8,  SCL_A = 9;              // I2C bus A
constexpr int SDA_B = 17, SCL_B = 18;             // I2C bus B
constexpr int PWM_OE      = 10;   // PCA9685 output enable, active LOW. HIGH = all muscles limp
constexpr int NAIL_LED    = 11;   // SK6805 chain via 74AHCT125
constexpr int FLASHLIGHT  = 12;   // PT4115 DIM
constexpr int PELTIER     = 13;   // DRV8871 IN1
constexpr int PUMP_EN     = 14;   // mp6-OEM enable
constexpr int V5_EN       = 15;   // 5 V buck enable
constexpr int STATUS_LED  = 16;
constexpr int PANIC_BTN   = 21;   // to GND
}

// ---------------- I2C addresses ----------------
namespace addr {
constexpr uint8_t PCA9685[5]  = {0x40, 0x41, 0x42, 0x43, 0x44};  // bus A
constexpr uint8_t ADC_HALL[3] = {0x10, 0x11, 0x12};              // ADS7128, bus A
constexpr uint8_t MUX_TOUCH   = 0x70;                            // bus A, BMP390 @0x76 on ch 0-7
constexpr uint8_t MUX_BUZZ    = 0x71;                            // bus A, DRV2605L @0x5A on ch 0-5
constexpr uint8_t ADC_TEMP[3] = {0x10, 0x11, 0x12};              // ADS7128, bus B
constexpr uint8_t INA226      = 0x45;                            // bus B
constexpr uint8_t TMP117[3]   = {0x48, 0x49, 0x4A};              // bus B: coolant, battery, peltier
}

// ---------------- muscles ----------------
constexpr int N_MUSCLES = 18;
constexpr int N_UNITS   = 3;            // nitinol motor units per muscle
constexpr int N_ZONES   = 6;            // touch zones / buzzers
constexpr int N_EMG     = 6;

enum Muscle : uint8_t {
  // thumb (on the swashplate; angle = attachment angle around the plate, degrees)
  FPL, EPL, EPB, APL_A, APL_B, APB, FPB_S, FPB_D, OP_ROLL, OP_PULL, ADP_O, ADP_T,
  // index
  FDP, FDS, EXT, LUM, DI1, PI1
};

enum class Finger : uint8_t { Thumb, Index };

struct MuscleDef {
  const char* name;
  Finger finger;
  float plate_angle_deg;   // where it pulls on its swashplate (thumb or index knuckle); <0 = passes through center
  int8_t roll;             // +1 / -1 / 0: which way its angled hole rolls the plate
  uint8_t antagonist;      // muscle that undoes this one
};

constexpr MuscleDef MUSCLES[N_MUSCLES] = {
  {"FPL",   Finger::Thumb, -1,    0, EPL},
  {"EPL",   Finger::Thumb, -1,    0, FPL},
  {"EPB",   Finger::Thumb, 90,   +1, FPB_S},
  {"APL-a", Finger::Thumb, 30,   -1, ADP_O},
  {"APL-b", Finger::Thumb, 60,   +1, ADP_T},
  {"APB",   Finger::Thumb, 0,    -1, ADP_O},
  {"FPB-s", Finger::Thumb, 270,  +1, EPB},
  {"FPB-d", Finger::Thumb, 240,  -1, EPB},
  {"OP-roll",Finger::Thumb, 300, +1, EPB},
  {"OP-pull",Finger::Thumb, 210, -1, APL_A},
  {"AdP-o", Finger::Thumb, 180,  +1, APL_A},
  {"AdP-t", Finger::Thumb, 150,  -1, APL_B},
  {"FDP",   Finger::Index, -1,    0, EXT},
  {"FDS",   Finger::Index, -1,    0, EXT},
  {"EXT",   Finger::Index, 90,    0, FDP},
  {"LUM",   Finger::Index, 270,   0, EXT},
  {"DI1",   Finger::Index, 0,     0, PI1},
  {"PI1",   Finger::Index, 180,   0, DI1},
};

// PWM map: solenoids 0-15 on PCA #0, 16-17 on PCA #4 ch 0-1.
// Nitinol unit k = muscle*3 + unit (0..53): PCA #1..#3 hold k 0..47, PCA #4 ch 2..7 hold k 48..53.
struct PwmCh { uint8_t board, ch; };
inline PwmCh solenoidCh(int m) { return m < 16 ? PwmCh{0, (uint8_t)m} : PwmCh{4, (uint8_t)(m - 16)}; }
inline PwmCh unitCh(int m, int u) {
  int k = m * N_UNITS + u;
  return k < 48 ? PwmCh{(uint8_t)(1 + k / 16), (uint8_t)(k % 16)} : PwmCh{4, (uint8_t)(2 + k - 48)};
}

// ---------------- limits (hard, the app cannot change these) ----------------
namespace limit {
constexpr float INDEX_SIDE_MAX_DEG   = 30.0f;  // index knuckle side swing, each way (physical stop too)
constexpr float INDEX_SIDE_BENT_DEG  = 5.0f;   // side swing allowed at full knuckle bend
constexpr float THUMB_TILT_MAX_DEG   = 35.0f;
constexpr float WIRE_CUTOFF_C        = 95.0f;  // nitinol bundle
constexpr float WIRE_RESUME_C        = 70.0f;
constexpr float COOLANT_CUTOFF_C     = 35.0f;
constexpr float BATTERY_CUTOFF_C     = 55.0f;
constexpr float FLASH_CUTOFF_C       = 60.0f;  // peltier/LED area sensor
constexpr float TOTAL_CURRENT_A      = 8.0f;
// unit 0-1: bundle of 5 x 0.05 mm fibers (~127 ohm each per 25 cm at 7.2 V = 57 mA) -> 0.29 A, cools ~0.25 s
// unit 2:   bundle of 4 x 0.10 mm wires  (~31 ohm each per 25 cm = 0.23 A)        -> 0.92 A, cools ~1 s
constexpr float UNIT_CURRENT_A[3]    = {0.29f, 0.29f, 0.92f};
constexpr float SOLENOID_CURRENT_A   = 0.9f;
constexpr float SOLENOID_HOLD_DUTY   = 0.30f;  // after pull-in
constexpr uint32_t SOLENOID_PULLIN_MS = 60;
constexpr uint32_t FIRM_STAGE_MAX_MS = 20000;  // nitinol can't hold longer than this continuously
constexpr float MAX_GRIP_KPA         = 60.0f;  // touch-sensor pressure ceiling (any zone)
constexpr float BATT_WARN_PCT = 20, BATT_GENTLE_PCT = 10, BATT_SHUTDOWN_PCT = 5;
constexpr uint32_t FLASH_FULL_MS     = 60000;  // then auto-dim
}

// ---------------- timing ----------------
constexpr uint32_t EMG_HZ     = 1000;
constexpr uint32_t CONTROL_HZ = 200;
constexpr uint32_t STATUS_HZ  = 5;      // BLE status notifications

// ---------------- BLE UUIDs (must match docs/site/app.html) ----------------
#define BLE_DEVICE_NAME   "HAND-DEVICE"
#define UUID_SERVICE      "7a1c0001-5e1d-4b8e-9c3a-2f6d8e4b1a00"
#define UUID_STATUS       "7a1c0002-5e1d-4b8e-9c3a-2f6d8e4b1a00"   // notify, JSON
#define UUID_SETTINGS     "7a1c0003-5e1d-4b8e-9c3a-2f6d8e4b1a00"   // read/write, JSON
#define UUID_COMMAND      "7a1c0004-5e1d-4b8e-9c3a-2f6d8e4b1a00"   // write, text
#define UUID_LOG          "7a1c0005-5e1d-4b8e-9c3a-2f6d8e4b1a00"   // read/notify, text
