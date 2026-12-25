// HAND-DEVICE: forearm cuff + palm plate (v1 placeholder shells)
// The real shapes come from his scans. These carry every electronics bay at the
// right size so the layout can be checked and the boards test-fitted now.
// Units: mm.  Parts: cuff_back, cuff_palm, palm_plate, cuff_assembly
part = "cuff_assembly";
lay = false;   // render helper: lay the cuff horizontal
standins = false; // show battery cells / boards / solenoids (set false when exporting STL)

/* [Forearm (placeholder sizes, replace from measurements)] */
cuff_len   = 110;      // slim cuff: stops ~11 cm up the forearm (was 190)
wrist_wh   = [60, 44];    // width, height of the forearm just above the wrist
elbow_wh   = [72, 54];    // width, height at the top end of the cuff (110 mm up)
shell      = 2.4;
gap        = 3;           // foam liner thickness inside the shell

/* [Palm plate] */
palm_w = 62; palm_r = 46;                // width, curvature radius
knuckle_dist = 104;  // wrist crease -> middle-finger knuckle, back of hand (measured with tape, Dec 15: ~4.1 in)
knuckle_gap  = 5;    // plate stops this far short of the knuckles so a fist doesn't hit it
palm_l = knuckle_dist - knuckle_gap - 14;   // = 85; the rounded corners add 14 mm past palm_l
thumb_bump_z = 30;   // bony mound centre, mm from the wrist crease (photo est.)

/* [Comfort: pressure-relief pockets on the underside (from the Dec 24 photos)] */
// The plate's wall bulges outward over each spot so it stays 2.4 mm thick while the
// skin side gets a soft-edged pocket. Spots are [x across the back, z from the wrist].
callus_pos  = [15, 90];  callus_d = 30;   // round scar pad at his old index knuckle
scar_path   = [[15, 86], [16, 30], [24, 6]];  scar_w = 11;   // scar line along the back to the wrist
relief_deep = 2.0;       // clearance at the centre of a pocket
edge_lift   = 1.0;       // every plate edge is stepped up off the skin (two steps, 1.5 + 3 mm in)
thumb_lift  = 3;         // thumb ring stands 3 mm further off the mound / extra skin at his thumb

/* [Glove mounting: small snaps + Velcro] */
// The plate rides on a fingerless glove. Small sew-on snaps (3/8 in / 10 mm, Dritz size 1)
// locate it; a Velcro hook patch on the underside stops it sliding; a Velcro strap through
// the wrist slot snugs it down. Unsnap the plate to wash the glove.
snap_d      = 10.6;  // pocket for a 10 mm snap half (glued + stitched through the 4 holes)
snap_depth  = 1.2;   // leaves 1.4 mm of plate behind it
velcro_w    = 19.5;  // 3/4 in sticky-back hook patch
velcro_l    = 18;
velcro_depth = 0.8;
// [angle around the plate (deg, + = thumb side), distance from wrist end (mm)]
snaps = [[-25, 14], [-25, 58], [5, 12], [0, 60]];   // thumb-side wrist snap moved in off his scar line (Dec 24)

PRINT = [1.0, 0.45, 0.12];
BOARD = [0.12, 0.45, 0.25];
CELL  = [0.25, 0.32, 0.75];
STEEL = [0.78, 0.80, 0.84];
COIL  = [0.75, 0.45, 0.2];
$fn = 72;

// ---------- forearm body: tapered elliptical tube along +Z (wrist at z=0) ----------
module arm(off=0) {
  hull() {
    scale([(wrist_wh[0]/2+off), (wrist_wh[1]/2+off), 1]) cylinder(r=1, h=0.01);
    translate([0,0,cuff_len]) scale([(elbow_wh[0]/2+off), (elbow_wh[1]/2+off), 1]) cylinder(r=1, h=0.01);
  }
}
module tube() difference() { arm(gap+shell); translate([0,0,-1]) scale([1,1,1.02]) arm(gap); }
function hw(z) = wrist_wh[0]/2 + (elbow_wh[0]-wrist_wh[0])/2 * z/cuff_len;   // half width at z
function hh(z) = wrist_wh[1]/2 + (elbow_wh[1]-wrist_wh[1])/2 * z/cuff_len;   // half height at z

// ---------- back half (+Y): slim layout ----------
// Battery lives in an armband on his bicep (or a shirt pocket) and plugs in at the top end.
// Nitinol fibers fold 3 times over pins, so 25 cm of fiber fits in ~9 cm of cuff.
// One custom 50 x 40 mm board replaces the stack of breakout boards. No Peltier.
fiber_z = [8, cuff_len-8];          // fiber cassette: turnaround pin rows at both ends
module cuff_back() {
  color(PRINT) difference() {
    union() {
      intersection() { tube(); translate([-200,0,-1]) cube([400,200,cuff_len+2]); }
      // low electronics deck on top: custom board + micropump
      translate([-28, hh(60)+gap+shell-1, 28]) cube([56, 9, 76]);
      // solenoid rails: 9 per side
      for (sx=[-1,1]) translate([sx>0 ? hw(55)+gap+shell-3 : -(hw(55)+gap+shell-3)-14, -1, 6]) cube([14, 15, 98]);
      // power-in connector boss (XT30 2+2) at the top end
      translate([-9, hh(cuff_len)+gap+shell-1, cuff_len-16]) cube([18, 9, 16]);
      // wrist hinge lugs
      for (sx=[-1,1]) translate([sx*(hw(0)+gap+shell)-(sx>0?0:6), -3, -10]) cube([6, 10, 14]);
    }
    translate([-26, hh(60)+gap+shell, 30]) cube([52, 7, 72]);                         // deck pocket
    for (sx=[-1,1]) translate([sx>0 ? hw(55)+gap+shell-1 : -(hw(55)+gap+shell-1)-10, 1, 8]) cube([10, 11, 94]);  // rail pockets
    translate([-6, hh(cuff_len)+gap+shell, cuff_len-14]) cube([12, 6, 20]);               // XT30 socket
    translate([0,0,-1]) arm(gap);                          // keep the arm space clear
    // fiber cassette: 18 lengthwise grooves inside the top shell, between the pin rows
    for (i=[0:17]) let(a=25+i*130/17) translate([cos(a)*(hw(60)+gap+0.6), sin(a)*(hh(60)+gap+0.6), fiber_z[0]]) cylinder(d=2.2, h=fiber_z[1]-fiber_z[0], $fn=12);
    // turnaround pin holes (1 mm steel pins) across the cassette at both ends
    for (z=fiber_z) translate([0, hh(z)+gap+0.6, z]) rotate([0,90,0]) cylinder(d=1.1, h=2*hw(z)+12, center=true, $fn=10);
    // strap slots
    for (z=[16, 86]) for (sx=[-1,1]) translate([sx*(hw(z)+gap+shell/2)-2, 2, z-12]) cube([4, 6, 24]);
    // Bowden exit at the wrist
    translate([0, hh(0)+gap+shell/2, -1]) scale([2.2,1,1]) cylinder(d=6, h=10);
  }
  if (standins) {
    color(BOARD) translate([-25, hh(60)+gap+shell+0.5, 32]) cube([50, 1.6, 40]);
    color(COIL) for (sx=[-1,1]) for (i=[0:8]) translate([sx*(hw(55)+gap+shell+4), 6.5, 10+i*10.4]) cylinder(d=10, h=9, $fn=24);
    color(STEEL) translate([-15, hh(60)+gap+shell+0.5, 76]) cube([30, 3.8, 24]);    // Bartels micropump
  }
}

// ---------- palm half (-Y): EMG sensors + buzzers against the skin ----------
module cuff_palm() {
  color(PRINT) difference() {
    intersection() { tube(); translate([-200,-200,-1]) cube([400,200,cuff_len+2]); }
    // (the 6 EMG sensors moved to a thin elastic band higher up, over the muscle bellies)
    // 6 LRA buzzer pockets, laid out in finger order
    for (b=[[-0.25,30],[-0.25,48],[0.15,30],[0.15,48],[0.15,66],[0.45,48]])
      let(z=b[1], a=-90+b[0]*90) translate([cos(a)*(hw(z)+gap+0.8), sin(a)*(hh(z)+gap+0.8), z]) rotate([90,0,a+90]) cylinder(d=11, h=2.6, center=true);
    for (z=[16, 86]) for (sx=[-1,1]) translate([sx*(hw(z)+gap+shell/2)-2, -8, z-12]) cube([4, 6, 24]);
  }
}

// ---------- palm plate ----------
// Back-of-hand plate over the remaining 3rd-5th metacarpals, wrapping to the thumb
// side where the 1st/2nd rays were. Carries the thumb base (40 mm flange, 4 screws)
// and the index base (28 mm flange, 3 screws).
// thumb mount: an angled ring the thumb base screws onto. Its face points the way his thumb
// rests (outward, forward and a little toward the palm), and its opening sits over the bony
// point at the base of his thumb so the base's relief pocket fits over it.
thumb_pos  = [34, -8, thumb_bump_z + 2];   // centre of the mount face (= underside of the thumb base)
thumb_tilt = [14, 62];                     // rotate([14,0,0]) rotate([0,62,0]): thumb axis ~ (0.88, -0.11, 0.46)
module thumb_frame() translate(thumb_pos) rotate([thumb_tilt[0],0,0]) rotate([0,thumb_tilt[1],0]) translate([0,0,thumb_lift]) children();
t_ring_t = 6;     // ring thickness (screws bite into 6 mm)
t_ring_d = 46;    // ring outside diameter
t_bore_d = 29.2;   // clears the base's inner tendon ring (r 13.2 + 1.2)    // opening: clears the thumb base's tendon holes (r 13.2 and 16.2) and the bony point
module thumb_ring_disc() thumb_frame() translate([0,0,-t_ring_t]) cylinder(d=t_ring_d, h=t_ring_t);
// 4 screw lugs reaching into the opening, between the tendon holes
module thumb_lugs() for (a=[45:90:315]) rotate([0,0,a]) hull() { translate([17.4,0,0]) cylinder(r=2.8, h=60, center=true, $fn=24); translate([21,0,0]) cylinder(r=3.6, h=60, center=true, $fn=24); }
// index mount face: points straight down the finger (+z), centred on the finger's axis, placed so the
// index knuckle pivot (base + mini swashplate + spine base = ~29 mm) lands in line with his middle knuckle
index_pos = [31, -13, knuckle_dist - 29];
idx_flange = 32;     // mount face diameter (index_base flange)
module plate_shape(off=0) {
  intersection() {
    difference() {
      translate([0, -palm_r+8, 0]) cylinder(r=palm_r+off, h=palm_l+20);
      translate([0, -palm_r+8, -1]) cylinder(r=palm_r-2.6+off, h=palm_l+22);
    }
    plate_footprint(0);
  }
}
module plate_footprint(inset=0) hull() {
  translate([-palm_w/2+8, 0, 4]) rotate([-90,0,0]) cylinder(r=8-inset, h=30);
  translate([palm_w/2+4, -20, 4]) rotate([-90,0,0]) cylinder(r=8-inset, h=50);
  translate([-palm_w/2+8, 0, palm_l]) rotate([-90,0,0]) cylinder(r=8-inset, h=30);
  translate([palm_w/2-6, -10, palm_l+6]) rotate([-90,0,0]) cylinder(r=8-inset, h=40);
}
// a spot on the plate, as a radial post through the shell (so it follows the curve)
module radial_spot(p, d) {
  th = asin(max(-0.95, min(0.95, p[0]/(palm_r-2.6))));
  translate([0, -palm_r+8, p[1]]) rotate([0,0,-th]) rotate([-90,0,0]) cylinder(d=d, h=80, $fn=40);
}
module relief_region(grow=0) {
  radial_spot(callus_pos, callus_d + 2*grow);
  for (i=[0:len(scar_path)-2]) hull() { radial_spot(scar_path[i], scar_w + 2*grow); radial_spot(scar_path[i+1], scar_w + 2*grow); }
}
// annulus between two radii of the plate's cylinder
module plate_layer(r0, r1) translate([0, -palm_r+8, -20]) difference() { cylinder(r=r1, h=200, $fn=160); cylinder(r=r0, h=201, $fn=160); }
// the outward bulge that keeps the wall thick over the pockets
module relief_blister() intersection() { plate_layer(palm_r-0.5, palm_r+relief_deep); relief_region(2); plate_footprint(1); }
// the pockets: shallow outer step, full depth in the middle -> soft edge
module relief_pockets() {
  ri0 = palm_r-2.6;
  intersection() { plate_layer(ri0-1, ri0+relief_deep*0.5); relief_region(2); }
  intersection() { plate_layer(ri0-1, ri0+relief_deep);     relief_region(0); }
}
// edge lift: the last 3 mm of every edge steps up off the skin (0.5 mm, then 1 mm at the rim)
module edge_relief() {
  ri0 = palm_r-2.6;
  // (thumb side x > 18 is left alone: there the plate runs into the thumb web and index bracket)
  intersection() { translate([-100,-100,-50]) cube([118,200,300]); union() {
  intersection() { plate_layer(ri0-1, ri0+edge_lift*0.5); difference() { translate([-100,-100,-50]) cube([200,200,300]); plate_footprint(3); } }
  intersection() { plate_layer(ri0-1, ri0+edge_lift);     difference() { translate([-100,-100,-50]) cube([200,200,300]); plate_footprint(1.5); } }
  // wrist edge too
  intersection() { plate_layer(ri0-1, ri0+edge_lift*0.5); translate([-100,-100,-50]) cube([200,200,53]); }
  intersection() { plate_layer(ri0-1, ri0+edge_lift);     translate([-100,-100,-50]) cube([200,200,51.5]); }
  }}
}
module palm_plate() {
  color(PRINT) difference() {
    union() {
      plate_shape();
      relief_blister();
      // thumb base mount pad (flat, 40 mm) and index base pad (28 mm)
      // thumb mount ring (4 mm, under the thumb base flange) ...
      thumb_ring_disc();
      // ... braced to the plate along its back-of-hand half only, so nothing reaches into the palm
      hull() {
        intersection() { plate_shape(); translate([16.07, -60, thumb_pos[2]-20.03]) cube([40, 120, 40]); }
        intersection() { thumb_ring_disc(); translate([-100, thumb_pos[1]+2.13, -100]) cube([200, 200, 300]); }
      }
      // solid brace between the top of the thumb ring and the bottom of the index bracket
      // (they only touched at a sliver, which tore on the first print)
      hull() {
        intersection() { thumb_ring_disc(); translate([-100, -100, thumb_pos[2]+9]) cube([200, 200, 200]); }
        translate([34, -8, index_pos[2]-24]) cylinder(d=16, h=4);
      }
      // index bracket: grows down from the plate's thumb-side corner to the finger's axis,
      // in the space where his index bones used to be, with a mount face pointing down the finger
      hull() {
        intersection() { plate_shape(); translate([22, -60, index_pos[2]-22]) cube([40, 120, 22]); }
        translate(index_pos + [0,0,-7]) cylinder(d=idx_flange, h=7);
      }
      // TCA9548A touch-mux pocket boss + flex-cable exit
      translate([-14, 6, 30]) cube([22, 5, 22]);
      // wrist hinge lugs
      for (sx=[-1,1]) translate([sx*(palm_w/2-4)-3, -2, -10]) cube([6, 10, 12]);
    }
    // ring opening: clear straight through along the thumb axis (bony point below, tendons above)
    // clearance for the thumb swashplate through its whole 30 deg tilt in every direction (+~1.5 mm),
    // swept from the real part (tools: /tmp sweep -> cad/thumb_swash_clearance.stl)
    thumb_frame() import("thumb_swash_clearance.stl", convexity=6);
    thumb_frame() translate([0,0,-16]) cylinder(d=t_bore_d, h=18);   // plain round bore: lugs inside it tore off with the supports (Dec 24 print)
        // outer tendon ring (r 16.2, every 60 deg): clean round-ended slots open to the bore,
    // instead of holes that half-broke into the bore edge (Dec 25 print)
    thumb_frame() for (a=[0:60:300]) rotate([0,0,a]) hull() { translate([13,0,-t_ring_t-2]) cylinder(d=2.6, h=t_ring_t+4, $fn=16); translate([16.4,0,-t_ring_t-2]) cylinder(d=2.6, h=t_ring_t+4, $fn=16); }
    // 4 M2.5 screws for the thumb base flange (radius 17.4, at 45 deg steps), 6 mm of thread
    thumb_frame() for (a=[45:90:315]) rotate([0,0,a]) translate([17.4,0,-t_ring_t-1]) cylinder(d=2.2, h=t_ring_t+2, $fn=16);
    // trim the plate's thumb-side corner back to the mount face, so the index base continues the line
    translate([index_pos[0]-14, -60, index_pos[2]]) cube([60, 120, 60]);
    // tendon tunnel through the bracket (tendons come over the plate from the wrist and enter at the back)
    translate(index_pos + [0,0,-40]) cylinder(d=14, h=41);
    // + the index base's 4 outer tendon holes (r 9.2 at 0/90/180/270), angled back through the bracket
    // angled inward like the tendons run (r 9.2 at the face -> r 5.5 at 22 mm back), into the d14 tunnel
    for (a=[0:90:270]) hull() { translate(index_pos + [9.2*cos(a), 9.2*sin(a), 0.5]) cylinder(d=2.6, h=0.1, $fn=16); translate(index_pos + [5.5*cos(a), 5.5*sin(a), -22]) cylinder(d=2.6, h=0.1, $fn=16); }
    // 3 M2 screws for the index base, same pattern as before
    for (a=[30:120:270]) translate(index_pos + [11.8*cos(a), 11.8*sin(a), -10]) cylinder(d=1.8, h=11, $fn=16);   // matches index_base
    translate([-12, 7.5, 32]) cube([18, 5, 18]);                               // mux board pocket
    translate([-8, 0, -1]) cube([16, 3, 34]);                                   // flex cable + Bowden channel to the wrist
    // no strap slots: a strap here crossed the thumb ring. The plate is held by the glove
    // (4 snaps + Velcro patch) and the hinge to the cuff; the cuff's own strap sits at the wrist.
    glove_mounts();
    relief_pockets();
    edge_relief();
  }
}
// snap pockets + Velcro recess, cut into the underside (the face that sits on the glove)
ri = palm_r - 2.6;   // underside radius
module glove_mounts() {
  for (s = snaps) {
    th = s[0];
    translate([0, -palm_r+8, s[1]]) rotate([0,0,-th]) rotate([-90,0,0]) {
      translate([0,0,ri-1]) cylinder(d=snap_d, h=snap_depth+1, $fn=40);
      for (a=[45:90:315]) rotate([0,0,a]) translate([3.2,0,ri-1]) cylinder(d=1.1, h=4, $fn=12); // stitch holes
    }
  }
  intersection() {
    translate([0, -palm_r+8, 0]) difference() {
      cylinder(r=ri+velcro_depth, h=200, center=true);
      cylinder(r=ri-1, h=201, center=true);
    }
    translate([-22, -50, 28]) cube([velcro_w, 100, velcro_l]);
  }
}

module cuff_assembly() {
  cuff_back(); cuff_palm();
  translate([0, 0, -12]) rotate([0, 180, 0]) palm_plate();   // wrist end (hinge lugs) meets the cuff; hand runs toward -z
}

rotate(lay ? [0,90,0] : [0,0,0]) {
  if (part=="cuff_back") cuff_back();
  if (part=="cuff_palm") cuff_palm();
  if (part=="palm_plate") palm_plate();
  if (part=="cuff_assembly") cuff_assembly();
}
