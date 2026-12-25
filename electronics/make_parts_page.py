#!/usr/bin/env python3
"""Build docs/site/parts.html and the site's budget bars from electronics/bom.csv."""
import csv, html, re, pathlib
from collections import OrderedDict

ROOT = pathlib.Path(__file__).resolve().parent.parent
rows = list(csv.DictReader(open(ROOT / "electronics/bom.csv")))
total = sum(float(r["Total USD"] or 0) for r in rows)
secs = OrderedDict()
for r in rows:
    secs.setdefault(r["Section"], []).append(r)
sec_tot = {s: sum(float(r["Total USD"] or 0) for r in v) for s, v in secs.items()}
e = html.escape

def row(r):
    link = f'<a href="{e(r["Link"])}" target="_blank" rel="noopener">{e(r["Vendor"])}</a>' if r["Link"] else e(r["Vendor"])
    note = f'<small>{e(r["Notes"])}</small>' if r["Notes"] else ""
    return (f'<tr><td class="q">{r["Qty"]}</td><td><b>{e(r["Part"])}</b><small>{e(r["Part number / spec"])}</small></td>'
            f'<td>{e(r["What it\'s for"])}{note}</td><td class="n">${float(r["Unit USD"] or 0):,.2f}</td>'
            f'<td class="n"><b>${float(r["Total USD"] or 0):,.2f}</b></td><td>{link}</td></tr>')

body = "".join(
    f'<section><h2>{e(s)} <span>${sec_tot[s]:,.0f}</span></h2><div class="tw"><table>'
    '<thead><tr><th>Qty</th><th>Part</th><th>What it\'s for</th><th class="n">Each</th><th class="n">Total</th><th>Buy</th></tr></thead>'
    f'<tbody>{"".join(row(r) for r in v)}</tbody></table></div></section>'
    for s, v in secs.items())

page = f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Hand device parts list</title>
<link href="https://fonts.googleapis.com/css2?family=Archivo:wght@400;600;800&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light dark;--bg:light-dark(#fff,#10161d);--ink:light-dark(#141a21,#e9eef3);--mute:light-dark(#5a6672,#9aa8b5);--blue:light-dark(#1d3557,#9cc0ec);--or:#f28c28;--line:light-dark(#dde4ea,#2a3542);--band:light-dark(#eef3f8,#18212b)}}
*{{box-sizing:border-box;min-width:0}}body{{margin:0;background:var(--bg);color:var(--ink);font:15px/1.5 Archivo,system-ui,sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:clamp(20px,4vw,48px) max(5vw,16px)}}
h1{{font-size:clamp(30px,5vw,48px);font-weight:800;margin:.2em 0}}h2{{font-size:22px;margin:32px 0 8px;display:flex;justify-content:space-between;border-bottom:3px solid var(--or);padding-bottom:4px}}h2 span{{color:var(--mute)}}
a{{color:var(--blue);font-weight:600}}.tot{{font-size:20px}}.tot b{{font-size:34px}}
.tw{{overflow-x:auto}}table{{width:100%;border-collapse:collapse;min-width:720px}}th{{text-align:left;font-size:13px;color:var(--mute);padding:6px 8px}}
td{{padding:9px 8px;border-top:1px solid var(--line);vertical-align:top}}td small{{display:block;color:var(--mute);font-size:13px}}
.n{{text-align:right;white-space:nowrap}}.q{{font-weight:800;text-align:center}}tbody tr:hover{{background:var(--band)}}
.note{{background:var(--band);border-left:4px solid var(--or);padding:10px 14px;margin:16px 0}}
</style></head><body><main>
<a href="index.html">← Back to the project page</a>
<h1>Parts list</h1>
<p class="tot">Full build: <b>${total:,.0f}</b> · {len(rows)} line items</p>
<div class="note">Prices were checked in December 2026 and change often. Items marked approximate or generic can be bought from any supplier. The biggest cost is the nitinol fiber (about 104 m for 414 fibers); a bulk spool quote from Dynalloy should bring that down a lot. The same list is in the repo as <a href="https://github.com/keithevin722-cell/HAND-DEVICE/blob/main/electronics/bom.csv">bom.csv</a>.</div>
{body}
</main></body></html>"""
(ROOT / "docs/site/parts.html").write_text(page)

# budget bars on the project page
labels = {"Muscles":"Nitinol fiber + solenoids","EMG":"Muscle sensors (EMG)","Cooling":"Cooling (pump + wax)","Materials":"Filament, silicone, resin",
          "Drive":"Fiber + solenoid drivers","Power":"Battery + power","Touch":"Touch sensors","Feedback":"Buzzers","Sensing":"Position + temperature",
          "Wiring":"Wiring","Mechanical":"Hardware","Control":"Controller","Lights":"Nail lights + flashlight","Glove":"Glove + snaps + Velcro"}
mx = max(sec_tot.values())
bars = "".join(f'<li><span>{labels.get(s,s)}</span><div class="eb"><i style="width:{round(100*v/mx)}%"></i></div><b>${v:,.0f}</b></li>'
               for s, v in sorted(sec_tot.items(), key=lambda kv: -kv[1]))
idx = ROOT / "docs/site/index.html"
t = idx.read_text()
t = re.sub(r'Parts budget: about \$[\d,]+', f'Parts budget: about ${total:,.0f}', t)
t = re.sub(r'<ul class="ecost">.*?</ul>', f'<ul class="ecost">{bars}</ul>', t, flags=re.S)
idx.write_text(t)
print(f"parts.html: {len(rows)} items, ${total:,.0f}")
