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

  // --- staged recruitment: solenoid first, then fibers one by one up to 23
  float sol; uint8_t fib;
  Controller::stage(0.2f, false, sol, fib);
  CHECK(sol > 0.5f && fib == 0);
  Controller::stage(0.5f, false, sol, fib);
  CHECK(sol == 1 && fib > 0 && fib < 23);
  Controller::stage(1.0f, false, sol, fib);
  CHECK(fib == 23);
  Controller::stage(1.0f, true, sol, fib);              // gentle mode: solenoid only
  CHECK(sol == 1 && fib == 0);
  // recruitment is monotonic: more effort never means fewer fibers
  { uint8_t prev = 0; for (int i = 0; i <= 100; i++) { Controller::stage(i / 100.0f, false, sol, fib); CHECK(fib >= prev); prev = fib; } }

  // --- group masks add up to exactly the requested fibers, for every count and time
  for (int n = 0; n <= 23; n++)
    for (uint32_t t = 0; t < 9000; t += 700)
      for (int m = 0; m < N_MUSCLES; m += 5) {
        uint8_t mask = Controller::groupMask(n, t, m);
        int sum = 0; for (int g = 0; g < N_GROUPS; g++) if (mask & (1 << g)) sum += GROUP_FIBERS[g];
        CHECK(sum == n);
      }
  // rotation: with 8 fibers (two 4-groups), the working groups change over time
  CHECK(Controller::groupMask(8, 0, 0) != Controller::groupMask(8, ROTATE_MS, 0));
  // full recruitment uses every group
  CHECK(Controller::groupMask(23, 0, 0) == 0x7F);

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
  CHECK(c2.fibersLocked(FDP));
  CHECK(out.fibers[FDP] == 0 && out.groups[FDP] == 0);
  CHECK(c2.fault_flags & 0x01);
  in.wire_c[FDP] = 80; in.now_ms = 10; c2.step(in, out);
  CHECK(c2.fibersLocked(FDP));                          // still locked above 70
  in.wire_c[FDP] = 65; in.now_ms = 20; c2.step(in, out);
  CHECK(!c2.fibersLocked(FDP));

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
  for (uint32_t t = 0; t <= 46000; t += 5) { in.now_ms = t + 1; c9.step(in, out); }
  CHECK(out.fibers[FDP] == 0 && out.solenoid[FDP] == 1);

  // --- solenoid PWM map: 18 unique channels on 2 boards; fiber bits fit the 128-bit chain
  bool used[2][16] = {};
  for (int m = 0; m < N_MUSCLES; m++) { PwmCh s = solenoidCh(m); CHECK(s.board < 2 && s.ch < 16); CHECK(!used[s.board][s.ch]); used[s.board][s.ch] = true; }
  CHECK(groupBit(N_MUSCLES - 1, N_GROUPS - 1) < SR_BITS);
  { int sum = 0; for (int g = 0; g < N_GROUPS; g++) sum += GROUP_FIBERS[g]; CHECK(sum == FIBERS_PER_MUSCLE); }
  // TPIC6A595 channel limit: biggest group (4 fibers) stays under 350 mA
  CHECK(4 * limit::FIBER_CURRENT_A < 0.35f);

  // --- hold duty drops once fibers stop changing
  Controller c10; in = idle(); in.emg[0] = 0.9f; in.touch_kpa[2] = 5;
  in.now_ms = 1; c10.step(in, out); CHECK(out.fiber_duty == 1.0f);
  in.now_ms = 6; c10.step(in, out); in.now_ms = 11; c10.step(in, out);
  CHECK(out.fiber_duty < 1.0f);

  printf("all %d checks passed\n", passed);
  return 0;
}
