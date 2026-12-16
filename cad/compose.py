"""Crop raw renders, recolor the --render cutaways to match, and build labeled
3-view sheets per part into docs/renders/<part>.png."""
from PIL import Image, ImageChops, ImageDraw, ImageFont
import colorsys, os

RAW = "docs/renders/raw"
OUT = "docs/renders"
FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 30)
SMALL = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 24)
ORANGE_H = 22 / 360

def crop(im, pad=40):
    im = im.convert("RGB")
    bg = Image.new("RGB", im.size, im.getpixel((0, 0)))
    b = ImageChops.difference(im, bg).convert("L").point(lambda v: 255 if v > 12 else 0).getbbox()
    if not b:
        return im
    return im.crop((max(0, b[0] - pad), max(0, b[1] - pad), min(im.width, b[2] + pad), min(im.height, b[3] + pad)))

def recolor(im):
    """Shift the teal CGAL render color to the printed-part orange, keep shading."""
    bg = im.getpixel((0, 0))
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b = px[x, y]
            if abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2]) < 18:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if 0.35 < h < 0.62 and s > 0.15:       # teal faces
                nr, ng, nb = colorsys.hsv_to_rgb(ORANGE_H, min(1, s * 1.6 + 0.2), min(1, v * 1.15))
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255))
            elif 0.1 < h < 0.2 and s > 0.3:        # yellow cut faces -> lighter orange
                nr, ng, nb = colorsys.hsv_to_rgb(30 / 360, 0.55, min(1, v))
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255))
    return im

def load(name):
    im = Image.open(f"{RAW}/{name}.png").convert("RGB")
    im = crop(im)
    if name.endswith("_cut") or name.startswith("cuff_"):
        im = recolor(im)
    return im

def sheet(part, title, views, note):
    panels = [load(f"{part}_{v}") for v, _ in views]
    W, ph = 1800, 520
    canvas = Image.new("RGB", (W, ph + 150), (248, 249, 251))
    d = ImageDraw.Draw(canvas)
    d.text((30, 22), title, font=FONT, fill=(20, 26, 33))
    d.text((30, 62), note, font=SMALL, fill=(90, 102, 114))
    cw = W // len(panels)
    for i, (im, (_, label)) in enumerate(zip(panels, views)):
        im.thumbnail((cw - 30, ph - 40))
        x = i * cw + (cw - im.width) // 2
        canvas.paste(im, (x, 110 + (ph - 40 - im.height) // 2))
        d.text((i * cw + cw // 2, ph + 105), label, font=SMALL, fill=(29, 53, 87), anchor="mm")
    canvas.save(f"{OUT}/{part}.png")

finger_views = [("back", "Back: knuckle"), ("palm", "Palm side: grip-pad pocket"), ("cut", "Cutaway: tendon tubes, ribs")]
sheet("index_proximal", "Index · proximal segment", finger_views, "45 mm · hollow shell · flexor + extensor guide tubes · flexure slots at both joints")
sheet("index_middle", "Index · middle segment", finger_views, "26 mm · knuckle bulge · pin holes hold the nitinol flexure strips")
sheet("index_distal", "Index · fingertip", [("back", "Back: nail bed (clear nail, LED below)"), ("palm", "Tip end: hidden flashlight lens"), ("cut", "Cutaway: flashlight + nail LED pockets")], "22 mm · nail LED · hidden flashlight in the tip · tendons anchor inside")
sheet("thumb_proximal", "Thumb · proximal segment", finger_views, "32 mm · mounts on the swashplate · push-pull tendon tubes")
sheet("thumb_distal", "Thumb · tip", [("back", "Back: nail bed (clear nail, LED below)"), ("palm", "Pad: fingerprint ridges"), ("cut", "Cutaway: LED pocket, tendon anchor")], "28 mm · rounded tip")
sheet("swashplate", "Swashplate", [("top", "Top: numbered points 1-12"), ("bottom", "Underside: stiffening ribs"), ("cut", "Cutaway: ball socket, angled holes")], "30 mm · two tendon rings · holes tilted ±12° for thumb roll · snap-fit ball cup")
sheet("thumb_base", "Thumb base", [("top", "Top: ball stud, gussets"), ("bottom", "Underside: relief pocket over the bony point"), ("cut", "Cutaway: relief pocket, insert pocket")], "Mounts to the palm plate · countersunk relief clears the bony point · 12 PTFE liner holes · 1/4\" steel ball")

sheet("index_knuckle", "Index knuckle · mini swashplate", [("top", "Top: EXT / LUM / DI1 / PI1 points"), ("bottom", "Underside: ball socket, snap slits"), ("cut", "Cutaway: socket + center pass-through")], "20 mm · 4 tendons bend the knuckle and swing the finger side to side · 3/16\" steel ball")
sheet("index_base", "Index base", [("top", "Top: ball stud + 30° side stops"), ("bottom", "Underside: countersunk screws"), ("cut", "Cutaway: stud insert, liner holes")], "Mounts in the palm plate · 4 liner holes + 2 for FDP/FDS")

sheet("cuff", "Forearm cuff + palm plate (placeholder shapes)", [("back", "Back half (slim): custom board, folded fibers, 9 solenoids per side"), ("palmside", "Palm half: 6 buzzer pockets (EMG moved to a band higher up)"), ("plate", "Palm plate: thumb + index mounts")], "Real shapes come from his scans · every bay is sized for the real parts so the layout can be test-fitted now")

a = crop(Image.open(f"{RAW}/assembly.png"))
a.thumbnail((1800, 1100))
a.save(f"{OUT}/assembly.png")
print("composed")
