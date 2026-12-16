// HAND-DEVICE: whole device in one scene for the 3D viewer and still renders.
// grp = "shell" (cuff + palm plate), "parts" (printed finger parts), "steel" (ball joints),
//       "hand" (stand-in for his own hand), or "all".
use <cuff_palm.scad>
use <hand_device.scad>
grp = "all";
PRINT  = [1.0, 0.45, 0.12];
FINGER = [0.93, 0.74, 0.62];
STEEL  = [0.78, 0.80, 0.84];
palm_l = 85;                 // keep in step with cuff_palm.scad
thumb_pos = [62*0.48, -4, 30];
// local (plate) coordinates: z = wrist -> knuckles, y = back of hand, +x = thumb side
module thumb_on_plate() translate([34, -8, 32]) rotate([14, 0, 0]) rotate([0, 62, 0]) children();
module index_on_plate() translate([27, -13, 92]) rotate([-3, 0, 0]) children();
SKIN = [0.94, 0.76, 0.64];
knuckle_dist = 104;
// stand-in for his own hand (palm + middle, ring, little fingers) so the device reads in context
module finger(len, d, bend) {
  l1 = len*0.47; l2 = len*0.30; l3 = len*0.23;
  hull() { sphere(d=d); translate([0,0,l1]) sphere(d=d*0.95); }
  translate([0,0,l1]) rotate([-bend,0,0]) {
    hull() { sphere(d=d*0.95); translate([0,0,l2]) sphere(d=d*0.9); }
    translate([0,0,l2]) rotate([-bend,0,0]) hull() { sphere(d=d*0.9); translate([0,0,l3-d*0.4]) sphere(d=d*0.82); }
  }
}
module own_hand() {
  hull() {
    for (x=[-26, 14]) for (z=[6, knuckle_dist-6]) translate([x, -18, z]) scale([1, 1.25, 1]) sphere(d=26);
    translate([22, -24, 26]) sphere(d=30);          // thumb-side mound
  }
  for (f=[[9, 94, 19], [-9, 88, 18], [-26, 70, 16]]) translate([f[0], -14, knuckle_dist]) finger(f[1], f[2], 12);
}

only = "";   // export one finger part at a time (avoids a CGAL union bug)
module stl(n) if (only == "" || only == n) import(str("../stl/", n, "_v1.stl"));
module thumb_parts(steel=false) {
  bz = 12.7 + 6.35/2 - 0.6;
  if (steel) translate([0,0,bz]) sphere(d=6.35, $fn=40);
  else {
    stl("thumb_base");
    translate([0,0,bz]) rotate([22,0,18]) translate([0,0,-5]) {
      stl("swashplate");
      translate([0,0,8]) { stl("thumb_proximal"); translate([0,-20*0.8*0.42,32.4]) rotate([6,0,0]) translate([0,20*0.8*0.42,0]) stl("thumb_distal"); }
    }
  }
}
module index_parts(steel=false) {
  kz = 7.6 + 4.76/2 - 0.4;
  if (steel) translate([0,0,kz]) sphere(d=4.76, $fn=32);
  else {
    stl("index_base");
    translate([0,0,kz+0.6]) { stl("index_knuckle");
      translate([0,0,6.6]) { stl("index_proximal");
        translate([0,-17.5*0.8*0.42,45.4]) rotate([10,0,0]) translate([0,17.5*0.8*0.42,0]) { stl("index_middle");
          translate([0,-16.5*0.8*0.42,26.4]) rotate([12,0,0]) translate([0,16.5*0.8*0.42,0]) stl("index_distal"); } } }
  }
}
module hand_side(what) translate([0,0,-12]) rotate([0,180,0]) {
  if (what=="shell") palm_plate();
  if (what=="hand") own_hand();
  if (what=="parts") { thumb_on_plate() thumb_parts(); index_on_plate() index_parts(); }
  if (what=="steel") { thumb_on_plate() thumb_parts(true); index_on_plate() index_parts(true); }
}
if (grp=="shell" || grp=="all") color(PRINT) { cuff_back(); cuff_palm(); hand_side("shell"); }
if (grp=="parts" || grp=="all") color(FINGER) hand_side("parts");
if (grp=="steel" || grp=="all") color(STEEL) hand_side("steel");
if (grp=="hand"  || grp=="all") color(SKIN, 0.45) hand_side("hand");
