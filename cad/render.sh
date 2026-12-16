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
R thumb_base_bottom thumb_base "" "150,0,25" ""
R thumb_base_cut    thumb_base "-D cut=true" "90,0,90" "--render"
R index_knuckle_top    index_knuckle "" "45,0,25"  ""
R index_knuckle_bottom index_knuckle "" "145,0,25" ""
R index_knuckle_cut    index_knuckle "-D cut=true" "90,0,90" "--render"
R index_base_top       index_base "" "55,0,25"  ""
R index_base_bottom    index_base "" "145,0,25" ""
R index_base_cut       index_base "-D cut=true" "90,0,90" "--render"
R assembly          assembly   "" "72,0,330" ""
RC() { timeout 500 xvfb-run -a openscad -q -D "part=\"$2\"" $3 --render --autocenter --viewall --imgsize=1600,1000 --colorscheme=Tomorrow --camera=0,0,0,$4,0 -D standins=true -o $OUT/$1.png cad/cuff_palm.scad; }
RC cuff_back     cuff_back  "-D lay=true" "55,0,20"
RC cuff_palmside cuff_palm  "-D lay=true" "125,0,20"
RC cuff_plate    palm_plate ""            "60,0,140"
python3 cad/compose.py
