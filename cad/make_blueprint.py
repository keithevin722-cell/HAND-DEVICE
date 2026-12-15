"""Generate docs/blueprint-v0.svg from the same placeholder dimensions as hand_device.scad.
Run: python3 cad/make_blueprint.py   (update the numbers here when measurements arrive)"""
import math

S = 9.0  # px per mm
index = [("Proximal", 45, 19, 17.5), ("Middle", 26, 17.5, 16.5), ("Distal", 22, 16.5, 14)]
thumb = [("Proximal", 32, 21, 20), ("Distal", 28, 20, 17)]
swash_d, swash_t, rings, n, ball = 30, 4.5, (12, 8.5), 6, 6.35
BG, LN, DIM, TX = "#123a63", "#e8f1fb", "#9fd0ff", "#ffffff"
out = []
add = out.append

def text(x, y, s, size=13, anchor="start", w=400, fill=TX):
    add(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" font-weight="{w}" text-anchor="{anchor}" fill="{fill}">{s}</text>')

def hdim(x0, x1, y, label):
    add(f'<line x1="{x0:.1f}" y1="{y}" x2="{x1:.1f}" y2="{y}" stroke="{DIM}" stroke-width="1.2" marker-start="url(#a)" marker-end="url(#a)"/>')
    text((x0 + x1) / 2, y - 5, label, 12, "middle", fill=DIM)

def vdim(x, y0, y1, label):
    add(f'<line x1="{x}" y1="{y0:.1f}" x2="{x}" y2="{y1:.1f}" stroke="{DIM}" stroke-width="1.2" marker-start="url(#a)" marker-end="url(#a)"/>')
    text(x + 6, (y0 + y1) / 2 + 4, label, 12, fill=DIM)

def finger(x, y, segs, title):
    text(x, y - segs[0][2]*S/2 - 52, title, 18, w=700)
    cx = x
    gap = 6
    for i, (name, L, w0, w1) in enumerate(segs):
        tip = i == len(segs) - 1
        x1 = cx + L * S
        h0, h1 = w0 * S / 2, w1 * S / 2
        if tip:
            add(f'<path d="M{cx:.1f} {y-h0:.1f} L{x1-h1:.1f} {y-h1:.1f} A{h1:.1f} {h1:.1f} 0 0 1 {x1-h1:.1f} {y+h1:.1f} L{cx:.1f} {y+h0:.1f} Z" fill="none" stroke="{LN}" stroke-width="1.6"/>')
        else:
            add(f'<path d="M{cx:.1f} {y-h0:.1f} L{x1:.1f} {y-h1:.1f} L{x1:.1f} {y+h1:.1f} L{cx:.1f} {y+h0:.1f} Z" fill="none" stroke="{LN}" stroke-width="1.6"/>')
        # inner wall (hidden line)
        wl = 1.6 * S
        add(f'<path d="M{cx+wl:.1f} {y-h0+wl:.1f} L{x1-wl-(h1 if tip else 0):.1f} {y-h1+wl:.1f} L{x1-wl-(h1 if tip else 0):.1f} {y+h1-wl:.1f} L{cx+wl:.1f} {y+h0-wl:.1f} Z" fill="none" stroke="{LN}" stroke-width=".8" stroke-dasharray="4 3"/>')
        # tendon lines: flexor (palm, bottom) & extensor (back, top)
        for s, lab in ((-1, "ext"), (1, "flex")):
            yy = y + s * h0 * 0.6
            add(f'<line x1="{cx-gap:.1f}" y1="{yy:.1f}" x2="{x1 - (h1 if tip else -gap):.1f}" y2="{yy:.1f}" stroke="#ffb27a" stroke-width="1" stroke-dasharray="6 3"/>')
        hdim(cx, x1, y - h0 - 14, f"{L}")
        text((cx + x1) / 2, y + h0 + 22, name, 12, "middle")
        text((cx + x1) / 2, y + h0 + 38, f"⌀ {w0} → {w1}", 11, "middle", fill=DIM)
        # flexure joint marker
        if not tip:
            add(f'<rect x="{x1+1:.1f}" y="{y-3.5:.1f}" width="{gap*S/4-2:.1f}" height="7" fill="#ffb27a"/>')
        cx = x1 + gap
    text(x, y + segs[0][2]*S/2 + 66, "Orange dashed = tendon paths (ext = extensor, back · flex = flexor, palm). Orange block = nitinol flexure joint.", 11, fill=DIM)

def swashplate(cx, cy):
    r = swash_d / 2 * S
    text(cx - r, cy - r - 30, "Swashplate · top view", 18, w=700)
    add(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{LN}" stroke-width="1.6"/>')
    add(f'<circle cx="{cx}" cy="{cy}" r="{(ball+5)/2*S}" fill="none" stroke="{LN}" stroke-width="1"/>')
    add(f'<circle cx="{cx}" cy="{cy}" r="{ball/2*S}" fill="none" stroke="{LN}" stroke-width="1" stroke-dasharray="4 3"/>')
    for k, rr in enumerate(rings):
        add(f'<circle cx="{cx}" cy="{cy}" r="{rr*S}" fill="none" stroke="{DIM}" stroke-width=".7" stroke-dasharray="2 4"/>')
        for i in range(n):
            a = math.radians(i * 360 / n + k * 180 / n)
            x, y = cx + rr * S * math.cos(a), cy - rr * S * math.sin(a)
            add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{1.5*S/2+1:.1f}" fill="#ffb27a"/>')
    hdim(cx - r, cx + r, cy + r + 24, f"⌀ {swash_d}")
    add(f'<line x1="{cx}" y1="{cy}" x2="{cx + rings[0]*S*math.cos(0):.1f}" y2="{cy}" stroke="{DIM}" stroke-width="1"/>')
    text(cx + r + 24, cy - 30, f"Outer ring R{rings[0]} · 6 pts", 12, fill=DIM)
    text(cx + r + 24, cy - 12, f"Inner ring R{rings[1]} · 6 pts, offset 30°", 12, fill=DIM)
    text(cx + r + 24, cy + 6, "12 tendon points, ⌀1.5", 12, fill=DIM)
    text(cx + r + 24, cy + 24, "Holes tilted ±12° (alternating)", 12, fill=DIM)
    text(cx + r + 24, cy + 42, "→ differential pull rolls the thumb", 12, fill=DIM)
    text(cx + r + 24, cy + 60, f"Ball socket ⌀{ball} (1/4\" steel ball)", 12, fill=DIM)
    text(cx + r + 24, cy + 78, f"Thickness {swash_t}", 12, fill=DIM)

def thumb_base(x, y):
    text(x, y - 175, "Thumb base · side section", 18, w=700)
    fl, ft, pw, ph = 40, 3, 12, 11
    relief_d, depth, flare = 14, 4.5, 3
    fw = fl * S
    cx = x + fw / 2
    # flange + tapered post
    add(f'<rect x="{x:.1f}" y="{y-ft*S:.1f}" width="{fw:.1f}" height="{ft*S:.1f}" fill="none" stroke="{LN}" stroke-width="1.6"/>')
    cone = (relief_d + 2*flare + 3) * S / 2
    add(f'<path d="M{cx-cone:.1f} {y-ft*S:.1f} L{cx-pw*S/2:.1f} {y-(depth+2.5)*S:.1f} L{cx-pw*S/2:.1f} {y-ph*S:.1f} L{cx+pw*S/2:.1f} {y-ph*S:.1f} L{cx+pw*S/2:.1f} {y-(depth+2.5)*S:.1f} L{cx+cone:.1f} {y-ft*S:.1f}" fill="none" stroke="{LN}" stroke-width="1.6"/>')
    add(f'<circle cx="{cx:.1f}" cy="{y-ph*S-ball/2*S+2:.1f}" r="{ball/2*S:.1f}" fill="none" stroke="{LN}" stroke-width="1.6"/>')
    # relief pocket (hidden lines): flared opening, straight wall, dome top
    o, r = (relief_d/2 + flare) * S, relief_d/2 * S
    wall_top = y - (depth - relief_d*0.18) * S
    add(f'<path d="M{cx-o:.1f} {y:.1f} L{cx-r:.1f} {y-flare*0.8*S:.1f} L{cx-r:.1f} {wall_top:.1f} Q{cx:.1f} {y-(depth+relief_d*0.18)*S:.1f} {cx+r:.1f} {wall_top:.1f} L{cx+r:.1f} {y-flare*0.8*S:.1f} L{cx+o:.1f} {y:.1f}" fill="#ffb27a" fill-opacity=".18" stroke="#ffb27a" stroke-width="1.4" stroke-dasharray="5 3"/>')
    hdim(x, x + fw, y + 26, f"⌀ {fl} flange")
    hdim(cx - r, cx + r, y + 54, f"⌀ {relief_d} pocket")
    vdim(x + fw + 16, y - depth*S, y, f"{depth} deep")
    tx = x + fw + 100
    text(tx, y - ph*S - 20, "Underside relief pocket (orange):", 13, w=700, fill="#ffb27a")
    text(tx, y - ph*S - 2, "clears the bony point, no pressure on it", 12, fill=DIM)
    text(tx, y - ph*S + 16, f"Countersunk opening, {flare} mm flare, domed top", 12, fill=DIM)
    text(tx, y - ph*S + 34, "Groove around it for a soft cushion ring", 12, fill=DIM)
    text(tx, y - ph*S + 52, "Size and position are placeholders: measure the bump", 12, fill=DIM)
    text(tx, y - ph*S + 82, "12 PTFE-liner holes ⌀2.4 at R13.2 / R16.2", 12, fill=DIM)
    text(tx, y - ph*S + 100, "4 × M2.5 countersunk screws to palm plate", 12, fill=DIM)

W, H = 1400, 1320
add(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" font-family="Archivo, Arial, sans-serif">')
add(f'<defs><marker id="a" viewBox="0 0 10 10" refX="5" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0 2 L10 5 L0 8 Z" fill="{DIM}"/></marker>'
    f'<pattern id="g" width="20" height="20" patternUnits="userSpaceOnUse"><path d="M20 0 L0 0 0 20" fill="none" stroke="#ffffff" stroke-opacity=".06"/></pattern></defs>')
add(f'<rect width="{W}" height="{H}" fill="{BG}"/><rect width="{W}" height="{H}" fill="url(#g)"/>')
add(f'<rect x="16" y="16" width="{W-32}" height="{H-32}" fill="none" stroke="{LN}" stroke-width="2"/>')
finger(70, 190, index, "Index finger · side view")
finger(70, 560, thumb, "Thumb · side view")
swashplate(240, 960)
thumb_base(600, 1060)
# title block
tx, ty = W - 430, H - 130
add(f'<rect x="{tx}" y="{ty}" width="400" height="100" fill="none" stroke="{LN}" stroke-width="1.5"/>')
text(tx + 14, ty + 28, "HAND-DEVICE · Draft parts v0", 16, w=700)
text(tx + 14, ty + 50, "Units: mm · Scale: 9 px = 1 mm on screen", 12, fill=DIM)
text(tx + 14, ty + 70, "PLACEHOLDER SIZES (typical adult hand)", 12, w=700, fill="#ffb27a")
text(tx + 14, ty + 88, "Replace with real measurements before printing", 12, fill=DIM)
add("</svg>")
open("docs/blueprint-v0.svg", "w").write("\n".join(out))
print("wrote docs/blueprint-v0.svg")
