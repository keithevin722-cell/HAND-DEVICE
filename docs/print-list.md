# Print list (CR-6 SE, Inland PETG+ unless noted)

Auto-level from the touchscreen before each print. All files are in `print/`.

| Order | File | What | Time | Notes |
|---|---|---|---|---|
| 1 | PALMPLT10.gcode | Palm plate (fit test) | ~7 h 50 m | Current plate (clean tendon slots in the thumb ring) |
| 2 | THUMBFT1.gcode | Thumb mount v2: spacer, base, swashplate, thumb segment, 2 ball studs, 2 keeper rings | ~2 h 50 m | Fits the PALMPLT10 plate. Replaces those parts in HANDPRT1 |
| 2a | BALLSTUD.gcode | 4 ball studs, printed lying down | under 30 m | Stronger than the upright ones in THUMBFT1, one of which snapped at the neck |
| 2b | HANDPRT2.gcode | Index base, index knuckle, thumb tip | ~1 h 36 m | Skip if HANDPRT1 is already printed: these three are unchanged |
| 3 | SPINEBN1.gcode | 8 bone halves for the index spine test finger | ~37 m | No supports |
| 4 | SPINETPU.gcode | 3 rubber spine strips (soft / medium / stiff) | ~22 m | **TPU 95A**, not PETG. Prints slow; feed gently |
| 5 | GRIPLCK1.gcode | Grip lock one-channel bench test | ~1 h 20 m | Test once the clutch, shaft and gear arrive |
| 6 | GRIPBOX1.gcode | Full 4-channel grip lock: housing, bar, 4 drums | ~2 h 17 m | Provisional: drums may change after the bench test |
| 7 | CUFFPL1.gcode | Cuff, palm half | ~4 h 30 m | Fit check on his forearm |
| 8 | CUFFBK1.gcode | Cuff, back half (rails, electronics deck) | ~13 h 50 m | Printed elbow-end down |

Total about 35 h and ~190 g of PETG plus a few grams of TPU.

Fit-dependent parts (plate, cuff) may change after the try-on; finger and lock parts don't depend on his fit.
