# HAND-DEVICE

**Progress site:** https://keithevin722-cell.github.io/HAND-DEVICE/ (served from `docs/site`, and it redeploys automatically on every push)
**Companion app:** https://keithevin722-cell.github.io/HAND-DEVICE/app.html (Chrome/Edge on Android or a computer, Bluefy on iPhone; tap **Demo** to try it without the hand)

| Area | Where |
|---|---|
| Mechanical parts (OpenSCAD, parametric) | `cad/hand_device.scad`, `cad/cuff_palm.scad`, renders in `docs/renders/` |
| Electronics: architecture, pin map, power budget, wiring | [`electronics/`](electronics/README.md) · [parts list with prices + links](https://keithevin722-cell.github.io/HAND-DEVICE/parts.html) ([CSV](electronics/bom.csv)) · [wiring diagram](electronics/wiring.svg) |
| Firmware (ESP32-S3) | [`firmware/`](firmware/README.md) |
| Companion app | `docs/site/app.html` |
| Design decisions | [`docs/design-notes.md`](docs/design-notes.md) |

A lifelike, 3D-printed partial-hand prosthetic that replaces a missing **thumb and index finger** (both rays gone down to the wrist, at the scaphoid). It's built so powered control from forearm muscle signals (EMG) can be added later.

> **Public repo, with the wearer's OK.** Hand photos and fit notes are included.

## Goals

1. **Fit:** a rigid palm plate and forearm cuff that hold firmly on the remaining hand (3rd–5th metacarpals) and the forearm.
2. **Function:** a thumb set at a natural pinch angle against the middle finger, plus an index finger that curls.
3. **Lifelike look:** a printed skeleton under a cast silicone skin, molded from a mirrored scan of the good hand and color-matched.
4. **Future control:** hollow fingers, tendon channels, modular pin joints, and a forearm pocket for the battery, MCU, servos and EMG electrodes.

## Build stages

| Stage | What | Control |
|---|---|---|
| 1 | Scan both hands (good hand for shape, injured hand for fit) | — |
| 2 | Palm plate + forearm cuff + fixed thumb post (fit and grip test) | None |
| 3 | Hinged thumb + 3-joint index finger, closed by cords | Wrist flex |
| 4 | Single-finger silicone skin test (mold, cast, color) | — |
| 5 | Full silicone skin over the skeleton | — |
| 6 | Servos + EMG sensors on the forearm cuff | Forearm EMG |

## Parts and blueprints (draft v1)

> **Placeholder sizes** from a typical adult hand. Update the numbers at the top of `cad/hand_device.scad` (and `cad/make_blueprint.py`) from `docs/measurements.md`, then run `cad/render.sh` and re-export the STLs.

![Assembled draft](docs/renders/assembly.png)

**Animation:** [docs/renders/animation.mp4](docs/renders/animation.mp4). The index curls and straightens, and the thumb tilts, rolls and curls on the swashplate. The pulling tendons are drawn thicker. Render it with `part="animate"` and `$t` from 0 to 1.

Each picture below shows three views of the part, including a cutaway.

| Part | Views | Print file |
|---|---|---|
| Index · proximal (45 mm) | [view](docs/renders/index_proximal.png) | [STL](stl/index_proximal_v1.stl) |
| Index · middle (26 mm) | [view](docs/renders/index_middle.png) | [STL](stl/index_middle_v1.stl) |
| Index · tip (22 mm) | [view](docs/renders/index_distal.png) | [STL](stl/index_distal_v1.stl) |
| Thumb · proximal (32 mm) | [view](docs/renders/thumb_proximal.png) | [STL](stl/thumb_proximal_v1.stl) |
| Thumb · tip (28 mm) | [view](docs/renders/thumb_distal.png) | [STL](stl/thumb_distal_v1.stl) |
| Swashplate (30 mm, 12 numbered tendon points) | [view](docs/renders/swashplate.png) | [STL](stl/swashplate_v1.stl) |
| Thumb base (ball stud + flange + relief pocket) | [view](docs/renders/thumb_base.png) | [STL](stl/thumb_base_v1.stl) |
| Index knuckle mini swashplate (4 tendons) | [view](docs/renders/index_knuckle.png) | [STL](stl/index_knuckle_v1.stl) |
| Index base (ball stud + 30° side stops) | [view](docs/renders/index_base.png) | [STL](stl/index_base_v1.stl) |
| Forearm cuff back + palm halves, palm plate (**placeholder shapes**) | [view](docs/renders/cuff.png) | [back](stl/cuff_back_v1_placeholder.stl) · [palm](stl/cuff_palm_v1_placeholder.stl) · [plate](stl/palm_plate_v1_placeholder.stl) |

![Index proximal](docs/renders/index_proximal.png)
![Swashplate](docs/renders/swashplate.png)

**What's modeled:** finger-shaped hollow segments with a knuckle and a palm pad, push-pull tendon guide tubes, a center wiring and coolant channel, stiffening ribs, nitinol flexure slots with retention pin holes, and grip-pad pockets. The tips have a nail bed, fingerprint ridges and an internal tendon anchor. The swashplate has a chamfered rim, numbered points 1–12, ±12° angled holes, a snap-fit ball cup and underside ribs. The thumb base has gussets, countersunk M2.5 screw holes, PTFE liner holes and an insert pocket for the ball stud.

**Blueprint:** [docs/blueprint-v0.svg](docs/blueprint-v0.svg) ([PNG](docs/renders/blueprint-v0.png))

**Source:** `cad/hand_device.scad` (OpenSCAD 2021+, parametric). Export a part:

```
openscad -D 'part="swashplate"' -D ball=false -o stl/swashplate_v1.stl cad/hand_device.scad
```

Re-render every picture: `cad/render.sh` (needs `openscad`, `xvfb-run` and Python Pillow).

The palm plate and forearm cuff are **placeholder shapes**. Every electronics bay is sized for the real parts, but the shells get reshaped to his scans before printing.

## Layout

```
scans/
  good-hand/       mirrored for the outer shape
  injured-hand/    for the socket and palm-plate fit
cad/
  skeleton/        inner finger frames and joints
  palm-plate/
  forearm-cuff/
  thumb/
  index/
molds/             2-part molds for the silicone skin
stl/               print-ready files (versioned: part_vN.stl)
electronics/       EMG wiring, servo layout, parts list
firmware/          Arduino / ESP32 code
docs/
  fit-tests/       notes and photos from each fitting
```

## Materials (starting point)

- **Structure:** PETG or nylon
- **Pads and fingertips:** TPU
- **Skin:** platinum-cure silicone (e.g. Dragon Skin 10 or Ecoflex 00-30), 1–2 mm thick at the joints
- **Color:** silicone pigments, built up in thin layers; separately cast nails
- **Straps:** 1–1.5" Velcro with foam padding, one across the palm and 1–2 on the forearm

## Notes

- Copy the **outside shape and joint locations** from the mirrored scan. Don't model the actual bones.
- Log every silicone ratio, pigment mix and cure time in `docs/`.
- "Nerve control" here means **surface EMG** from forearm muscles. Direct nerve interfaces are surgical.
