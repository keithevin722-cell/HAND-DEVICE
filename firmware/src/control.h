// Hardware-independent control logic. Compiles on the ESP32 and on a PC (for tests).
#pragma once
#include <stdint.h>
#include "config.h"

struct Settings {          // changeable from the app (within hard limits)
  bool lifelike = true;    // true = all lights off
  bool nails = false;
  bool flashlight = false;
  bool buzzers = true;
  uint8_t buzz_strength = 70;   // %
  bool slip_reflex = true;
  uint8_t sensitivity = 60;     // % : how much EMG = how much movement / force
  uint8_t max_grip = 80;        // % of limit::MAX_GRIP_KPA
  bool gentle = false;          // solenoid stage only
  uint8_t cooling = 1;          // 0 quiet, 1 auto, 2 max
};

struct Inputs {             // one control tick of sensor data
  float emg[N_EMG];         // normalized envelopes 0..1 (after calibration)
  float touch_kpa[N_ZONES]; // pressure above baseline
  float wire_c[N_MUSCLES];  // nitinol bundle temps
  float coolant_c = 25, battery_c = 25, peltier_c = 25;
  float battery_v = 7.6f, battery_a = 0;
  bool panic = false;
  uint32_t now_ms = 0;
};

struct Outputs {
  float solenoid[N_MUSCLES];          // duty 0..1
  uint8_t fibers[N_MUSCLES];          // how many of the 23 fibers are recruited
  uint8_t groups[N_MUSCLES];          // which of the 7 fiber groups are on (bit g = group g)
  float fiber_duty = 1.0f;            // global shift-register OE duty (hold power)
  bool  muscles_enabled = true;       // drives PCA9685 OE
  uint8_t nail_rgb[2][3];             // thumb, index
  float buzz[N_ZONES];                // 0..1 intensity
  uint8_t buzz_pattern = 0;           // 0 none, 1 slip, 2 locked, 3 warning
  float flashlight = 0;               // duty
  float peltier = 0;                  // duty
  bool pump = false;
};

// Posture targets (from EMG): degrees / 0..1
struct Posture {
  float thumb_tilt_x = 0, thumb_tilt_y = 0;   // swashplate tilt components
  float thumb_roll = 0;                       // -1..1
  float thumb_tip = 0;                        // 0..1 curl
  float index_knuckle = 0;                    // 0..1 bend
  float index_side_deg = 0;                   // + toward thumb
  float index_curl = 0;                       // 0..1 middle + tip joints
  float grip = 0;                             // 0..1 grip force request
};

class Controller {
 public:
  Settings settings;
  // stats for the app
  uint32_t grip_count = 0;
  float peak_kpa = 0;
  uint8_t fault_flags = 0;   // bit0 wire overheat, bit1 coolant, bit2 battery temp, bit3 current, bit4 low batt
  float battery_pct = 100;

  void step(const Inputs& in, Outputs& out);

  // exposed for tests
  static float indexSideLimit(float knuckle_bend01);
  static void stage(float effort, bool gentle, float& solenoid, uint8_t& fibers);
  static uint8_t groupMask(int fibers, uint32_t now_ms, int muscle);
  static void pressureColor(float frac, uint8_t rgb[3]);
  static float batteryPct2S(float volts);
  Posture postureFromEmg(const float emg[N_EMG]) const;
  void allocate(const Posture& p, float effort[N_MUSCLES]) const;
  float gripEffort() const { return grip_effort_; }
  bool fibersLocked(int m) const { return wire_lock_[m]; }

 private:
  float grip_effort_ = 0, grip_i_ = 0;
  float last_max_kpa_ = 0;
  bool in_contact_ = false;
  uint32_t slip_until_ms_ = 0;
  bool wire_lock_[N_MUSCLES] = {};
  uint32_t firm_since_ms_[N_MUSCLES] = {};
  uint8_t last_fibers_[N_MUSCLES] = {};
  uint32_t flash_on_ms_ = 0;
  bool flash_was_on_ = false;
  uint32_t panic_until_ms_ = 0;
};
