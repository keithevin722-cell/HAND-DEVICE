# Firmware (ESP32-S3)

Runs the whole hand: reads his forearm muscles (EMG), drives 18 muscles (solenoid + nitinol, push-pull), reads the touch sensors, runs the grip and slip reflex, drives the buzzers, nail lights, flashlight and cooling, enforces every safety limit, and talks to the [companion app](../docs/site/app.html) over Bluetooth.

## Build and flash

1. Install [PlatformIO](https://platformio.org/install) (VS Code extension or `pip install platformio`).
2. `cd firmware && pio run -t upload` (USB-C on the ESP32-S3 board).
3. `pio device monitor` to watch the serial log.

Over-the-air updates after it's in the cuff: in the app, open **Maintenance → Firmware update**, enter your Wi-Fi, then run `pio run -t upload --upload-port hand-device.local`.

## Test the control logic on a PC (no hardware)

```
cd firmware/test
g++ -std=c++17 -Wall -Wextra -I../src ../src/control.cpp test_control.cpp -o t && ./t
```

That runs 150+ checks: the 30° index side-swing limit, soft → firm staging, overheat lockout, the grip ceiling, the slip reflex, panic release, lifelike mode, flashlight auto-dim, the power governor, low-battery shutdown, the firm-stage timeout, and the 72-channel PWM map.

## Files

| File | What it does |
|---|---|
| `src/config.h` | Pins, I2C addresses, the 18 muscles, **hard safety limits**, BLE UUIDs |
| `src/control.*` | All decision logic, hardware-free (tested on PC) |
| `src/hal.*` | Chip drivers: PCA9685, ADS7128, BMP390 (via TCA9548A), DRV2605L, INA226, TMP117, SK6805, EMG sampling task |
| `src/ble.*` | Bluetooth service for the app (status, settings, commands, log) |
| `src/main.cpp` | 200 Hz control loop, watchdog, commands, OTA |

## EMG electrode placement (6 sensors, inside of the cuff)

| Ch | Muscle group | Where on his forearm |
|---|---|---|
| 0 | Finger flexors | Palm side, upper third, toward the pinky side |
| 1 | Finger extensors | Back side, upper third, middle |
| 2 | Thumb abductor (APL) | Back side, lower third, thumb side |
| 3 | Thumb extensors (EPL/EPB) | Back side, lower third, just past APL |
| 4 | Thumb flexor (FPL) | Palm side, lower third, thumb side |
| 5 | Index extensor (EIP) | Back side, lower third, middle |

His thumb and index muscles in the forearm likely still fire when he tries to move the missing fingers. Run **Calibrate** in the app after every fit change: relax for 3 s, then squeeze hard for 3 s.

## Bring-up order on the bench

1. ESP32 + one PCA9685 + one MOSFET board + one solenoid: confirm the app connects and **Release** works.
2. Add one nitinol fiber bundle + thermistor: confirm staging, and confirm the 95 °C lockout using a heat gun on the thermistor.
3. Add the INA226 and the battery: check the current cap.
4. One BMP390 in silicone + one DRV2605L/LRA: press it, feel the buzz, watch the nail LED.
5. EMG sensors on his arm: calibrate, watch the bars in the app.
6. Then scale up to all 18 muscles.

## Not yet verified on hardware

This code has **not been compiled for the ESP32 yet**. The toolchain couldn't be downloaded in the environment it was written in. The control logic is tested on a PC, but expect a first `pio run` to flag small API mismatches. Check these first:
- **ADS7128 register access** (`adsSelect` / `adsRead01` in `hal.cpp`) against the TI datasheet
- **NimBLE-Arduino 1.4.x** callback signatures (2.x changed them)
- The SparkFun TMP117 `begin(addr, wire)` overload
