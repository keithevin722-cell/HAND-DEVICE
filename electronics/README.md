# Electronics

Everything that powers, senses and drives the hand. Full parts list: [bom.csv](bom.csv) (about **$1,950** estimated, premium parts). Wiring diagram: [wiring.svg](wiring.svg).

## System at a glance

```
 6 dry EMG sensors ──► ESP32-S3 ◄──► phone app (Bluetooth LE)
 (forearm muscles)       │
          SPI ───────────┼── 16× TPIC6A595 chain (128 bits) ──► 126 fiber groups (18 muscles × 23 fibers)
          I2C bus A ─────┼── 2× PCA9685 ──► 18 MOSFETs ──► 18 solenoids
                         ├── 3× ADS7830 ──► 18 Hall sensors (tendon positions)
                         ├── TCA9548A 0x72 ──► 8× BMP390 touch sensors (in the fingers)
                         └── TCA9548A 0x73 ──► 6× DRV2605L ──► 6 LRA buzzers (forearm)
          I2C bus B ─────┼── 3× ADS7830 ──► 21 thermistors (18 fiber bundles, coolant, battery, flashlight)
                         └── INA228 ──► battery current / voltage / power
          GPIO ──────────┼── nail LEDs (SK6805 ×2), flashlight (PWM), pump enable
          Power ─────────┴── XT30(2+2) socket ◄── 1.5 m cable ◄── 2S2P pack in a bicep armband (7.2 V 9 Ah, BMS, fuse)
```

## Muscles and channels

Each **muscle** = 1 solenoid (soft stage) + **23 hair-thin nitinol fibers** (0.05 mm Flexinol, 25 cm each) for the firm stage, all joined at one yoke on the tendon. Push-pull: every motion has an antagonist muscle.

**More grip = more fibers.** The 23 fibers are split into 7 groups of **1, 2, 4, 4, 4, 4, 4**, so any count from 0 to 23 can be switched on. The 1- and 2-fiber groups fill in the odd numbers, and the five 4-fiber groups **take turns every 1.5 s** (offset per muscle) so no fiber stays hot and each one cools between turns. Once a grip settles, the shift-register output-enable PWMs everything down to a 65 % hold duty. Each fiber draws ≈57 mA at 7.2 V; a fully recruited muscle draws ≈1.3 A.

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

**Drive channels:** 18 solenoids on 2× PCA9685 (0x40 ch 0–15 = muscles 1–16, 0x41 ch 0–1 = muscles 17–18) → AO3400A MOSFETs. **126 fiber groups** (18 × 7) on a daisy chain of **16× TPIC6A595** power shift registers (8 × 350 mA open-drain each, 128 bits). Group *g* of muscle *m* is bit `m×7 + g`; bits 126–127 are spare. The biggest group (4 fibers ≈ 230 mA) stays under the 350 mA channel limit. Two extra TPICs are in the parts list as spares.

## Slim layout (Dec 16)

- **Cuff is 110 mm long** (was 190) and about half as tall. It ends about 11 cm up the forearm.
- **Battery moved off the arm:** the 2S2P pack (BMS + fuse inside) rides in a bicep armband or a shirt pocket. A 1.5 m thin 4-core cable runs inside the sleeve to an XT30(2+2) socket at the top of the cuff: 2 power pins, plus 2 signal pins for the pack thermistor. If the plug pulls out, everything goes limp safely.
- **Fibers fold 3 times** over 1 mm steel pins (PTFE-sleeved) at both ends of a 94 mm cassette, so each 25 cm fiber fits.
- **One custom 50 × 40 mm board** (JLCPCB assembled) replaces the stack of breakout boards. The breakouts stay for bench testing.
- **Solenoids** split 9 per side in two slim rails.
- **EMG sensors** moved to a thin elastic sleeve band higher up the forearm, over the muscle bellies, where the signal is strongest.
- **No Peltier.** The 0.05 mm fibers cool in about a quarter second. The micropump keeps coolant moving and a thin wax strip soaks up bursts.

## Parts list

Every part with prices and buy links: [bom.csv](bom.csv) or the [parts page](https://keithevin722-cell.github.io/HAND-DEVICE/parts.html). Full build ≈ $2,317. Rebuild the page after editing the CSV with `python3 electronics/make_parts_page.py`.

## Pin map (ESP32-S3-DevKitC-1)

| GPIO | Use |
|---|---|
| 1, 2, 4, 5, 6, 7 | EMG 1–6 (ADC1, analog in) |
| 8 / 9 | I2C bus A SDA / SCL (400 kHz) |
| 17 / 18 | I2C bus B SDA / SCL (400 kHz) |
| 10 | PCA9685 output enable (active low): hard kill for all solenoids |
| 11 | Nail LED data → 74AHCT125 → SK6805 chain |
| 12 | Flashlight PWM → PT4115 DIM |
| 13 | (free: the Peltier was removed) |
| 14 | Pump enable → mp6-OEM |
| 15 | 5 V rail enable (buck EN) |
| 16 | Status LED |
| 39 / 40 | Fiber chain SPI data / clock → TPIC6A595 SER IN / SRCK |
| 41 | Fiber chain latch (RCK) |
| 42 | Fiber chain output enable (G, active low): PWM = hold duty, HIGH = all fibers off |
| 38 | Fiber chain clear (SRCLR, active low): instant all-off |
| 21 | Panic button (to GND, internal pull-up): instant release of all muscles |
| 0 | Boot button (factory: hold 5 s = reset settings) |

## I2C address map

| Bus | Address | Device |
|---|---|---|
| A | 0x40–0x41 | PCA9685 ×2 (ALLCALL turned off so it doesn't answer at 0x70) |
| A | 0x48–0x4A | ADS7830 ×3 (Hall positions 1–18 on channels 0–17) |
| A | 0x72 | TCA9548A → BMP390 touch sensors on channels 0–7 (each 0x76) |
| A | 0x73 | TCA9548A → DRV2605L buzzers on channels 0–5 (each 0x5A) |
| B | 0x40 | INA228 power monitor |
| B | 0x48–0x4A | ADS7830 ×3: channels 0–17 fiber-bundle thermistors, 18 coolant, 19 battery (thermistor in the armband pack, via the cable signal pin), 20 flashlight LED |

## Touch zones and buzzers

| Zone | Touch sensor (mux 0x72 ch) | Buzzer (mux 0x73 ch) | Nail LED |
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
| Nitinol fibers (57 mA each, up to 1.3 A per muscle at 7.2 V) | 3–8 W | **limited to 8 A total by firmware** |
| Buzzers + nail LEDs | 0.3 W | 1.5 W |
| Flashlight | 0 | 1.2 W |
| Micropump | 0.3 W | 0.5 W |
| **Total** | **≈6–14 W** | **capped ≈58 W** |

**Runtime:** about **5–10 hours** of normal use (light grips, mostly solenoid stage), about **1.5–2 hours** of constant heavy gripping. The firmware's power governor caps the total current at 8 A and sheds load in this order: flashlight → extra nitinol fibers (scaled down evenly), never the safety release.

## Safety (built into the firmware, can't be overridden by the app)

- Max grip force per zone (touch sensors), max current per wire, total current cap (INA228)
- Nitinol bundle cutoff at 95 °C (resumes at 70 °C), coolant cutoff 35 °C, battery cutoff 55 °C
- Firm-stage timeout (fibers can't hold more than 45 s continuously; the solenoid takes over)
- Panic button and loss of EMG signal → controlled release (antagonists open the hand)
- Watchdog: if the firmware hangs, both output-enables drop, the fiber chain clears, and every muscle goes limp
- Low battery: warns at 20 %, gentle mode at 10 %, safe shutdown at 5 %

## Wiring notes

- Keep **solenoids and their wiring on the outer side of the cuff**, EMG sensors on the inner side, with a copper-tape shield layer between them.
- Nitinol power runs from the pack through the TPIC6A595 outputs. Each 25 cm fiber is ≈127 Ω, so 7.2 V sets ≈57 mA with no extra driver. Solder the TPICs onto SOIC-24 adapters and keep the chain's ground return thick.
- Signals into the fingers: 34 AWG enamelled wire through the center channel. Each segment carries I2C (SDA/SCL) + 3.3 V + GND for its touch sensor, and the tip adds LED data and flashlight power.
- Use a 10-pin flat flex cable from the palm plate to the cuff, through the wrist beside the Bowden housings.
