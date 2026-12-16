// HAND-DEVICE: forearm cuff + palm plate (v1 placeholder shells)
// The real shapes come from his scans. These carry every electronics bay at the
// right size so the layout can be checked and the boards test-fitted now.
// Units: mm.  Parts: cuff_back, cuff_palm, palm_plate, cuff_assembly
part = "cuff_assembly";
lay = false;   // render helper: lay the cuff horizontal
standins = false; // show battery cells / boards / solenoids (set false when exporting STL)

/* [Forearm (placeholder sizes, replace from measurements)] */
cuff_len   = 190;
wrist_wh   = [60, 44];    // width, height of the forearm just above the wrist
elbow_wh   = [84, 62];    // width, height at the elbow end of the cuff
shell      = 2.4;
gap        = 3;           // foam liner thickness inside the shell

/* [Palm plate] */
palm_w = 62; palm_r = 46;                // width, curvature radius
knuckle_dist = 104;  // wrist crease -> middle-finger knuckle, back of hand (measured with tape, Dec 15: ~4.1 in)
knuckle_gap  = 5;    // plate stops this far short of the knuckles so a fist doesn't hit it
palm_l = knuckle_dist - knuckle_gap - 14;   // = 85; the rounded corners add 14 mm past palm_l
thumb_bump_z = 30;   // bony mound centre, mm from the wrist crease (photo est.)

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
snaps = [[-25, 14], [-25, 58], [20, 10], [0, 60]];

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

// ---------- back half (+Y): electronics, muscles, cooling ----------
module cuff_back() {
  color(PRINT) difference() {
    union() {
      intersection() { tube(); translate([-200,0,-1]) cube([400,200,cuff_len+2]); }
      // battery box (2S2P 21700) near the elbow, on top
      translate([-25, hh(140)+gap, 112]) cube([50, 26, 76]);
      // electronics deck (ESP32 + 5x PCA9685 stacked) mid-forearm
      translate([-34, hh(70)+gap, 52]) cube([68, 18, 56]);
      // solenoid rack: 18 solenoids, 2 rows of 9, thumb side
      translate([hw(40)+gap-6, -2, 20]) cube([18, 30, 100]);
      // heat spreader seat + pump/Peltier bay on the pinky side
      translate([-(hw(60)+gap+12), 0, 30]) cube([18, 28, 70]);
      // wrist hinge lugs
      for (sx=[-1,1]) translate([sx*(hw(0)+gap+shell)-(sx>0?0:6), -3, -10]) cube([6, 10, 14]);
    }
    // hollow the boxes
    translate([-23, hh(140)+gap+2, 114]) cube([46, 30, 72]);
    translate([-32, hh(70)+gap+2, 54]) cube([64, 20, 52]);
    translate([hw(40)+gap-4, 0, 22]) cube([14, 26, 96]);
    translate([-(hw(60)+gap+10), 2, 32]) cube([14, 24, 66]);
    translate([0,0,-1]) arm(gap);                          // keep the arm space clear
    // nitinol bundle channels: 18 lengthwise grooves inside the top shell
    for (i=[0:17]) let(a=20+i*140/17) translate([cos(a)*(hw(100)+gap+0.6), sin(a)*(hh(100)+gap+0.6), 8]) cylinder(d=2.2, h=cuff_len-16, $fn=12);
    // strap slots
    for (z=[30, 160]) for (sx=[-1,1]) translate([sx*(hw(z)+gap+shell/2)-2, 2, z-12]) cube([4, 6, 24]);
    // Bowden exit at the wrist
    translate([0, hh(0)+gap+shell/2, -1]) scale([2.2,1,1]) cylinder(d=6, h=10);
  }
  // stand-in parts so the layout reads clearly
  if (standins) {
  color(CELL) for (x=[-11,11]) for (y=[0,1]) translate([x, hh(140)+gap+13 + (y-0.5)*0.1, 117+y*0]) translate([0,0,0]) rotate([0,0,0]) translate([0,0,0]) cylinder(d=21, h=0.1);
  color(CELL) for (x=[-11,11]) translate([x, hh(140)+gap+13, 116]) cylinder(d=21, h=70, $fn=40);
  color(BOARD) for (k=[0:2]) translate([-30, hh(70)+gap+4+k*5, 56]) cube([60, 1.6, 48]);
  color(COIL) for (r=[0:1]) for (i=[0:8]) translate([hw(40)+gap-2, 4+r*13, 25+i*10.5]) cube([11, 11, 9]);
  color(STEEL) translate([-(hw(60)+gap+12)-1, 0, 30]) cube([1, 28, 70]);
  }
}

// ---------- palm half (-Y): EMG sensors + buzzers against the skin ----------
module cuff_palm() {
  color(PRINT) difference() {
    intersection() { tube(); translate([-200,-200,-1]) cube([400,200,cuff_len+2]); }
    // 6 EMG electrode windows (positions follow firmware/README.md placement)
    for (e=[[-0.35,140],[0.0,150],[0.45,45],[0.25,40],[0.55,70],[-0.1,50]])
      let(z=e[1], a=-90+e[0]*90) translate([cos(a)*(hw(z)+gap), sin(a)*(hh(z)+gap), z]) rotate([90,0,a+90]) cube([22, 14, 12], center=true);
    // 6 LRA buzzer pockets, laid out in finger order
    for (b=[[-0.25,95],[-0.25,110],[0.15,95],[0.15,110],[0.15,125],[0.45,110]])
      let(z=b[1], a=-90+b[0]*90) translate([cos(a)*(hw(z)+gap+0.8), sin(a)*(hh(z)+gap+0.8), z]) rotate([90,0,a+90]) cylinder(d=11, h=2.6, center=true);
    for (z=[30, 160]) for (sx=[-1,1]) translate([sx*(hw(z)+gap+shell/2)-2, -8, z-12]) cube([4, 6, 24]);
  }
}

// ---------- palm plate ----------
// Back-of-hand plate over the remaining 3rd-5th metacarpals, wrapping to the thumb
// side where the 1st/2nd rays were. Carries the thumb base (40 mm flange, 4 screws)
// and the index base (28 mm flange, 3 screws).
thumb_pos = [palm_w*0.48, -4, thumb_bump_z];
index_pos = [palm_w*0.30, 2, palm_l*0.92];
module plate_shape(off=0) {
  intersection() {
    difference() {
      translate([0, -palm_r+8, 0]) cylinder(r=palm_r+off, h=palm_l+20);
      translate([0, -palm_r+8, -1]) cylinder(r=palm_r-2.6+off, h=palm_l+22);
    }
    hull() {
      translate([-palm_w/2+8, 0, 4]) rotate([-90,0,0]) cylinder(r=8, h=30);
      translate([palm_w/2+4, -20, 4]) rotate([-90,0,0]) cylinder(r=8, h=50);
      translate([-palm_w/2+8, 0, palm_l]) rotate([-90,0,0]) cylinder(r=8, h=30);
      translate([palm_w/2-6, -10, palm_l+6]) rotate([-90,0,0]) cylinder(r=8, h=40);
    }
  }
}
module palm_plate() {
  color(PRINT) difference() {
    union() {
      plate_shape();
      // thumb base mount pad (flat, 40 mm) and index base pad (28 mm)
      translate(thumb_pos) rotate([0,90,0]) cylinder(d=42, h=4);
      translate(index_pos) rotate([-90,0,0]) cylinder(d=30, h=4);
      // TCA9548A touch-mux pocket boss + flex-cable exit
      translate([-14, 6, 30]) cube([22, 5, 22]);
      // wrist hinge lugs
      for (sx=[-1,1]) translate([sx*(palm_w/2-4)-3, -2, -10]) cube([6, 10, 12]);
    }
    translate(thumb_pos+[-1,0,0]) rotate([0,90,0]) cylinder(d=30, h=8);         // relief/through for tendons
    for (a=[45:90:315]) translate(thumb_pos) rotate([a,0,0]) translate([0,0,17.4]) rotate([0,90,0]) cylinder(d=2.2, h=12, center=true, $fn=16);
    translate(index_pos+[0,-1,0]) rotate([-90,0,0]) cylinder(d=18, h=8);
    for (a=[30:120:270]) translate(index_pos) rotate([0,a,0]) translate([12,0,0]) rotate([-90,0,0]) cylinder(d=2, h=12, center=true, $fn=16);
    translate([-12, 7.5, 32]) cube([18, 5, 18]);                               // mux board pocket
    translate([-8, 0, -1]) cube([16, 3, 34]);                                   // flex cable + Bowden channel to the wrist
    translate([-palm_w/2+2, -4, 16]) cube([4, 14, 22]);                         // wrist Velcro strap slot (3/4 in)
    translate([-palm_w/2+2, -4, 50]) cube([4, 14, 18]);                         // optional palm strap slot
    glove_mounts();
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
