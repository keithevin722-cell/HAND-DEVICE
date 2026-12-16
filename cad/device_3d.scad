// HAND-DEVICE: the whole device in one scene, for the 3D viewer and still renders.
// Every part is drawn at its planned spot. Placements inside the cuff are approximate
// until the cuff is reshaped from scans of his arm.
//
// grp picks one material group to export (the viewer colors each group):
//   shell   cuff halves + palm plate          parts   printed thumb + index parts
//   steel   ball joints, snaps, screws        cells   battery
//   pcb     circuit boards                    chips   chips, EMG pads, buzzers, cable
//   copper  solenoid coils                    nitinol nitinol fiber bundles
//   flex    flexor tendons (pull to bend)     ext     extensor tendons (pull to straighten)
//   cool    coolant tubes + pump              lights  nail LEDs + flashlight
//   skin    silicone skin over the new fingers  hand  stand-in for his own hand
//   strap   Velcro strap + patch               all    everything (preview)
use <cuff_palm.scad>
grp  = "all";
only = "";    // export one printed finger part at a time (avoids a CGAL union bug)
standins = false;

PRINT=[1,.45,.12]; FINGER=[.93,.74,.62]; STEEL=[.78,.8,.84]; CELLC=[.2,.35,.8]; PCB=[.1,.45,.25];
CHIP=[.12,.12,.14]; COPPER=[.8,.45,.2]; NITI=[.85,.85,.9]; FLEXC=[.85,.2,.2]; EXTC=[.2,.4,.9];
COOL=[.3,.8,.95]; LIGHT=[1,1,.85]; SKIN=[.94,.76,.64]; STRAP=[.15,.15,.16];
function on(g) = grp == g || grp == "all";
$fn = 28;

// ---- shared sizes (keep in step with cuff_palm.scad / hand_device.scad) ----
cuff_len=190; wrist_wh=[60,44]; elbow_wh=[84,62]; gap=3; shell=2.4;
palm_r=46; palm_l=85; knuckle_dist=104; ri=palm_r-2.6;
snaps=[[-25,14],[-25,58],[20,10],[0,60]];
flat=0.8;
index_prox=[45,19,17.5]; index_mid=[26,17.5,16.5]; index_dist=[22,16.5,14];
thumb_prox=[32,21,20];   thumb_dist=[28,20,17];
function hw(z)=wrist_wh[0]/2+(elbow_wh[0]-wrist_wh[0])/2*z/cuff_len;
function hh(z)=wrist_wh[1]/2+(elbow_wh[1]-wrist_wh[1])/2*z/cuff_len;

module rod(a, b, d) hull() { translate(a) sphere(d=d, $fn=10); translate(b) sphere(d=d, $fn=10); }
module path(pts, d) for (i=[0:len(pts)-2]) rod(pts[i], pts[i+1], d);
module stl(n) if (only == "" || only == n) import(str("../stl/", n, "_v1.stl"));

// ================= hand side: plate-local coordinates =================
// z = wrist -> knuckles, +y = back of hand, +x = thumb side. hand_side() maps it onto the cuff.
module hand_side() translate([0,0,-12]) rotate([0,180,0]) children();
module thumb_on_plate() translate([34,-8,32]) rotate([14,0,0]) rotate([0,62,0]) children();
module index_on_plate() translate([27,-13,92]) rotate([-3,0,0]) children();

// one finger segment's extras, in that segment's own frame (z along the segment)
module seg_extras(s, tip=false, light=false) {
  len=s[0]; w0=s[1]; w1=s[2];
  if (on("skin")) color(SKIN) hull() {                               // silicone skin, ~1.5 mm over the part
    translate([0,0,0.4]) scale([1,flat,1]) cylinder(d=w0+3, h=0.1);
    if (tip) translate([0,0,len-w1*0.45]) scale([1,flat,1]) sphere(d=w1+3);
    else translate([0,0,len-0.2]) scale([1,flat,1]) cylinder(d=w1+3, h=0.1);
  }
  if (on("pcb")) color(PCB) translate([-3.5, -w0*flat*0.5+1.2, len*0.45]) cube([7, 0.8, 7]);  // BMP390 touch sensor in the pad
  if (on("flex")) color(FLEXC) for (x=[-2.6,2.6]) rod([x,-w0*flat*0.32,0],[x,-w1*flat*0.32,len-1],0.9);
  if (on("ext"))  color(EXTC)  for (x=[-2.6,2.6]) rod([x, w0*flat*0.32,0],[x, w1*flat*0.32,len-1],0.9);
  if (tip && on("lights")) color(LIGHT) translate([-1.5, w1*flat*0.5-1.9, len-w1*0.75-1.5]) cube([3,1.4,3]);   // nail LED
  if (light && on("lights")) color(LIGHT) translate([0,0,len-3.2]) cylinder(d=4.5, h=2.4);              // flashlight LED + lens
  if (tip && on("chips")) color(CHIP) rod([0,0,1],[0,0,len-5],1.2);                                      // fine wiring up the finger
}
module thumb_unit() {
  bz = 12.7 + 6.35/2 - 0.6;
  if (on("parts")) color(FINGER) stl("thumb_base");
  if (on("steel")) color(STEEL) { translate([0,0,bz]) sphere(d=6.35, $fn=40);
    for (a=[45:90:315]) rotate([0,0,a]) translate([17.4,0,-1]) cylinder(d=4.4, h=1.6, $fn=16); }   // flange screws
  translate([0,0,bz]) rotate([22,0,18]) translate([0,0,-5]) {
    if (on("parts")) color(FINGER) stl("swashplate");
    translate([0,0,8]) {
      if (on("parts")) color(FINGER) stl("thumb_proximal");
      seg_extras(thumb_prox);
      translate([0,-20*flat*0.42,32.4]) rotate([6,0,0]) translate([0,20*flat*0.42,0]) {
        if (on("parts")) color(FINGER) stl("thumb_distal");
        seg_extras(thumb_dist, true);
      }
    }
  }
  // 16 tendon heads around the swashplate: alternating flex / extend, 2 rings
  for (r=[0:1]) for (i=[0:7]) let(a=i*45+r*22.5, rr=[16.2,13.2][r], f=(i%2==0))
    if (on(f?"flex":"ext")) color(f?FLEXC:EXTC) rod([rr*cos(a), rr*sin(a), 0.5], [rr*cos(a)*0.5, rr*sin(a)*0.5, -18], 0.8);
}
module index_unit() {
  kz = 7.6 + 4.76/2 - 0.4;
  if (on("parts")) color(FINGER) stl("index_base");
  if (on("steel")) color(STEEL) { translate([0,0,kz]) sphere(d=4.76, $fn=32);
    for (a=[30:120:270]) rotate([0,0,a]) translate([12,0,-1]) cylinder(d=4, h=1.6, $fn=16); }
  translate([0,0,kz+0.6]) {
    if (on("parts")) color(FINGER) stl("index_knuckle");
    translate([0,0,6.6]) {
      if (on("parts")) color(FINGER) stl("index_proximal");
      seg_extras(index_prox);
      translate([0,-17.5*flat*0.42,45.4]) rotate([10,0,0]) translate([0,17.5*flat*0.42,0]) {
        if (on("parts")) color(FINGER) stl("index_middle");
        seg_extras(index_mid);
        translate([0,-16.5*flat*0.42,26.4]) rotate([12,0,0]) translate([0,16.5*flat*0.42,0]) {
          if (on("parts")) color(FINGER) stl("index_distal");
          seg_extras(index_dist, true, true);
        }
      }
    }
  }
  for (k=[[0,"ext"],[90,"ext"],[180,"flex"],[270,"flex"]]) if (on(k[1])) color(k[1]=="flex"?FLEXC:EXTC)
    rod([12*cos(k[0]), 12*sin(k[0]), 0.5], [6*cos(k[0]), 6*sin(k[0]), -16], 0.8);
}

// stand-in for his own hand (palm + middle, ring, little fingers)
module finger(len, d, bend) {
  l1=len*0.47; l2=len*0.30; l3=len*0.23;
  hull() { sphere(d=d); translate([0,0,l1]) sphere(d=d*0.95); }
  translate([0,0,l1]) rotate([-bend,0,0]) { hull() { sphere(d=d*0.95); translate([0,0,l2]) sphere(d=d*0.9); }
    translate([0,0,l2]) rotate([-bend,0,0]) hull() { sphere(d=d*0.9); translate([0,0,l3-d*0.4]) sphere(d=d*0.82); } }
}
module own_hand() {
  hull() { for (x=[-26,14]) for (z=[6,knuckle_dist-6]) translate([x,-18,z]) scale([1,1.25,1]) sphere(d=26);
           translate([22,-24,26]) sphere(d=30); }
  for (f=[[9,94,19],[-9,88,18],[-26,70,16]]) translate([f[0],-14,knuckle_dist]) finger(f[1],f[2],12);
}

module hand_extras() {
  // snaps on the plate underside + Velcro patch + wrist strap
  if (on("steel")) color(STEEL) for (s=snaps) translate([0,-palm_r+8,s[1]]) rotate([0,0,-s[0]]) rotate([-90,0,0]) translate([0,0,ri-1.6]) cylinder(d=10, h=1.6, $fn=24);
  if (on("strap")) color(STRAP) {
    intersection() { translate([0,-palm_r+8,0]) difference() { cylinder(r=ri+0.2, h=400, center=true, $fn=96); cylinder(r=ri-1.4, h=401, center=true, $fn=96); }
      translate([-22,-50,28]) cube([19.5,100,18]); }
    translate([0,-17,18]) difference() { scale([46,29,1]) cylinder(r=1, h=19, $fn=72); translate([0,0,-1]) scale([44.5,27.5,1]) cylinder(r=1, h=21, $fn=72); }
  }
  // touch-mux board in the plate pocket + flat cable to the wrist
  if (on("pcb")) color(PCB) translate([-11,8.2,33]) cube([16,1.4,16]);
  if (on("chips")) color(CHIP) { translate([-7,9.6,37]) cube([8,1,8]); translate([-6,8.6,-14]) cube([12,0.5,48]); }
  // Bowden tendon bundle: wrist exit -> over the plate -> thumb base + index base
  if (on("flex")) color(FLEXC) for (k=[-1,1]) {
    path([[k*1.5,26,-16],[k*1.5,14,0],[14+k,10,18],[30+k,0,28]], 1.4);
    path([[k*1.5+4,26,-16],[k*1.5+4,14,0],[16+k,10,50],[26+k,-2,86]], 1.4);
  }
  if (on("ext")) color(EXTC) for (k=[-1,1]) {
    path([[k*1.5-3,26,-16],[k*1.5-3,14,0],[12+k,11,20],[29+k,2,30]], 1.4);
    path([[k*1.5+7,26,-16],[k*1.5+7,14,0],[19+k,10,52],[28+k,0,86]], 1.4);
  }
}

// ================= forearm cuff contents (cuff coordinates) =================
module cuff_extras() {
  if (on("cells")) color(CELLC) for (x=[-11,11]) translate([x, hh(140)+gap+13, 116]) cylinder(d=21, h=70, $fn=40);
  if (on("steel")) color(STEEL) for (x=[-11,11]) translate([x, hh(140)+gap+13, 186]) cylinder(d=8, h=0.8);   // cell terminals
  // electronics deck: ESP32-S3, 2x PCA9685, 2 boards of TPIC6A595 (8 chips each)
  y0 = hh(70)+gap+4;
  if (on("pcb")) color(PCB) for (k=[0:3]) translate([-30, y0+k*4.2, 56]) cube([60, 1.6, 48]);
  if (on("chips")) color(CHIP) {
    translate([-9, y0+1.6, 62]) cube([18, 3, 25]);                                           // ESP32-S3 module
    for (k=[1:2]) translate([-6, y0+k*4.2+1.6, 72]) cube([12, 1.2, 8]);                      // PCA9685
    for (k=[3]) for (i=[0:3]) for (j=[0:1]) translate([-26+i*13, y0+k*4.2+1.6, 62+j*20]) cube([10, 1.4, 8]);  // TPIC chips (shown 8 of 16)
  }
  if (on("steel")) color(STEEL) translate([-9, y0+4.6, 64]) cube([16, 0.4, 17]);           // ESP32 RF can
  // sensor boards: 6x ADS7830 + INA228 on the pinky side of the deck
  if (on("pcb")) color(PCB) for (i=[0:6]) translate([-hw(60)-gap-10, 6+ (i%2)*12, 34+floor(i/2)*16]) cube([1.6, 11, 14]);
  // 18 solenoids, 2 rows of 9, thumb side
  if (on("copper")) color(COPPER) for (r=[0:1]) for (i=[0:8]) translate([hw(40)+gap+3.5, 9.5+r*13, 25+i*10.5]) rotate([0,0,0]) cylinder(d=10, h=9, $fn=24);
  if (on("steel")) color(STEEL) for (r=[0:1]) for (i=[0:8]) translate([hw(40)+gap+3.5, 9.5+r*13, 22+i*10.5]) cylinder(d=3, h=14, $fn=10);  // plungers
  // 18 nitinol fiber bundles in the top-shell channels, gathering to the wrist exit
  if (on("nitinol")) color(NITI) for (i=[0:17]) let(a=20+i*140/17, p=[cos(a)*(hw(100)+gap+0.6), sin(a)*(hh(100)+gap+0.6)])
    path([[p[0],p[1],170],[p[0]*0.97,p[1]*0.97,12],[ (i-8.5)*0.5, hh(0)+gap+1, -2]], 1.3);
  // cooling: Peltier + heat spreader + Bartels pump on the pinky side, loop along the bundles
  if (on("steel")) color(STEEL) translate([-(hw(60)+gap+12)-1, 0, 30]) cube([1, 28, 70]);
  if (on("chips")) color(CHIP) translate([-(hw(60)+gap+10), 8, 44]) cube([4, 15, 15]);    // Peltier
  if (on("cool")) color(COOL) {
    translate([-(hw(60)+gap+8), 15, 70]) cube([10, 8, 26]);                               // micropump
    for (s=[-1,1]) path([[-(hw(60)+gap+4),18+s*4,80],[s*12-8, hh(80)+gap+3, 80],[s*14, hh(160)+gap+2, 165],[s*12, hh(20)+gap+2, 14],[s*6, hh(0)+gap+1.5, 4]], 2.2);
  }
  // 6 EMG sensors + 6 LRA buzzers in the palm-side shell, 6 haptic driver boards
  if (on("chips")) color(CHIP) {
    for (e=[[-0.35,140],[0.0,150],[0.45,45],[0.25,40],[0.55,70],[-0.1,50]]) let(z=e[1], a=-90+e[0]*90)
      translate([cos(a)*(hw(z)+gap+1), sin(a)*(hh(z)+gap+1), z]) rotate([90,0,a+90]) cube([20, 12, 3], center=true);
    for (b=[[-0.25,95],[-0.25,110],[0.15,95],[0.15,110],[0.15,125],[0.45,110]]) let(z=b[1], a=-90+b[0]*90)
      translate([cos(a)*(hw(z)+gap+1), sin(a)*(hh(z)+gap+1), z]) rotate([90,0,a+90]) cylinder(d=10, h=3.6, center=true);
  }
  if (on("steel")) color(STEEL) for (e=[[-0.35,140],[0.0,150],[0.45,45],[0.25,40],[0.55,70],[-0.1,50]]) let(z=e[1], a=-90+e[0]*90)
    for (k=[-1,0,1]) translate([cos(a)*(hw(z)+gap-0.6), sin(a)*(hh(z)+gap-0.6), z+k*5.5]) rotate([90,0,a+90]) cube([12, 2, 1], center=true);
  if (on("pcb")) color(PCB) for (b=[[-0.25,95],[-0.25,110],[0.15,95],[0.15,110],[0.15,125],[0.45,110]]) let(z=b[1], a=-90+b[0]*90)
    translate([cos(a)*(hw(z)+gap+shell+1.2), sin(a)*(hh(z)+gap+shell+1.2), z]) rotate([90,0,a+90]) cube([12, 10, 1.2], center=true);
}

// ================= scene =================
if (on("shell")) color(PRINT) { cuff_back(); cuff_palm(); hand_side() palm_plate(); }
cuff_extras();
hand_side() {
  thumb_on_plate() thumb_unit();
  index_on_plate() index_unit();
  hand_extras();
  if (on("hand")) color(SKIN, 0.4) own_hand();
}
