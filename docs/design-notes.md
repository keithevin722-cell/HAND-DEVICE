# Design notes

Concept drawing: [design-concept.svg](design-concept.svg)

Goal: **as lifelike as possible**, in both looks and motion. Ideas are listed with the reasons behind them, so they can be revisited later.

> **Design rule: push-pull on every muscle.** Every motion gets an antagonist pair, one set to pull and one set to pull back, just like real muscles. No movement relies on a spring or gravity alone to return. This covers every swashplate rod, every thumb joint and every index joint.

## Thumb: swashplate on a ball joint

- A **ball joint** at the old CMC location (the base of the thumb) is the pivot.
- The thumb base is a **swashplate** with **3 pushrods at 120°**. Moving them in different amounts tilts the thumb in any direction: across the palm, out, up, and every blend in between.
- **Thumb roll (opposition):** either use a 3-link spherical mechanism (angled ball links, so differential motion also rotates the plate), or build the roll into the thumb mount so it rolls as it tilts toward the fingers.
- The real joint for reference: the thumb CMC is a saddle joint, modeled in biomechanics as two **offset, non-perpendicular axes**. That geometry is what makes the natural roll.
- Use a metal ball (RC ball link) in a printed nylon socket to cut wear.
- The silicone skin needs a **loose fold** over the thumb base.
- MCP and IP: hinges that curl together, each with a flexor/extensor pair.
- **Each of the 3 swashplate rods is driven push-pull** by its own antagonist wire set, so the thumb is actively held in every position.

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

## Cooling: silent liquid loop

- Each wire runs in a thin tube of coolant (water + glycol, or a dielectric fluid).
- A **piezo micro pump** (near silent) circulates it.
- A **Peltier** cold plate chills the coolant, **only under heavy use** (it draws 1–3 A and is inefficient).
- The Peltier hot side goes into a **flat aluminum heat spreader** on the outside of the cuff. No fan.
- A **phase-change wax buffer** (paraffin, melting around 28–35 °C) soaks up short bursts silently.
- Keep coolant around **15–20 °C**. Never below the dew point (condensation).
- Barbed fittings with clamps, and pressure-test before going near the silicone.

## Power

- **Thermoelectric harvesting (Seebeck) was considered and rejected** as a power source. It recovers only tens of mW against watts of draw, and it resists heat flow, which fights the cooling. It might be used for trickle power to a temperature sensor or standby electronics.
- Battery savings come from the wax buffer, antagonist pairs, and running the Peltier on demand.

## Safety

- Muscle wire runs at **70–90 °C**. Keep it in PTFE tubes with an air or foam gap from the skin and the silicone.
- Firmware thermal cutoff and current limit.
- Keep straps and hard edges off the **scar** on the back of the hand and the **callused middle knuckle** (see `scans/photos-2026-12-14/NOTES.md`).
- Vent heat away from the arm.

## Build order

1. Fit: palm plate, forearm cuff, fixed thumb
2. Motion: swashplate thumb and flexure index, pulled by hand or by a test servo
3. Nitinol wires + antagonist pairs
4. Cooling loop (pump, then wax, then Peltier)
5. Silicone skin
6. EMG control
