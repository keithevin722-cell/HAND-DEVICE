#pragma once
#include "control.h"

namespace ble {
void begin(Settings& s);                       // advertise as HAND-DEVICE, load saved settings
void publish(const Controller& c, const Inputs& in, const Outputs& o, const float emg_raw[N_EMG]);
void log(const char* line);
bool takeCommand(char* out, size_t len);       // pending command from the app, if any
bool connected();
void saveSettings(const Settings& s);
}
