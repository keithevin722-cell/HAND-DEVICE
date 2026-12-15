#!/usr/bin/env bash
# Renders detailed views of every part into docs/renders/ (needs openscad + xvfb-run + python3-pil)
set -e
cd "$(dirname "$0")/.."
OUT=docs/renders/raw; mkdir -p $OUT
R() { # name part extra-args camera mode
  timeout 300 xvfb-run -a openscad -q -D "part=\"$2\"" $3 --autocenter --viewall --imgsize=1800,1300 \
    --colorscheme=Tomorrow --camera=0,0,0,$4,0 $5 -o $OUT/$1.png cad/hand_device.scad
}
for p in index_proximal index_middle index_distal thumb_proximal thumb_distal; do
  R ${p}_back  $p "-D lay=true" "62,0,200" ""
  R ${p}_palm  $p "-D lay=true" "62,0,20"  ""
  R ${p}_cut   $p "-D lay=true -D cut=true" "155,0,0" "--render"
done
R swashplate_top    swashplate "" "40,0,25"  ""
R swashplate_bottom swashplate "" "140,0,25" ""
R swashplate_cut    swashplate "-D cut=true" "75,0,90" "--render"
R thumb_base_top    thumb_base "" "55,0,25"  ""
R thumb_base_bottom thumb_base "" "135,0,25" ""
R thumb_base_cut    thumb_base "-D cut=true" "75,0,90" "--render"
R assembly          assembly   "" "72,0,330" ""
python3 cad/compose.py
