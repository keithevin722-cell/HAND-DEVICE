# Design notes

Concept drawing: [design-concept.svg](design-concept.svg)

Goal: **as lifelike as possible**, in both looks and motion. Ideas are listed with the reasons behind them, so they can be revisited later.

> **Design rule: push-pull on every muscle.** Every motion gets an antagonist pair, one set to pull and one set to pull back, just like real muscles. No movement relies on a spring or gravity alone to return. This covers every swashplate tendon, every thumb joint and every index joint.

## Thumb: swashplate on a ball joint

- A **ball joint** at the old CMC location (the base of the thumb) is the pivot.
- The thumb base is a **swashplate** with tendon attachment points around its ring. Pulling them in different amounts tilts the thumb in any direction: across the palm, out, up, and every blend in between.
- **Thumb roll (opposition):** either use a 3-link spherical mechanism (angled ball links, so differential motion also rotates the plate), or build the roll into the thumb mount so it rolls as it tilts toward the fingers.
- The real joint for reference: the thumb CMC is a saddle joint, modeled in biomechanics as two **offset, non-perpendicular axes**. That geometry is what makes the natural roll.
- Use a metal ball (RC ball link) in a printed nylon socket to cut wear.
- The silicone skin needs a **loose fold** over the thumb base.
- MCP and IP: hinges that curl together, each with a flexor/extensor pair.
- The swashplate is driven by **8 tendons** (see below), so the thumb is actively held in every position.

### Thumb tendons: 8 base muscles, split into 12+ points

**Principle:** tendons only pull. With the plate on a ball joint, tendons spread around it act as each other's antagonists. Controlling N movements takes at least N + 1 pull-only tendons. The thumb base has 3 movements (two tilts + roll), so 8+ tendons gives smooth blending, adjustable stiffness (co-contraction: pull all at once to tense the thumb), and redundancy if one wire fails.

| # | Muscle | Real location | Job | Attaches to |
|---|---|---|---|---|
| 1 | FPL, flexor pollicis longus | Forearm (likely still there) | Curls the thumb tip | Runs through to the IP joint |
| 2 | EPL, extensor pollicis longus | Forearm (likely still there) | Pulls the thumb back, straightens it | Runs through to the IP joint |
| 3 | EPB, extensor pollicis brevis | Forearm (likely still there) | Straightens the base | MCP / plate |
| 4 | APL, abductor pollicis longus | Forearm (likely still there) | Swings the thumb out | Plate |
| 5 | APB, abductor pollicis brevis | Palm (gone) | Lifts the thumb up from the palm | Plate |
| 6 | FPB, flexor pollicis brevis | Palm (gone) | Bends the base across the palm | Plate / MCP |
| 7 | OP, opponens pollicis | Palm (gone) | **Rolls the thumb toward the fingers** | Plate, angled for roll |
| 8 | AdP, adductor pollicis | Palm (gone) | Pulls the thumb in against the palm | Plate |

- Attachment points are spaced around the swashplate ring. Some are **angled clockwise and some counterclockwise**, so differential pull gives roll in both directions.
- Each muscle is a bundle of thin nitinol wires with its own drive channel (MOSFET) and its own branch of the cooling loop.
- **Firmware:** tension distribution, meaning the movement target gets shared out as tension across all 8. A minimum tension keeps every wire taut (none go slack), and co-contraction sets stiffness.
- **EMG mapping later:** FPL, EPL, EPB and APL live in the forearm, so his brain still fires them. Their sensors can drive their matching wires directly. The palm muscles (5–8) get blended in by the firmware.
#### Going past 8: split heads + motor units

**Split into real heads (target 12 points, room for 16):**

| Muscle | Split into |
|---|---|
| FPB | superficial head + deep head |
| AdP | oblique head + transverse head |
| APL | 2–3 slips |
| OP | roll part + pull-across part |

Together with FPL, EPL, EPB and APB, that's **about 12 points**, each pulling at a slightly different angle for finer blending.

**Motor-unit recruitment:** each muscle bundle is split into **3–5 separately powered sub-bundles**. A light pinch fires one, a hard grip fires all of them, just like real muscle fiber recruitment. It's smoother, there's less heat at light loads, and the muscle still works if a sub-bundle fails. Total is about 12 muscles × 3–5 units = **36–60 channels**.

**Hardware implications:**
- **Plate:** a ~25 mm plate has about 78 mm of rim, enough for about 12–16 points at roughly 5 mm spacing. Use **two stacked rings** (upper and lower) to fit 12 now with room for 16.
- **Drivers:** PCA9685 16-channel PWM boards (stackable over I2C) feeding logic-level MOSFET arrays.
- **Cooling:** a manifold branching per muscle, not per wire.
- **Wrist:** group the tendons into **3–4 Bowden housings**.

- Alternatives considered: 6 cables with 2 per point (more friction and space), and push-pull rods with rockers in the cuff (push cables buckle and add friction at the wrist).


### Thumb base relief pocket
- The underside of the thumb base has a **countersunk, dome-topped relief pocket** that sits over the bony point on his hand, so there's **no direct pressure** on it.
- The flared opening (no hard edge) plus a groove for a **soft silicone or foam cushion ring** spreads the load around the point instead of onto it.
- The size (`relief_d`, `relief_depth`) and position (`relief_offset`) are placeholders in `cad/hand_device.scad`. Set them from the measurements (see `docs/measurements.md`).
- The base's tendon holes moved out to R13.2 / R16.2 and the flange grew to ⌀40 to clear the pocket.

## Index knuckle: mini swashplate

- A real index MCP joint bends and straightens, **swings side to side about 20–30° when straight**, and twists a little. So the index base gets its own **mini swashplate on a 3/16" (4.76 mm) steel ball.**
- **4 tendons around it:** EXT (straighten), LUM (bend the knuckle), DI1 (swing toward the thumb), PI1 (swing toward the middle finger). FDP and FDS pass through the center to curl the finger.
- **Side swing is limited to 30° each way, max.** Two **physical stops** on the index base (thumb side and middle-finger side) catch the knuckle plate at 30°, and the **firmware limit** is the same 30°. The palm and back directions stay open so the knuckle can still bend fully.
- **Side swing narrows as the knuckle bends,** like real collateral ligaments: 30° straight, down to about 5° at full bend (firmware).
- The index now has 6 muscles, for **18 muscles total** (18 solenoid channels + 126 fiber-group channels).

## Index finger

- Three segments with **superelastic nitinol flexures** in place of hinge pins: silent, smooth, springs back.
- **Push-pull tendons:** a flexor to curl and an extensor to straighten. The flexures add a gentle spring but don't do the return on their own.

## Actuation: hybrid

- **Nitinol muscle wire** (Flexinol-type) in the forearm cuff for lifelike, silent motion.
  - Contracts about 4–5%, so roughly 200–250 mm of wire for 10 mm of pull. It runs lengthwise along the forearm, like real muscle.
  - **Thin wires in parallel** (e.g. many 0.1 mm instead of one thick one) for faster cooling. A 0.15 mm wire pulls about 230 g.
  - **Antagonist pairs** (flexor + extensor sets), like real muscles, so return doesn't wait for cooling.
  - Position sensing from the wire's own resistance.
- **One servo** for strong grip (details later).
- **Bowden cables** carry the pull through the wrist, so wrist bending doesn't change the tendon lengths.

## Many-fiber muscles: more grip heats more fibers

Every muscle's firm stage is **23 fibers of 0.05 mm (0.002") Flexinol**, 25 cm long, instead of a few thick wires. This works like real muscle recruitment: a light grip uses a few fibers, a hard grip uses all of them.

- **Why thin fiber:** a 0.05 mm fiber cools in about 0.25 s vs about 1 s for 0.10 mm, so release feels natural. Many thin fibers give the same force as a few thick wires, with finer steps.
- **Binary-weighted groups:** the 23 fibers are wired as 7 groups of **1, 2, 4, 4, 4, 4, 4**. Any count from 0 to 23 is possible with 7 switches instead of 23.
- **Taking turns:** the five 4-fiber groups rotate every 1.5 s, offset per muscle, so a held grip doesn't keep the same fibers hot. Each group cools while the others carry the load.
- **Hold duty:** once the count stops changing, the whole chain's output-enable PWMs down to 65 %. Holding a nitinol fiber takes much less power than pulling it.
- **Driver:** 16 daisy-chained TPIC6A595 power shift registers (128 open-drain outputs, 350 mA each) on one SPI bus. A 4-fiber group draws ≈230 mA. One clear pin switches every fiber off at once.
- **Sensing:** one thermistor per bundle (95 °C lockout, resumes at 70 °C) and the Hall position sensor on the yoke.
- **Handling:** fibers are fragile. Crimp each group as a set, and run each bundle in its own PTFE liner inside the coolant jacket. A snapped fiber only drops that muscle's force by about 4 %, and the app shows the working fiber count.

## Two-stage drive: solenoid + nitinol on every tendon

Like real muscle, small fast fibers handle gentle work and big strong fibers join for force.

- **Every nitinol bundle gets a solenoid partner:** a soft-iron core (430 stainless, so it won't rust in the coolant loop) inside a coil, in the forearm cuff.
- **They're joined side by side (in parallel)** at a small yoke where the tendon starts, so their forces **add**. In series, the solenoid would just stretch the cool nitinol.
- **Stage 1 (soft):** the solenoid alone handles light presses, like touching a screen, holding paper or a gentle pinch. Instant, silent, and no heat in the wire.
- **Stage 2 (firm):** when more force is needed, the nitinol sub-bundles are recruited one by one (motor-unit style) on top of the solenoid.
- **Push-pull still applies:** each antagonist (return) tendon gets the same solenoid + nitinol pair.
- **Free position sensing:** the coil's inductance changes as the core moves, so the controller knows where each tendon is.
- Pulse the solenoid (PWM) at low holding power once it's in place, to limit coil heat.
- Shield the coils and keep them away from the EMG electrodes (magnetic noise).

## Touch sensors in the fingers

- **Locations:** the index fingertip pad, the thumb tip pad, and the grip pads on every segment (index proximal and middle, thumb proximal). About 6 zones, with room for more.
- **Sensor options:**
  - **FSRs** (thin force-sensitive resistors): simple and cheap, good to start with.
  - **MEMS barometric sensors cast in silicone:** much more sensitive and natural-feeling, and they can detect slip vibration. Upgrade path.
- They sit under the TPU grip pads and the silicone skin, wired through the center channel.

## Control loop

1. His **EMG** sets the target, meaning how hard he wants to press.
2. The **solenoid** presses first, and the **touch sensors** read the real force.
3. Below target: more solenoid. Past the solenoid's limit: **recruit nitinol** sub-bundles.
4. Above target: back off (nitinol first, then solenoid). The antagonists help release.
5. **Slip reflex:** if the sensors detect sliding (vibration or a sudden force drop), grip tightens automatically.
6. Safety limits: a maximum grip force, wire temperature cutoffs, and a timeout on stage 2.

## Touch feedback: buzzers on the forearm

So he can **feel** what the fingers feel.

- **Multiple small vibration motors** (coin ERMs, or LRAs for crisper feel) inside the forearm cuff, against the skin with soft padding.
- **One buzzer per touch zone,** laid out on the forearm in the same arrangement as the fingers. Thumb zones on the thumb side, index zones beside them, tip buzzers closest to the wrist. His brain learns the map quickly.
- **Intensity follows pressure:** a light touch is a faint buzz, a hard grip is strong.
- **Patterns for events:** a quick double pulse means slip detected, a long pulse means grip locked or holding, and a distinct pattern means overheat or low battery.
- Driven from the same controller (PWM through small driver chips, e.g. DRV2605 for LRAs).
- Keep them away from the EMG electrodes. Vibration can show up as noise, so the firmware can pause the buzz for a few ms while sampling EMG.

## Fingernail lights

- A **tiny addressable RGB LED** (2020 size, e.g. SK6805-2020) sits in a pocket under each nail (index and thumb). The nail cap is printed in **clear or frosted resin**, so the whole nail glows.
- **Color follows pressure:** off at rest, then blue for a light touch, green for a medium grip, yellow for firm, and red for near max grip (also a warning).
- Extra signals: a pulsing red for overheat, an amber blink for low battery, and a quick white flash when the grip locks.
- **Off by default in "lifelike mode",** so the nails look real. He turns them on from the app.
- Wires run from the LED pocket down a small channel into the center core (modeled in `index_distal` and `thumb_distal`).

## Hidden flashlight (index fingertip)

- A **mid-power white LED** (3535 size, about 0.5–1 W, roughly 50–100 lumens) on a small aluminum heat spreader, in a pocket in the index tip.
- It shines out through a **3 mm lens at the very end of the fingertip.** A thin skin-tone silicone window over the lens hides it when off, and light passes through when on.
- **Turned on from the app** or by a gesture (e.g. a thumb double-tap on the index pad, read by the touch sensors).
- **Heat limit:** auto-dims after about 60 s at full power and has a temperature cutoff. It's close to skin and silicone.
- Powered from the forearm battery through the center channel (modeled in `index_distal`).

## Companion app (Bluetooth)

The controller is an **ESP32-S3** (Bluetooth LE + Wi-Fi) in the forearm cuff. The phone app connects over BLE.

**Toggles and settings**
- Lifelike mode (all lights off) / nail lights on / flashlight
- Forearm buzzers on/off and strength
- Slip reflex on/off
- Grip sensitivity (how much EMG = how much force) and max grip force
- Solenoid-only "gentle mode" (nitinol disabled)
- Cooling: auto / quiet / max
- Gesture setup (e.g. what a double-tap does)

**Stats and status**
- Battery %, time remaining and charge cycles
- Wire, coolant and coil temperatures
- Live pressure per touch zone (a mirror of the nail colors)
- Grip count, hours worn, peak force
- EMG signal strength per channel (helps electrode placement)

**Maintenance**
- Calibration wizard (EMG, sensors, tendon positions)
- Firmware updates over the air
- Fault log (overheat events, sensor faults, failed wires)

**Safety rule:** the app can only change settings within the firmware's hard limits. Max force and temperature cutoffs can't be overridden from the phone.

## Thumb mount (Dec 23)

- The old thumb ring faced straight out sideways, ~28° off the thumb's resting direction, so the base only touched it at one edge.
- Now the **ring is angled to the thumb's rest direction** (out, forward and slightly palmward; `thumb_frame()` in `cad/cuff_palm.scad`) and the **thumb base sits flush** on it with its 4 screws.
- It's **braced to the plate along its back-of-hand half only**, so nothing reaches into his palm.
- The 30 mm opening still sits over the bony point at the base of his thumb, under the base's relief pocket.

## Index mount (Dec 23)

- The old index pad on the plate faced up out of the back of the hand, so the finger's base had nothing to sit on.
- Now a **solid bracket** grows down from the plate's thumb-side corner into the space where his index bones were, ending in a 32 mm **mount face pointing straight down the finger** (`index_pos` in `cad/cuff_palm.scad`).
- The **index base screws onto it** (3 × M2, same pattern as before). A 14 mm tunnel through the bracket carries the tendons coming over the plate from the wrist.
- The plate's thumb-side corner is trimmed back to the mount face so the base continues the line.
- Placement: the knuckle pivot lands about 104 mm from the wrist crease, in line with his middle knuckle. Check on the try-on that the bracket clears the side of his hand where the index bones were removed.

## Rubber spine fingers (test, Dec 16)

- One continuous **TPU strip** runs through the middle of the index bones, printed in his **relaxed curve** (knuckle 40°, middle joint 38°, tip 12° to start). With the power off the finger rests in a natural curl.
- Bones stay rigid PETG and **clamp around the strip** in back/palm halves with M2 screws.
- **Side cheeks** at each joint stop sideways wobble when he pinches.
- The strip sits **2 mm toward the back** of the finger, like a real hand: the curl tendon gets about **2× the leverage** of the straighten tendon (6.4 vs 3.1 mm on the proximal bone). The rubber spring helps the weaker straighten side return the finger to rest. Push-pull pairs stay.
- Joints are thin (1.0 / 1.25 / 1.5 mm test strips) so the muscles don't fight a stiff spring.
- The thumb uses the strip only at its tip and middle joints; the base keeps the swashplate.
- Details and test steps: `docs/spine-test.md`.

## Slim cuff: shorter and lower

The first layout used big off-the-shelf parts and ran 19 cm up the forearm. The slim layout:

- **Folded fibers:** each 25 cm fiber runs back and forth 3 times over 1 mm steel pins sleeved in PTFE, in a 94 mm cassette inside the top of the cuff. This is what lets the cuff stop at 110 mm. The pins add a little friction, so the firmware's force numbers get recalibrated on the bench.
- **Battery off the arm:** in a bicep armband or shirt pocket, with a cable down the sleeve.
- **One custom board** (50 × 40 mm) instead of a stack of breakouts.
- **Solenoids:** 9 per side in slim rails instead of one big block.
- **EMG band:** the 6 sensors sit in a thin elastic sleeve band higher up the forearm, over the muscle bellies. Near the wrist the muscles are mostly tendon and the signal is weak, so this keeps the signal good while the hard cuff stays short.
- **No Peltier or heat spreader.**

The result is about half the length and half the height of the first layout.

## Cooling: silent liquid loop

- Each wire runs in a thin tube of coolant (water + glycol, or a dielectric fluid).
- A **piezo micro pump** (near silent) circulates it.
- **No Peltier** (removed Dec 16 to slim the cuff): the 0.05 mm fibers cool in about 0.25 s on their own, and the five big fiber groups take turns, so moving coolant is enough.
- A **phase-change wax buffer** (paraffin, melting around 28–35 °C) soaks up short bursts silently.
- Keep coolant around **15–20 °C**. Never below the dew point (condensation).
- Barbed fittings with clamps, and pressure-test before going near the silicone.

## Wearing it: fingerless glove + small snaps + Velcro

The palm plate sits on the **back** of the hand, so his palm and the pads of his three remaining fingers stay bare for gripping. It mounts on a thin fingerless compression glove instead of bare straps:

- **The glove** hides the edge where silicone meets skin, spreads pressure over the whole back of the hand (gentler on the bony point at the thumb base), and puts the thumb in the same spot every time. He can pull it on one-handed.
- **4 small snaps** (10 mm sew-on): the studs go in 1.2 mm pockets on the plate underside (epoxy plus thread through the 4 stitch holes), and the sockets are sewn to the glove. They locate the plate exactly.
- **Velcro patch:** sticky-back hook in a 0.8 mm recess on the plate underside, with a loop patch sewn on the glove. It stops the plate sliding sideways when he grips hard.
- **No strap on the plate** (removed Dec 23: it crossed the thumb ring). The glove snaps + Velcro patch hold it, the hinge ties it to the cuff, and the cuff's own strap sits right at the wrist.
- **Washing:** unsnap the plate and wash the glove. Keep 3 gloves in rotation.
- **First test fit:** hold the plate on his hand (or tape it), then move snap positions if needed (they are the `snaps` list in `cad/cuff_palm.scad`).
- **Still to check on him:** the plate must end about 5 mm short of his middle/ring/little knuckles, and the wrist hinge must allow full wrist bend.

## Power

- **Thermoelectric harvesting (Seebeck) was considered and rejected** as a power source. It recovers only tens of mW against watts of draw, and it resists heat flow, which fights the cooling. It might be used for trickle power to a temperature sensor or standby electronics.
- Battery savings come from the wax buffer, antagonist pairs, hold duty on the fibers, and dropping the Peltier.
- **The battery rides on his bicep** (armband) or in a shirt pocket, with a thin cable down the sleeve to an XT30(2+2) plug at the top of the cuff. Pulling the plug makes every muscle go limp, which is the safe state.

## Safety

- Muscle wire runs at **70–90 °C**. Keep it in PTFE tubes with an air or foam gap from the skin and the silicone.
- Firmware thermal cutoff and current limit.
- Keep straps and hard edges off the **scar** on the back of the hand and the **callused middle knuckle** (see `scans/photos-2026-12-14/NOTES.md`).
- Vent heat away from the arm.

## Assembly and test order

Everything is designed now: mechanics, electronics, firmware and app. This is the order to assemble and test it, so each layer is proven before the next goes on.

1. Fit: palm plate, forearm cuff, fixed thumb
2. Motion: swashplate thumb and flexure index, pulled by hand or by a test servo
3. Nitinol wires + antagonist pairs
4. Cooling loop (pump, then wax)
5. Silicone skin
6. EMG control
7. Solenoid stage, touch sensors and forearm buzzers (sensors and buzzers can be tested early on the bench)
8. Nail lights, flashlight and the companion app


## Thumb ring strength (Dec 24)
Ring is 6 mm thick, 46 mm OD, 36 mm opening (clears the base's tendon holes at r13.2/r16.2), with four solid lugs at the screw positions so each M2.5 screw gets 6 mm of thread. Index bracket gets the base's four outer tendon holes, angled inward into the d14 tunnel. Supports: 1 interface layer at 0.6 spacing, 0.8 mm XY gap, 0.6 mm organic tips.


## Comfort / pressure relief (Dec 24, from photos)
- Scar pad at the old index knuckle (back of hand, ~90 mm from wrist, ~15 mm thumb-side of centre): 30 mm pocket, 2 mm deep, soft two-step edge. Plate wall bulges outward there so it stays 2.4 mm thick.
- Scar line from that pad back to the wrist, curving to the thumb side: 11 mm channel, same depth.
- All plate edges (except where the plate runs into the thumb web/bracket) step up 0.5 mm at 3 mm in and 1 mm at 1.5 mm in, so no hard edge presses skin.
- Thumb mound / extra skin: ring raised 3 mm (thumb_lift) and 36 mm open bore; thumb base pocket now 16 mm wide x 6 mm deep with a 2.3 mm flare (max size before the tendon holes).
- Thumb-side wrist snap moved from 20 deg to 5 deg, off the scar line.
- All spot positions are estimates from photos: adjust callus_pos / scar_path after the try-on.


## Grip lock: holding a hammer (Dec 24)
Nitinol can't make hammer-grip force (fingertip ~150-250 g; a real grip is 30-50x that). So heavy holds are done by a **lock**, not more muscle. All of it sits on the back of the cuff at the wrist, under the sleeve: the hand looks and moves the same.

- **4 channels:** thumb flexor (FPL), thumb adductor, index FDP, index FDS.
- **Each channel:** the yoke line and the finger line are wound on one drum (opposite ways, 6 mm radius, 1:1). An HF0612 one-way roller clutch is pressed in the drum; its inner race is a 6 mm D-shaft with a steel 12-tooth gear on the end.
- **Unlocked:** gear free, drum turns both ways: normal hand.
- **Locked:** a lock-bar tooth drops into each gear. Fingers can still **close** (clutch free-wheels) but can't be pulled **open**. Load path: line -> drum -> steel clutch -> shaft -> gear -> bar -> housing. No power, no heat, silent.
- **Push-push latch** (pen-click): one tap of a small solenoid locks, the next releases. The bar top is also a button he can press through his sleeve (manual release, always works with no power).
- **Rating:** 150 N per line = 0.9 N*m, half the clutch's 1.76 N*m. About 1 kg+ held at each fingertip, on top of his own three fingers doing the main squeeze.
- **Control (firmware to add):** lock = squeeze and hold firm for ~1 s (buzzer double-tap confirms); release = open gesture / extensor burst, the button, or automatically if the extensors fire hard for 0.5 s. Safety: a powered release must always be possible and the manual button always works.
- **Lines:** 0.8 mm Dyneema from yoke to drum to finger; the nitinol never sees the hammer load.
- **Still to check:** finger bones, M2 screws and the TPU spine under 150 N line pull and hammer shock; clutch seat stiffness in PETG.

### Bench test first (print/GRIPLCK1.gcode)
One channel: housing with a fixed catch tooth + drum. Press the HF0612 into the drum (vise, flat faces, arrow on the clutch pointing the right way), slide in a 24 mm shaft, set-screw the gear under the catch tooth. Screw the plate to a bench, tie a line on a groove and wind it 3/4 turn.
1. Pull the line one way: it should spin free (closing direction).
2. Hang weight on it the other way: add up to 15 kg (a bucket of water). It should hold with no creep for 5 minutes.
3. If it slips or the drum cracks: note the weight; next version gets a steel sleeve for the clutch.


## Clearance check with real parts (Dec 24)
Swept the actual STLs with mesh booleans (manifold3d). Index: knuckle + spine + TPU, curl -20/0/30/60/90 x side swing -30/0/+30 vs plate: 0 contact. Thumb: swashplate + proximal + distal, tilt 0/15/30 in 8 directions x tip 0/45/80 vs plate and index base: swashplate hit the plate beside the ring by up to 166 mm3 (even 41 mm3 at rest). Fix: cad/thumb_swash_clearance.stl = union of the swashplate at 0-30 deg tilt every 15 deg, scaled 1.1 about the ball (~1.5 mm), subtracted from the plate (removes ~0.8 cm3, plate stays one piece). Re-check: 0 contact. Wrist hinge: plate + mounted parts rotated about the pin vs cuff + grip lock: clear from 80 deg flexion to 70 deg extension (touches the lock box at 75+ deg back).


## Thumb mount v2 (Dec 25)
![thumb mount](thumb-mount.png)

Checked the swashplate, base and PALMPLT10 plate against each other. v1 did not mount:
1. The base post ran into the solid plastic under the swashplate's ball socket (173 mm3 overlap even with the thumb straight). The Dec 24 clearance check skipped this pair.
2. The two braces on the plate rise up to 5.7 mm in front of the ring face, so the base flange could not seat (629 mm3 overlap).
3. The thumb segment had a round bottom and nothing to screw it to the swashplate.

Fix: 8 mm ball stud with a hex foot, held by an M3 flat-head screw from the pocket side; keeper ring under the ball; two M2 screws through keeper and swashplate into a flat foot on the thumb; 6 mm spacer and notched base shaped around the braces. `tools/thumb_mount.py` builds the spacer and runs the check: 0 overlap at 0, 10, 20 and 30 degrees in 24 directions. The tightest gap at full tilt is 0.2 mm, at the base post.

Limits:
- 3 screws, not 4: the one by the index bracket is blocked.
- The spacer puts the thumb 6 mm further out. The next plate should have a flat ring face with braces behind it, and no spacer.
- Tendon routing is not solved. Four of the 12 straight tendon paths behind the ring run into the plate, and the index tendon tunnel comes out at the thumb ring. Needs a proper route before the next plate.
- The printed ball is for fit and motion only. Not for hammer loads.

Print result (Dec 26): THUMBFT1 came out clean, but one upright ball stud snapped at the neck (0.7 mm wall, split between layers). `ball_stud_flat` prints lying down instead (BALLSTUD.gcode).
