// Hardware layer: talks to every chip. ESP32 only.
#pragma once
#include "control.h"

namespace hal {
bool begin();                         // init buses + all devices, returns false if something critical is missing
void readFast(Inputs& in);            // every control tick: touch sensors, panic button, battery current
void readSlow(Inputs& in);            // ~20 Hz: thermistors (fibers, coolant, battery, flashlight LED), battery voltage
void readTendons(float pos01[N_MUSCLES]);  // Hall positions (stats / calibration)
void write(const Outputs& out);       // PWM, OE kill, LEDs, buzzers, flashlight, cooling
void allOff();                        // immediate: OE high, every output zero
void zeroTouchBaseline();             // call with nothing touching the fingers
void startTouchTask();                // continuous touch-sensor reading (core 0)
const char* missingDevices();         // human-readable list for the app log
}

namespace emg {
void beginTask();                     // 1 kHz sampling task on core 0
void envelopes(float out01[N_EMG]);   // calibrated 0..1 envelopes
void startCalibration();              // 3 s rest then 3 s max effort (buzzers prompt him)
bool calibrating();
float raw(int ch);                    // un-normalized envelope (for the app)
}
