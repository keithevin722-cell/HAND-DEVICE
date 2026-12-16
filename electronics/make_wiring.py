"""Generates electronics/wiring.svg (block-level wiring diagram). Run: python3 electronics/make_wiring.py"""
W, H = 1600, 1060
o = []
a = o.append
COL = {"pwr": "#e5484d", "v5": "#f5a524", "i2ca": "#3b82f6", "i2cb": "#8b5cf6", "ana": "#16a34a", "pwm": "#ff6a13", "gpio": "#0ea5e9", "flu": "#14b8a6"}

def box(x, y, w, h, title, lines=(), fill="#ffffff", stroke="#1d3557"):
    a(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="{fill}" stroke="{stroke}" stroke-width="1.6"/>')
    a(f'<text x="{x+12}" y="{y+22}" class="t">{title}</text>')
    for i, l in enumerate(lines):
        a(f'<text x="{x+12}" y="{y+42+i*17}" class="s">{l}</text>')

def wire(pts, c, label=None, lx=None, ly=None, dash=False):
    d = "M" + " L".join(f"{x} {y}" for x, y in pts)
    a(f'<path d="{d}" fill="none" stroke="{COL[c]}" stroke-width="2.6" {"stroke-dasharray=\"6 4\"" if dash else ""} stroke-linejoin="round"/>')
    if label:
        a(f'<text x="{lx}" y="{ly}" class="w" fill="{COL[c]}">{label}</text>')

a(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" font-family="Archivo, Arial, sans-serif">')
a('<style>.t{font-size:15px;font-weight:700;fill:#141a21}.s{font-size:12.5px;fill:#4a5663}.w{font-size:12px;font-weight:700}.h{font-size:22px;font-weight:800;fill:#141a21}.c{font-size:13px;fill:#4a5663}</style>')
a(f'<rect width="{W}" height="{H}" fill="#f7f9fb"/>')
a('<text x="30" y="42" class="h">HAND-DEVICE · wiring overview</text>')
a('<text x="30" y="64" class="c">Block level. Exact pins and addresses are in electronics/README.md. Forearm cuff on the left and middle, hand on the right.</text>')

# --- power column
box(30, 100, 210, 92, "Battery 2S2P 21700", ["Molicel P45B ×4", "7.2 V · 9 Ah · ≈65 Wh"], "#fff1f1", COL["pwr"])
box(30, 215, 210, 76, "BMS 2S + USB-C charger", ["balancing, 10–15 A protection"], "#fff1f1", COL["pwr"])
box(30, 314, 210, 76, "Fuse 10 A + main switch", ["panic button on GPIO 21"], "#fff1f1", COL["pwr"])
box(30, 413, 210, 76, "INA228 power monitor", ["battery %, current (bus B)"], "#fff1f1", COL["pwr"])
box(30, 512, 210, 76, "5 V buck (5 A)", ["Pololu D36V50F5 · EN GPIO 15"], "#fff7e6", COL["v5"])
wire([(135, 192), (135, 215)], "pwr"); wire([(135, 291), (135, 314)], "pwr"); wire([(135, 390), (135, 413)], "pwr"); wire([(135, 489), (135, 512)], "pwr")
# 7.2 V rail to MOSFETs
wire([(240, 450), (270, 450), (270, 980), (600, 980)], "pwr", "7.2 V rail → nitinol + solenoids", 290, 972)
# 5 V rail
wire([(240, 550), (300, 550), (300, 640)], "v5", "5 V rail", 308, 600)

# --- EMG
box(30, 640, 210, 120, "6× dry EMG sensors", ["DFRobot SEN0240", "on the inside of the cuff", "over his forearm muscles", "shielded from solenoids"], "#effaf2", COL["ana"])
wire([(240, 700), (420, 700)], "ana", "EMG 1–6 → GPIO 1,2,4,5,6,7", 250, 692)

# --- ESP32
box(420, 470, 230, 318, "ESP32-S3", ["DevKitC-1 N16R8", "", "Bluetooth LE → phone app", "Wi-Fi → firmware updates", "", "I2C bus A: GPIO 8/9", "I2C bus B: GPIO 17/18", "Solenoid OE kill: GPIO 10", "Fiber chain SPI: GPIO 38–42", "Nail LEDs: GPIO 11", "Flashlight PWM: GPIO 12", "Peltier PWM: GPIO 13", "Pump EN: GPIO 14"], "#eef4ff", "#1d3557")

# --- bus A devices
box(760, 100, 250, 92, "2× PCA9685 (0x40–0x41)", ["32 PWM channels (18 solenoids)", "OE ← GPIO 10 · ALLCALL off"], "#fff4ec", COL["pwm"])
box(760, 215, 250, 76, "3× ADS7830 (0x48–0x4A)", ["18 tendon positions (Hall)"], "#eef4ff", COL["i2ca"])
box(760, 314, 250, 92, "TCA9548A 0x72", ["→ 8× BMP390 touch sensors", "(lives on the palm plate)"], "#eef4ff", COL["i2ca"])
box(760, 429, 250, 92, "TCA9548A 0x73", ["→ 6× DRV2605L → 6 LRAs", "forearm buzzers"], "#eef4ff", COL["i2ca"])
wire([(650, 520), (700, 520), (700, 146), (760, 146)], "i2ca", "I2C bus A", 660, 340)
for y in (253, 360, 475):
    wire([(700, y), (760, y)], "i2ca")
# bus B
box(760, 560, 250, 76, "3× ADS7830 (bus B, 0x48–0x4A)", ["18 fiber-bundle thermistors"], "#f5f0ff", COL["i2cb"])
box(760, 650, 250, 76, "Thermistors + INA228 (0x40)", ["coolant · battery (armband) · flashlight on ADC ch 18–20"], "#f5f0ff", COL["i2cb"])
wire([(650, 600), (720, 600), (720, 688), (760, 688)], "i2cb", "I2C bus B", 662, 594)
wire([(720, 598), (760, 598)], "i2cb")
wire([(240, 440), (255, 440), (255, 460), (690, 460), (690, 640), (720, 640)], "i2cb", dash=True)

# --- MOSFET + muscles
box(1080, 100, 250, 92, "Solenoid MOSFETs", ["AO3400A low-side ×18", "SS14 flyback diodes"], "#fff4ec", COL["pwm"])
wire([(1010, 146), (1080, 146)], "pwm", "PWM ×18", 1018, 138)
box(1080, 215, 250, 120, "18 muscles (forearm cuff)", ["each: 1 solenoid (soft)", "+ 23 nitinol fibers (firm)", "in 7 groups: 1,2,4,4,4,4,4", "Hall + magnet = position", "thermistor on each bundle"], "#fff4ec", COL["pwm"])
wire([(1205, 192), (1205, 215)], "pwm")
wire([(600, 980), (1060, 980), (1060, 170), (1080, 170)], "pwr")
wire([(1080, 300), (1040, 300), (1040, 253), (1010, 253)], "ana", dash=True)
wire([(1080, 320), (1030, 320), (1030, 598), (1010, 598)], "ana", dash=True)

box(1080, 522, 250, 64, "16× TPIC6A595 chain", ["128 bits · 126 fiber groups", "OE PWM = hold duty"], "#fff4ec", COL["pwm"])
wire([(650, 760), (705, 760), (705, 546), (1080, 546)], "gpio", "SPI", 1030, 538)
wire([(1330, 560), (1342, 560), (1342, 310), (1330, 310)], "pwm", "fibers", 1346, 440)
# buzzers
box(1080, 440, 250, 66, "6× LRA buzzers", ["inside the cuff, finger-ordered"], "#eef4ff", COL["i2ca"])
wire([(1010, 472), (1080, 472)], "i2ca")

# --- GPIO peripherals
box(420, 820, 230, 120, "Cooling", ["Bartels mp6 pump ← GPIO 14", "coolant past each bundle", "wax strip soaks up bursts", "no Peltier (fibers cool fast)"], "#ecfbf8", COL["flu"])
wire([(535, 770), (535, 820)], "gpio")
box(760, 820, 250, 120, "Lights", ["Nail LEDs SK6805 ×2", "  ← 74AHCT125 ← GPIO 11", "Flashlight XP-G3", "  ← PT4115 350 mA ← GPIO 12"], "#eef9ff", COL["gpio"])
wire([(650, 740), (690, 740), (690, 880), (760, 880)], "gpio", "GPIO", 698, 860)

# --- hand side
a('<rect x="1380" y="90" width="200" height="880" rx="18" fill="#fff" stroke="#c9d2db" stroke-dasharray="6 5"/>')
a('<text x="1394" y="118" class="t">Hand (palm + fingers)</text>')
box(1395, 140, 170, 120, "Tendons", ["18 Bowden cables", "through the wrist", "thumb + index knuckle", "swashplates"], "#fff4ec", COL["pwm"])
wire([(1330, 275), (1395, 200)], "pwm")
box(1395, 290, 170, 120, "Touch sensors", ["BMP390 ×6 zones", "cast in silicone", "under grip pads"], "#eef4ff", COL["i2ca"])
wire([(1010, 360), (1360, 360), (1395, 350)], "i2ca", "10-pin flat flex", 1200, 352)
box(1395, 440, 170, 120, "Nail LEDs", ["thumb + index", "under clear nails"], "#eef9ff", COL["gpio"])
box(1395, 590, 170, 120, "Flashlight", ["index tip", "3 mm hidden lens"], "#eef9ff", COL["gpio"])
wire([(1010, 900), (1350, 900), (1350, 500), (1395, 500)], "gpio")
wire([(1350, 650), (1395, 650)], "gpio")
box(1395, 740, 170, 100, "Thumb base", ["relief pocket over", "the bony point"], "#ffffff", "#9aa8b5")

# legend
lx, ly = 30, 800
a(f'<text x="{lx}" y="{ly}" class="t">Wire colors</text>')
for i, (k, n) in enumerate([("pwr", "7.2 V battery power"), ("v5", "5 V rail"), ("i2ca", "I2C bus A"), ("i2cb", "I2C bus B"), ("ana", "Analog / sensing"), ("pwm", "PWM / muscle drive"), ("gpio", "GPIO control"), ("flu", "Cooling")]):
    y = ly + 20 + i * 22
    a(f'<line x1="{lx}" y1="{y}" x2="{lx+34}" y2="{y}" stroke="{COL[k]}" stroke-width="3"/><text x="{lx+44}" y="{y+4}" class="s">{n}</text>')
a("</svg>")
open("electronics/wiring.svg", "w").write("\n".join(o))
print("wrote electronics/wiring.svg")
