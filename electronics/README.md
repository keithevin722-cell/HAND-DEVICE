# Electronics

Everything that powers, senses and drives the hand. Full parts list: [bom.csv](bom.csv) (about **$1,950** estimated, premium parts). Wiring diagram: [wiring.svg](wiring.svg).

## System at a glance

```
 6 dry EMG sensors ──► ESP32-S3 ◄──► phone app (Bluetooth LE)
 (forearm muscles)       │
          I2C bus A ─────┼── 5× PCA9685 (80 PWM) ──► 9× MOSFET boards ──► 18 solenoids + 54 nitinol motor units
                         ├── 3× ADS7128 ──► 18 Hall sensors (tendon positions)
                         ├── TCA9548A 0x70 ──► 8× BMP390 touch sensors (in the fingers)
                         └── TCA9548A 0x71 ──► 6× DRV2605L ──► 6 LRA buzzers (forearm)
          I2C bus B ─────┼── 3× ADS7128 ──► 18 thermistors (nitinol bundles)
                         ├── INA226 ──► battery current / voltage
                         └── 3× TMP117 ──► coolant, battery, Peltier hot side
          GPIO ──────────┼── nail LEDs (SK6805 ×2), flashlight (PWM), Peltier (PWM), pump enable
          Power ─────────┴── 2S2P 21700 pack (7.2 V 9 Ah) ─ BMS ─ fuse ─ switch ─ 5 V buck
```

## Muscles and channels

Each **muscle** = 1 solenoid (soft stage) + 3 nitinol motor units (firm stage), joined in parallel on one tendon. **Units 1–2 are bundles of 0.05 mm nitinol fiber** (5 fibers each: fast, about 0.25 s release) and **unit 3 is 0.10 mm wire** (4 wires: strength). Push-pull: every motion has an antagonist muscle.

| # | Muscle | Finger | Job |
|---|---|---|---|
| 1 | FPL | Thumb | Curls the thumb tip |
| 2 | EPL | Thumb | Pulls the thumb back, straightens the tip |
| 3 | EPB | Thumb | Straightens the base |
| 4 | APL-a | Thumb | Swings out (slip 1) |
| 5 | APL-b | Thumb | Swings out (slip 2) |
| 6 | APB | Thumb | Lifts away from the palm |
| 7 | FPB-s | Thumb | Bends the base across (superficial) |
| 8 | FPB-d | Thumb | Bends the base across (deep) |
| 9 | OP-roll | Thumb | Rolls the pad toward the fingers |
| 10 | OP-pull | Thumb | Pulls across into opposition |
| 11 | AdP-o | Thumb | Pulls in against the palm (oblique) |
| 12 | AdP-t | Thumb | Pulls in against the palm (transverse) |
| 13 | FDP | Index | Curls all three joints |
| 14 | FDS | Index | Curls the middle joint |
| 15 | EXT | Index | Straightens the finger |
| 16 | LUM | Index | Bends the knuckle, straightens the tip |
| 17 | DI1 | Index | Swings the finger toward the thumb (first dorsal interosseous) |
| 18 | PI1 | Index | Swings the finger toward the middle finger (palmar interosseous) |

**The index knuckle is a mini swashplate** on a 3/16" steel ball. EXT, LUM, DI1 and PI1 attach around it, so the finger bends at the knuckle **and swings side to side** like a real MCP joint. Side swing is **capped at 30° each way**, with a physical stop on the index base plus the same limit in firmware, narrowing to about 5° at full bend (real collateral ligaments tighten the same way).

**PWM channels (72 used of 80):** PCA9685 #0 (0x40) ch 0–15 = solenoids 1–16, #4 (0x44) ch 0–1 = solenoids 17–18 · nitinol unit *k* = muscle×3 + unit (0–53) → board `1 + k/16` (0x41–0x44), channel `k%16`, with board #4 starting its nitinol units at ch 2.

## Pin map (ESP32-S3-DevKitC-1)

| GPIO | Use |
|---|---|
| 1, 2, 4, 5, 6, 7 | EMG 1–6 (ADC1, analog in) |
| 8 / 9 | I2C bus A SDA / SCL (400 kHz) |
| 17 / 18 | I2C bus B SDA / SCL (400 kHz) |
| 10 | PCA9685 output enable (active low): hard kill for all muscles |
| 11 | Nail LED data → 74AHCT125 → SK6805 chain |
| 12 | Flashlight PWM → PT4115 DIM |
| 13 | Peltier PWM → DRV8871 IN1 |
| 14 | Pump enable → mp6-OEM |
| 15 | 5 V rail enable (buck EN) |
| 16 | Status LED |
| 21 | Panic button (to GND, internal pull-up): instant release of all muscles |
| 0 | Boot button (factory: hold 5 s = reset settings) |

## I2C address map

| Bus | Address | Device |
|---|---|---|
| A | 0x40–0x44 | PCA9685 ×5 |
| A | 0x10–0x12 | ADS7128 ×3 (Hall positions 1–18) |
| A | 0x70 | TCA9548A → BMP390 touch sensors on channels 0–7 (each 0x76) |
| A | 0x71 | TCA9548A → DRV2605L buzzers on channels 0–5 (each 0x5A) |
| B | 0x10–0x12 | ADS7128 ×3 (thermistors 1–18) |
| B | 0x45 | INA226 |
| B | 0x48–0x4A | TMP117 ×3 |

## Touch zones and buzzers

| Zone | Touch sensor (mux 0x70 ch) | Buzzer (mux 0x71 ch) | Nail LED |
|---|---|---|---|
| Thumb tip | 0 | 0 | LED 0 |
| Thumb pad | 1 | 1 | |
| Index tip | 2 | 2 | LED 1 |
| Index middle pad | 3 | 3 | |
| Index base pad | 4 | 4 | |
| Palm edge | 5 | 5 | |
| Spare | 6, 7 | | |

## Power budget

Pack: 2S2P Molicel P45B, 7.2 V nominal, 9 Ah, **≈65 Wh**, ≈280 g.

| Load | Typical | Peak |
|---|---|---|
| ESP32-S3 + BLE | 0.4 W | 1 W |
| Sensors (EMG, touch, ADCs, Halls) | 0.6 W | 0.8 W |
| Solenoids (PWM hold ~30 %) | 1–3 W | 18 W (all 18 pulling) |
| Nitinol (fiber units 0.29 A, strength unit 0.92 A at 7.2 V) | 3–8 W | **limited to 40 W by firmware** |
| Buzzers + nail LEDs | 0.3 W | 1.5 W |
| Flashlight | 0 | 1.2 W |
| Pump + Peltier | 0.3 W (pump only) | 8 W |
| **Total** | **≈6–14 W** | **capped ≈60 W** |

**Runtime:** about **5–10 hours** of normal use (light grips, mostly solenoid stage), about **1.5–2 hours** of constant heavy gripping. The firmware's power governor caps the total current at 8 A and sheds load in this order: Peltier → flashlight → extra nitinol units, never the safety release.

## Safety (built into the firmware, can't be overridden by the app)

- Max grip force per zone (touch sensors), max current per wire, total current cap (INA226)
- Nitinol bundle cutoff at 95 °C, coolant cutoff 35 °C, battery cutoff 55 °C
- Firm-stage timeout (nitinol can't hold more than 20 s continuously, so the latch / solenoid takes over)
- Panic button and loss of EMG signal → controlled release (antagonists open the hand)
- Watchdog: if the firmware hangs, PCA9685 output-enable drops and every muscle goes limp
- Low battery: warns at 20 %, gentle mode at 10 %, safe shutdown at 5 %

## Wiring notes

- Keep **solenoids and their wiring on the outer side of the cuff**, EMG sensors on the inner side, with a copper-tape shield layer between them.
- Nitinol power runs from the pack through the MOSFETs. The current is set by the PWM duty (wire resistance × voltage), so there's no extra driver.
- Signals into the fingers: 34 AWG enamelled wire through the center channel. Each segment carries I2C (SDA/SCL) + 3.3 V + GND for its touch sensor, and the tip adds LED data and flashlight power.
- Use a 10-pin flat flex cable from the palm plate to the cuff, through the wrist beside the Bowden housings.
