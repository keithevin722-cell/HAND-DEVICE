# Test index finger on a rubber spine

One continuous TPU strip runs through the bones, printed in his relaxed curve. It sits 2 mm toward the back of the finger, like a real hand: the curl tendon (palm side) gets about twice the leverage of the straighten tendon, and the rubber spring helps the weaker side bring the finger back to rest. With the power off, the finger springs back to a natural curl instead of going limp. The PETG bones clamp around the strip in two halves with M2 screws, and side cheeks at each joint stop it wobbling sideways.

CAD: `cad/index_spine_test.scad` · STLs: `stl/spine_test/`

## Print

| Part | Material | Qty | Notes |
|---|---|---|---|
| `tpu_spine_joint_1p0mm.stl` | TPU 95A | 1 | 1 notch on the base tab = softest |
| `tpu_spine_joint_1p25mm.stl` | TPU 95A | 1 | 2 notches |
| `tpu_spine_joint_1p5mm.stl` | TPU 95A | 1 | 3 notches = stiffest |
| `petg_base_back/palm.stl` | PETG | 1 each | base block, M3 holes to clamp in a vise |
| `petg_proximal_back/palm.stl` | PETG | 1 each | |
| `petg_middle_back/palm.stl` | PETG | 1 each | |
| `petg_distal_back/palm.stl` | PETG | 1 each | fingertip |

- **TPU strips are already laid on their side**, so the curve lies flat on the bed and the layers run along the bend. Print slowly (about 20–25 mm/s), 0.2 mm layers, 100% infill, retraction short or off. On the CR-6 SE, feed TPU carefully through the stock extruder.
- **PETG bones are split face down.** 0.2 mm layers, 4 walls, 40% infill, no supports.

## Hardware

- M2 × 8 mm screws: 7 (self-tap into the palm halves)
- M3 screws: 2 (base block to a vise jaw or test plate)
- Braided fishing line (about 30 lb) or 0.8 mm cable: 2 × 40 cm

## Assemble

1. Lay the strip in the palm halves (the pocket holds it straight in each bone).
2. Put the back halves on and screw through the strip.
3. Thread one line through the palm-side holes (pull = curl) and one through the back-side holes (pull = straighten). Tie both off through the cross holes in the fingertip.

## Test

1. **Rest pose:** let go. It should settle in a relaxed curl. Compare with a side photo of his good hand hanging relaxed.
2. **Spring:** pull the curl line to a full fist, let go, and see how fast and fully it returns.
3. **Effort:** feel how hard the curl line pulls at a full fist, and how hard the straighten line pulls to flat.
4. **Wobble:** pinch the tip sideways. The cheeks should stop it.
5. **Set:** leave it held in a fist for an hour and check whether it still returns to the same rest curl.

Pick the strip that returns briskly without making the pulls feel heavy. The thinner the joint, the less work the muscles do.

## Tune

- Relaxed angles are `rest = [40, 38, 12]` (knuckle, middle joint, tip joint). Change them to match his photo, then reprint just the strip.
- `ys = 2.0` sets how far toward the back the strip sits. More = stronger curl, weaker straighten (6.4 mm vs 3.1 mm leverage on the proximal bone right now).
- Joint thickness is `t_joint`. Strip width `W = 7` sets the sideways stiffness.
- The strip is meant to be a cheap, swappable part: TPU slowly takes a set if it's held bent for long periods.
- The nitinol stays in the forearm cuff, so heat doesn't reach the TPU.
- For the thumb, use the strip only at the tip joint and the middle joint. The base keeps the swashplate.
