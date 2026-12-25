# Magnet tendon test motor

A separate experiment. Nothing in the hand design uses it yet.

![diagram](diagram.png)

## Expected pull (simulated, not yet measured)

Two phases (A and B) in series, 100 turns per coil of AWG 30, about 8 ohm:

| Current | Volts | Heat | Pull, no steel wrap | Pull, with steel wrap |
|---|---|---|---|---|
| 0.25 A | 2 V | 0.5 W | 106 g | 138 g |
| 0.5 A | 4 V | 2 W | 213 g | 277 g |
| 1 A | 8 V | 8 W | 426 g | 554 g |
| 1.5 A | 12 V | 18 W | 638 g | 830 g |

A nitinol bundle is about 830 g (calculated). `sim.py` is the field simulation; on a lone magnet it agrees with the exact formula within about 4%. The steel wrap is modelled as 0.5 mm. Friction is not included.

## Parts

- 7 neodymium magnets, 8 mm diameter x 8 mm long, magnetized through the length (N42 or stronger)
- 8 plain steel discs, 8 mm x 3 mm (not stainless; most stainless is not magnetic)
- Brass or aluminum tube, 9 mm OD, about 8.1 mm ID, cut to 92 mm (never steel)
- About 40 m of AWG 30 enameled magnet wire
- Bench supply with an adjustable current limit, at least 12 V and 1.5 A
- Super glue gel, epoxy, 5/16 in dowel, 3/8 in drill bit, C-clamp, cord, small bucket, kitchen scale
- Optional: a strip of thin steel (food can) 66 mm wide, wrapped to about 0.5 mm total

Check that a magnet slides through the tube before cutting or gluing.

## Print

`print/LINMOT1.gcode`: two spool halves, bench plate, top cap, bottom plug. PETG, no supports, about 2 h 50 m.

## Build

1. **Rod.** Epoxy the top cap into the tube. Push in a disc, then a magnet, then a disc, and so on, ending with a disc. Every magnet goes in flipped from the one before it, so like poles face each other. They push back: hold each with the dowel until the super glue gel grabs. Epoxy the bottom plug in last, **after** the rod has gone through the finished spool.
2. **Spool.** Glue the halves together around the shank of the 3/8 in drill bit. Wrap the shank in greased paper or tape so it doesn't stick.
3. **Coils.** Wind 100 turns in each of the 9 slots, all in the same direction. Run the leads along the channel. Label each start and end.
4. **Phases.** Join in series, end to start: A = coils 1, 4, 7. B = 2, 5, 8. C = 3, 6, 9. Each phase should read about 4 ohm.
5. Tie the ends of A, B and C together.

## Test

1. Clamp the plate to a bench with the hole past the edge. Drop the spool through the hole, collar on top. Slide the rod in from above, then fit the bottom plug.
2. Set the supply to a 0.5 A limit. Connect + to the start of A and - to the start of B. The rod should jump to a spot and hold.
3. Hang the bucket and add water slowly until the rod slips. Weigh the bucket and water, plus the rod, and compare with the table.
4. Repeat at 1 A and 1.5 A, then all three again with the steel wrap.
5. Move + and - around the phases in this order and the rod should walk up or down: A+B-, A+C-, B+C-, B+A-, C+A-, C+B-.

**Heat:** keep 1 A under 5 seconds and 1.5 A under 3, with a minute between tries. For steady current stay under 0.4 A. PETG softens around 75 C.

**Safety:** wear eye protection. The magnets snap together hard enough to chip and pinch. Keep them away from pacemakers and other implants, and from children, who can be badly hurt by swallowing them.

## What decides it

Within about 25% of the table means the simulation can be trusted for sizing the real one.
