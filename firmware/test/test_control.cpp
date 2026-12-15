// Host tests for the control logic. Build + run:
//   g++ -std=c++17 -Wall -Wextra -I../src ../src/control.cpp test_control.cpp -o t && ./t
#include <cassert>
#include <cmath>
#include <cstdio>
#include <cstring>
#include "control.h"

static int passed = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); return 1; } passed++; } while (0)

static Inputs idle() {
  Inputs in{};
  for (int m = 0; m < N_MUSCLES; m++) in.wire_c[m] = 30;
  in.coolant_c = 25; in.battery_c = 25; in.peltier_c = 25; in.battery_v = 7.8f;
  return in;
}

int main() {
  // --- index side swing: hard 30 deg straight, 5 deg fully bent
  CHECK(fabsf(Controller::indexSideLimit(0) - 30) < 1e-4);
  CHECK(fabsf(Controller::indexSideLimit(1) - 5) < 1e-4);
  CHECK(Controller::indexSideLimit(2) == 5);           // clamped

  Controller c;
  float e[N_EMG] = {0, 0, 1, 0, 0, 0};                 // strong thumb-out signal, no index extensor
  c.settings.sensitivity = 100;
  Posture p = c.postureFromEmg(e);
  CHECK(p.index_side_deg <= 30.0001f && p.index_side_deg >= -30.0001f);
  float e2[N_EMG] = {0, 0, 0, 0, 0, 1};
  p = c.postureFromEmg(e2);
  CHECK(fabsf(p.index_side_deg) <= 30.0001f);

  // --- staged recruitment: solenoid first, then fiber units, strength unit last
  float sol, unit[N_UNITS];
  Controller::stage(0.2f, false, sol, unit);
  CHECK(sol > 0.5f && unit[0] == 0 && unit[2] == 0);
  Controller::stage(0.6f, false, sol, unit);
  CHECK(sol == 1 && unit[0] > 0 && unit[2] == 0);
  Controller::stage(1.0f, false, sol, unit);
  CHECK(unit[0] == 1 && unit[1] == 1 && unit[2] == 1);
  Controller::stage(1.0f, true, sol, unit);             // gentle mode: solenoid only
  CHECK(sol == 1 && unit[0] == 0 && unit[1] == 0 && unit[2] == 0);

  // --- nail colours
  uint8_t rgb[3];
  Controller::pressureColor(0, rgb);   CHECK(rgb[0] == 0 && rgb[1] == 0 && rgb[2] == 0);
  Controller::pressureColor(0.2f, rgb); CHECK(rgb[2] > 100);          // bluish-green
  Controller::pressureColor(1, rgb);   CHECK(rgb[0] == 255 && rgb[1] < 60);

  // --- battery curve
  CHECK(Controller::batteryPct2S(8.4f) == 100);
  CHECK(Controller::batteryPct2S(6.0f) == 0);
  CHECK(Controller::batteryPct2S(7.6f) > 45 && Controller::batteryPct2S(7.6f) < 60);

  // --- wire overheat locks that muscle's nitinol, with hysteresis
  Controller c2; Outputs out;
  Inputs in = idle();
  in.emg[0] = 1.0f;                                     // hard grip request
  in.wire_c[FDP] = 96;
  c2.step(in, out);
  CHECK(c2.unitLocked(FDP));
  CHECK(out.unit[FDP][0] == 0 && out.unit[FDP][2] == 0);
  CHECK(c2.fault_flags & 0x01);
  in.wire_c[FDP] = 80; in.now_ms = 10; c2.step(in, out);
  CHECK(c2.unitLocked(FDP));                            // still locked above 70
  in.wire_c[FDP] = 65; in.now_ms = 20; c2.step(in, out);
  CHECK(!c2.unitLocked(FDP));

  // --- grip never exceeds the pressure ceiling
  Controller c3; c3.settings.max_grip = 50;             // 30 kPa ceiling
  in = idle(); in.emg[0] = 1.0f; in.touch_kpa[2] = 35;
  for (int i = 0; i < 50; i++) { in.now_ms = i * 5; c3.step(in, out); }
  CHECK(c3.gripEffort() <= 0.25f + 1e-4);

  // --- slip reflex triggers buzz pattern 1
  Controller c4;
  in = idle(); in.emg[0] = 0.8f; in.touch_kpa[2] = 20; in.now_ms = 0; c4.step(in, out);
  in.touch_kpa[2] = 12; in.now_ms = 5; c4.step(in, out);
  CHECK(out.buzz_pattern == 1);

  // --- panic: extensors open briefly, then everything limp
  Controller c5;
  in = idle(); in.panic = true; in.now_ms = 1000; c5.step(in, out);
  CHECK(out.solenoid[EXT] == 1 && out.muscles_enabled);
  in.now_ms = 1500; c5.step(in, out);
  CHECK(!out.muscles_enabled);

  // --- lifelike mode keeps all lights off
  Controller c6; c6.settings.nails = true; c6.settings.flashlight = true;   // lifelike still true
  in = idle(); in.touch_kpa[0] = 30; c6.step(in, out);
  CHECK(out.nail_rgb[0][0] == 0 && out.nail_rgb[0][1] == 0 && out.nail_rgb[0][2] == 0 && out.flashlight == 0);
  c6.settings.lifelike = false; c6.step(in, out);
  CHECK(out.nail_rgb[0][0] + out.nail_rgb[0][1] + out.nail_rgb[0][2] > 0 && out.flashlight == 1);
  in.now_ms = 70000; c6.step(in, out);
  CHECK(fabsf(out.flashlight - 0.4f) < 1e-4);           // auto-dim after 60 s

  // --- power governor caps total nitinol current
  Controller c7;
  in = idle(); in.emg[0] = 1; in.emg[2] = 1; in.emg[4] = 1; in.battery_a = 12;
  c7.step(in, out);
  CHECK(c7.fault_flags & 0x08);

  // --- low battery: shutdown at 5 %
  Controller c8; in = idle(); in.battery_v = 6.1f; c8.step(in, out);
  CHECK(!out.muscles_enabled);

  // --- firm-stage timeout hands over to the solenoid
  Controller c9; in = idle(); in.emg[0] = 1;
  in.touch_kpa[2] = 5;
  for (uint32_t t = 0; t <= 21000; t += 5) { in.now_ms = t + 1; c9.step(in, out); }
  CHECK(out.unit[FDP][0] == 0 && out.solenoid[FDP] == 1);

  // --- PWM channel map covers 72 unique channels
  bool used[5][16] = {};
  int n = 0;
  for (int m = 0; m < N_MUSCLES; m++) {
    PwmCh s = solenoidCh(m); CHECK(!used[s.board][s.ch]); used[s.board][s.ch] = true; n++;
    for (int u = 0; u < N_UNITS; u++) { PwmCh k = unitCh(m, u); CHECK(k.board < 5 && k.ch < 16); CHECK(!used[k.board][k.ch]); used[k.board][k.ch] = true; n++; }
  }
  CHECK(n == 72);

  printf("all %d checks passed\n", passed);
  return 0;
}
