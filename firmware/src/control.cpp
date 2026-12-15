// Hardware-independent control logic (see control.h). No Arduino calls in here.
#include "control.h"
#include <math.h>
#include <string.h>

static inline float clampf(float v, float lo, float hi) { return v < lo ? lo : (v > hi ? hi : v); }
static const float DEG = 3.14159265f / 180.0f;

// Side swing allowed at the index knuckle: 30 deg when straight, narrowing to 5 deg at full bend.
float Controller::indexSideLimit(float bend01) {
  bend01 = clampf(bend01, 0, 1);
  return limit::INDEX_SIDE_MAX_DEG + (limit::INDEX_SIDE_BENT_DEG - limit::INDEX_SIDE_MAX_DEG) * bend01;
}

// Two-stage recruitment: 0..0.35 effort = solenoid only (soft). Above that, nitinol fibers
// are recruited one by one, up to all 23, like motor units in real muscle.
void Controller::stage(float effort, bool gentle, float& solenoid, uint8_t& fibers) {
  effort = clampf(effort, 0, 1);
  const float SOFT = 0.35f;
  solenoid = clampf(effort / SOFT, 0, 1);
  fibers = 0;
  if (gentle || effort <= SOFT) return;
  float firm = (effort - SOFT) / (1 - SOFT);
  fibers = (uint8_t)lroundf(firm * FIBERS_PER_MUSCLE);
  if (fibers > FIBERS_PER_MUSCLE) fibers = FIBERS_PER_MUSCLE;
}

// Pick fiber groups that add up to exactly `fibers`: the 1- and 2-fiber groups give the
// remainder, and k of the five 4-fiber groups are chosen by a rotating window so each
// group rests in turn. Muscles are offset so they don't all swap at once.
uint8_t Controller::groupMask(int fibers, uint32_t now_ms, int m) {
  if (fibers <= 0) return 0;
  if (fibers > FIBERS_PER_MUSCLE) fibers = FIBERS_PER_MUSCLE;
  int k = fibers / 4, r = fibers % 4;
  if (k > 5) k = 5;
  uint8_t mask = 0;
  if (r & 1) mask |= 1 << 0;
  if (r & 2) mask |= 1 << 1;
  int start = (int)((now_ms / ROTATE_MS + (uint32_t)m) % 5);
  for (int i = 0; i < k; i++) mask |= 1 << (2 + (start + i) % 5);
  return mask;
}

// Nail colour by pressure fraction: off -> blue -> green -> yellow -> red.
void Controller::pressureColor(float f, uint8_t rgb[3]) {
  f = clampf(f, 0, 1);
  struct C { float at; uint8_t r, g, b; };
  static const C stops[] = {{0.00f, 0, 0, 0}, {0.05f, 0, 40, 255}, {0.35f, 0, 220, 90},
                            {0.65f, 255, 210, 0}, {1.00f, 255, 30, 20}};
  for (int i = 1; i < 5; i++) {
    if (f <= stops[i].at) {
      float t = (f - stops[i - 1].at) / (stops[i].at - stops[i - 1].at);
      rgb[0] = (uint8_t)(stops[i - 1].r + t * (stops[i].r - stops[i - 1].r));
      rgb[1] = (uint8_t)(stops[i - 1].g + t * (stops[i].g - stops[i - 1].g));
      rgb[2] = (uint8_t)(stops[i - 1].b + t * (stops[i].b - stops[i - 1].b));
      return;
    }
  }
  rgb[0] = 255; rgb[1] = 30; rgb[2] = 20;
}

// 2S Li-ion resting-voltage curve (per pack), rough but good enough with the INA228 current trend.
float Controller::batteryPct2S(float v) {
  static const float V[] = {6.0f, 6.6f, 7.0f, 7.3f, 7.5f, 7.7f, 7.9f, 8.1f, 8.4f};
  static const float P[] = {0, 5, 15, 30, 45, 60, 75, 90, 100};
  if (v <= V[0]) return 0;
  for (int i = 1; i < 9; i++)
    if (v <= V[i]) return P[i - 1] + (v - V[i - 1]) / (V[i] - V[i - 1]) * (P[i] - P[i - 1]);
  return 100;
}

// EMG channel roles (electrode placement in docs/electronics):
// 0 finger flexors (grip)   1 finger extensors (open)   2 thumb abductor (APL, out)
// 3 thumb extensors (EPL/EPB, back)   4 thumb flexor (FPL, tip curl)   5 index extensor (EIP)
Posture Controller::postureFromEmg(const float e[N_EMG]) const {
  Posture p;
  float k = 0.5f + settings.sensitivity / 100.0f;      // 0.5 .. 1.5
  float flex = clampf(e[0] * k, 0, 1), open = clampf(e[1] * k, 0, 1);
  float t_out = clampf(e[2] * k, 0, 1), t_back = clampf(e[3] * k, 0, 1);
  float t_tip = clampf(e[4] * k, 0, 1), i_ext = clampf(e[5] * k, 0, 1);

  float close = clampf(flex - 0.6f * open, 0, 1);
  // thumb: out/back vs across into opposition
  p.thumb_tilt_x = limit::THUMB_TILT_MAX_DEG * clampf(t_out - 0.5f * close, -1, 1);
  p.thumb_tilt_y = limit::THUMB_TILT_MAX_DEG * clampf(close - t_back, -1, 1);
  p.thumb_roll = clampf(close - 0.5f * t_back, -1, 1);           // roll pad toward fingers when closing
  p.thumb_tip = clampf(t_tip + 0.5f * close, 0, 1);
  // index
  p.index_knuckle = clampf(close - i_ext, 0, 1);
  p.index_curl = clampf(close * 1.1f - open, 0, 1);
  // side swing: thumb abductor + index extensor co-activation pulls toward thumb, extensors alone away
  float side = 25.0f * clampf((t_out - i_ext) * 0.8f, -1, 1);
  float lim = indexSideLimit(p.index_knuckle);
  p.index_side_deg = clampf(side, -lim, lim);
  p.grip = clampf(flex - 0.3f * open, 0, 1);
  return p;
}

// Turn a posture into an effort per muscle. Swashplate muscles share the tilt by
// their attachment angle (each pulls when the tilt points toward it). Every muscle
// keeps a small baseline tension so no tendon goes slack.
void Controller::allocate(const Posture& p, float eff[N_MUSCLES]) const {
  const float BASE = 0.04f;
  float tx = p.thumb_tilt_x / limit::THUMB_TILT_MAX_DEG, ty = p.thumb_tilt_y / limit::THUMB_TILT_MAX_DEG;
  float side = p.index_side_deg / limit::INDEX_SIDE_MAX_DEG;            // -1..1
  for (int m = 0; m < N_MUSCLES; m++) {
    const MuscleDef& d = MUSCLES[m];
    float e = BASE;
    if (d.finger == Finger::Thumb && d.plate_angle_deg >= 0) {
      float a = d.plate_angle_deg * DEG;
      e += 0.8f * fmaxf(0, tx * cosf(a) + ty * sinf(a));
      e += 0.35f * fmaxf(0, p.thumb_roll * d.roll);
    }
    switch (m) {
      case FPL: e += p.thumb_tip; break;
      case EPL: e += 0.8f * (1 - p.thumb_tip) * (p.thumb_tilt_y < 0 ? 1 : 0.3f); break;
      case FDP: e += p.index_curl; break;
      case FDS: e += 0.7f * p.index_curl; break;
      case EXT: e += 0.8f * (1 - p.index_curl) * (1 - p.index_knuckle); break;
      case LUM: e += p.index_knuckle; break;
      case DI1: e += fmaxf(0, side); break;
      case PI1: e += fmaxf(0, -side); break;
      default: break;
    }
    eff[m] = clampf(e, 0, 1);
  }
}

void Controller::step(const Inputs& in, Outputs& out) {
  out = Outputs{};
  out.muscles_enabled = true;
  fault_flags = 0;
  battery_pct = batteryPct2S(in.battery_v);

  // ---------- panic: controlled release (extensors open briefly, then everything limp)
  if (in.panic && panic_until_ms_ == 0) panic_until_ms_ = in.now_ms + 400;
  if (panic_until_ms_) {
    if (in.now_ms < panic_until_ms_) {
      out.solenoid[EXT] = 1; out.solenoid[EPL] = 1; out.solenoid[EPB] = 1;
      return;
    }
    if (!in.panic) panic_until_ms_ = 0;
    out.muscles_enabled = false;
    return;
  }

  // ---------- battery / temperature hard stops
  if (in.battery_c >= limit::BATTERY_CUTOFF_C || battery_pct <= limit::BATT_SHUTDOWN_PCT) {
    fault_flags |= (in.battery_c >= limit::BATTERY_CUTOFF_C) ? 0x04 : 0x10;
    out.muscles_enabled = false;
    return;
  }
  bool gentle = settings.gentle || battery_pct <= limit::BATT_GENTLE_PCT;
  if (battery_pct <= limit::BATT_WARN_PCT) fault_flags |= 0x10;
  if (in.coolant_c >= limit::COOLANT_CUTOFF_C) { fault_flags |= 0x02; gentle = true; }

  // ---------- intent
  Posture p = postureFromEmg(in.emg);

  // ---------- touch + force loop
  float max_kpa = 0;
  for (int z = 0; z < N_ZONES; z++) max_kpa = fmaxf(max_kpa, in.touch_kpa[z]);
  float grip_ceiling = limit::MAX_GRIP_KPA * clampf(settings.max_grip / 100.0f, 0.1f, 1.0f);
  bool contact = max_kpa > 1.5f;
  if (contact && !in_contact_) grip_count++;
  in_contact_ = contact;
  if (max_kpa > peak_kpa) peak_kpa = max_kpa;

  const float dt = 1.0f / CONTROL_HZ;
  if (contact) {
    float target = p.grip * grip_ceiling;
    float err = (target - max_kpa) / limit::MAX_GRIP_KPA;
    grip_i_ = clampf(grip_i_ + err * 2.0f * dt, 0, 1);
    grip_effort_ = clampf(0.6f * p.grip + 0.8f * err + grip_i_, 0, 1);
    if (max_kpa >= grip_ceiling) grip_effort_ = fminf(grip_effort_, 0.25f);   // never squeeze past the ceiling
    // slip reflex: pressure falling fast while he still wants to hold
    if (settings.slip_reflex && p.grip > 0.2f && last_max_kpa_ - max_kpa > 4.0f) {
      grip_i_ = clampf(grip_i_ + 0.15f, 0, 1);
      slip_until_ms_ = in.now_ms + 250;
    }
  } else {
    grip_i_ *= 0.9f;
    grip_effort_ = p.grip * 0.5f;
  }
  last_max_kpa_ = max_kpa;

  // ---------- muscles
  float eff[N_MUSCLES];
  allocate(p, eff);
  // grip force goes to the closing muscles
  const uint8_t closers[] = {FPL, OP_ROLL, OP_PULL, FPB_S, FPB_D, ADP_O, FDP, FDS, LUM};
  for (uint8_t m : closers) eff[m] = clampf(eff[m] + grip_effort_ * 0.6f, 0, 1);

  float total_fibers = 0, total_sol_a = 0;
  bool moving = false;
  for (int m = 0; m < N_MUSCLES; m++) {
    // per-bundle temperature lock with hysteresis
    if (in.wire_c[m] >= limit::WIRE_CUTOFF_C) wire_lock_[m] = true;
    else if (in.wire_c[m] <= limit::WIRE_RESUME_C) wire_lock_[m] = false;
    if (wire_lock_[m]) fault_flags |= 0x01;

    stage(eff[m], gentle || wire_lock_[m], out.solenoid[m], out.fibers[m]);

    // firm-stage timeout: fibers can't hold forever, the solenoid takes over
    bool firm = out.fibers[m] > 0;
    if (firm && firm_since_ms_[m] == 0) firm_since_ms_[m] = in.now_ms ? in.now_ms : 1;
    if (!firm) firm_since_ms_[m] = 0;
    if (firm && in.now_ms - firm_since_ms_[m] > limit::FIRM_STAGE_MAX_MS) {
      out.fibers[m] = 0;
      out.solenoid[m] = 1;
    }
    if (out.fibers[m] != last_fibers_[m]) moving = true;
    last_fibers_[m] = out.fibers[m];
    total_fibers += out.fibers[m];
    total_sol_a += out.solenoid[m] * limit::SOLENOID_CURRENT_A;
  }
  // full heating power while fibers are changing, reduced power once they hold
  out.fiber_duty = moving ? 1.0f : limit::FIBER_HOLD_DUTY;

  // ---------- power governor: shed fibers if over the total-current cap
  float est = total_sol_a + total_fibers * limit::FIBER_CURRENT_A * out.fiber_duty;
  float measured = in.battery_a > 0 ? in.battery_a : est;
  if (measured > limit::TOTAL_CURRENT_A) {
    fault_flags |= 0x08;
    float s = limit::TOTAL_CURRENT_A / measured;
    for (int m = 0; m < N_MUSCLES; m++) out.fibers[m] = (uint8_t)(out.fibers[m] * s);
  }
  for (int m = 0; m < N_MUSCLES; m++) out.groups[m] = groupMask(out.fibers[m], in.now_ms, m);

  // ---------- nail lights (off in lifelike mode)
  if (!settings.lifelike && settings.nails) {
    float thumb = fmaxf(in.touch_kpa[0], in.touch_kpa[1]) / grip_ceiling;
    float index = fmaxf(in.touch_kpa[2], fmaxf(in.touch_kpa[3], in.touch_kpa[4])) / grip_ceiling;
    pressureColor(thumb, out.nail_rgb[0]);
    pressureColor(index, out.nail_rgb[1]);
    if (fault_flags & 0x01) { for (int i = 0; i < 2; i++) { out.nail_rgb[i][0] = 255; out.nail_rgb[i][1] = 0; out.nail_rgb[i][2] = 0; } }
  }

  // ---------- forearm buzzers
  if (settings.buzzers) {
    float s = settings.buzz_strength / 100.0f;
    for (int z = 0; z < N_ZONES; z++) out.buzz[z] = clampf(in.touch_kpa[z] / grip_ceiling, 0, 1) * s;
    if (in.now_ms < slip_until_ms_) out.buzz_pattern = 1;
    else if (fault_flags & 0x1B) out.buzz_pattern = 3;
  }

  // ---------- flashlight: full for 60 s, then 40 %, off if too hot
  bool flash = settings.flashlight && !settings.lifelike;
  if (flash && !flash_was_on_) flash_on_ms_ = in.now_ms;
  flash_was_on_ = flash;
  if (flash && in.peltier_c < limit::FLASH_CUTOFF_C)
    out.flashlight = (in.now_ms - flash_on_ms_ < limit::FLASH_FULL_MS) ? 1.0f : 0.4f;

  // ---------- cooling
  float hottest = 0;
  bool firm_any = false;
  for (int m = 0; m < N_MUSCLES; m++) { hottest = fmaxf(hottest, in.wire_c[m]); if (out.fibers[m] > 0) firm_any = true; }
  out.pump = settings.cooling == 2 || firm_any || hottest > 45;
  if (settings.cooling != 0 && (in.coolant_c > 28 || hottest > 70))
    out.peltier = settings.cooling == 2 ? 1.0f : clampf((in.coolant_c - 26) / 6, 0.3f, 1.0f);
}
