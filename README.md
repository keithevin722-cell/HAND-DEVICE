# HAND-DEVICE

A lifelike, 3D-printed partial-hand prosthetic that replaces a missing **thumb and index finger** (both rays gone down to the wrist, at the scaphoid). It's built so powered control from forearm muscle signals (EMG) can be added later.

> **Private repo.** Hand scans and measurements are personal medical data. Don't make this public without the wearer's OK.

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

## Parts and blueprints (draft v0)

> **Placeholder sizes** from a typical adult hand. Update the numbers at the top of `cad/hand_device.scad` (and `cad/make_blueprint.py`) from `docs/measurements.md`, then re-export.

![All draft parts](docs/renders/all_parts.png)

| Part | Render | Print file |
|---|---|---|
| Index · proximal (45 mm) | [view](docs/renders/index_proximal.png) | [STL](stl/index_proximal_v0.stl) |
| Index · middle (26 mm) | [view](docs/renders/index_middle.png) | [STL](stl/index_middle_v0.stl) |
| Index · tip (22 mm) | [view](docs/renders/index_distal.png) | [STL](stl/index_distal_v0.stl) |
| Thumb · proximal (32 mm) | [view](docs/renders/thumb_proximal.png) | [STL](stl/thumb_proximal_v0.stl) |
| Thumb · tip (28 mm) | [view](docs/renders/thumb_distal.png) | [STL](stl/thumb_distal_v0.stl) |
| Swashplate (30 mm, 12 tendon points) | [view](docs/renders/swashplate.png) | [STL](stl/swashplate_v0.stl) |
| Thumb base (ball stud + flange) | [view](docs/renders/thumb_base.png) | [STL](stl/thumb_base_v0.stl) |

**Blueprint:** [docs/blueprint-v0.svg](docs/blueprint-v0.svg) ([PNG](docs/renders/blueprint-v0.png))

![Blueprint v0](docs/renders/blueprint-v0.png)

**Source:** `cad/hand_device.scad` (OpenSCAD, parametric). Export one part with:

```
openscad -D 'part="swashplate"' -o stl/swashplate_v0.stl cad/hand_device.scad
```

The palm plate and forearm cuff aren't modeled yet. They get built from the hand scans.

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
