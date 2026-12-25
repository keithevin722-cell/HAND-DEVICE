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
//   strap   Velcro strap + patch               tpu    rubber spine in the index finger
//   all     everything (preview)
use <cuff_palm.scad>
use <index_spine_test.scad>
use <grip_lock.scad>          // grip lock on the back of the cuff at the wrist   // index finger: PETG bones on a TPU spine in his relaxed curve
grp  = "all";
only = "";    // export one printed finger part at a time (avoids a CGAL union bug)
standins = false;

PRINT=[1,.45,.12]; FINGER=[.93,.74,.62]; STEEL=[.78,.8,.84]; CELLC=[.2,.35,.8]; PCB=[.1,.45,.25];
CHIP=[.12,.12,.14]; COPPER=[.8,.45,.2]; NITI=[.85,.85,.9]; FLEXC=[.85,.2,.2]; EXTC=[.2,.4,.9];
COOL=[.3,.8,.95]; LIGHT=[1,1,.85]; TPU=[.22,.24,.3]; SKIN=[.94,.76,.64]; STRAP=[.15,.15,.16];
function on(g) = grp == g || grp == "all";
$fn = 28;

// ---- shared sizes (keep in step with cuff_palm.scad / hand_device.scad) ----
cuff_len=110; wrist_wh=[60,44]; elbow_wh=[72,54]; gap=3; shell=2.4;
elbow_z=260; bicep_z=390;   // stand-in arm: wrist crease -> elbow -> mid upper arm (straight arm)
palm_r=46; palm_l=85; knuckle_dist=104; ri=palm_r-2.6;
snaps=[[-25,14],[-25,58],[5,12],[0,60]];
flat=0.8;
index_prox=[45,19,17.5]; index_mid=[26,17.5,16.5]; index_dist=[22,16.5,14];
thumb_prox=[28,21,20];   thumb_dist=[28,20,17];
function hw(z)=wrist_wh[0]/2+(elbow_wh[0]-wrist_wh[0])/2*z/cuff_len;
function hh(z)=wrist_wh[1]/2+(elbow_wh[1]-wrist_wh[1])/2*z/cuff_len;

module rod(a, b, d) hull() { translate(a) sphere(d=d, $fn=10); translate(b) sphere(d=d, $fn=10); }
module path(pts, d) for (i=[0:len(pts)-2]) rod(pts[i], pts[i+1], d);
module stl(n) if (only == "" || only == n) import(str("../stl/", n, "_v1.stl"));

// ================= hand side: plate-local coordinates =================
// z = wrist -> knuckles, +y = back of hand, +x = thumb side. hand_side() maps it onto the cuff.
module hand_side() translate([0,0,-12]) rotate([0,180,0]) children();
module thumb_on_plate() translate([34,-8,32]) rotate([14,0,0]) rotate([0,62,0]) translate([0,0,3+6]) children();   // +3 mm thumb_lift, +6 mm spacer
module index_on_plate() translate([31,-13,knuckle_dist-29]) children();   // on the plate's index bracket face; knuckle pivot in line with his middle knuckle

// one finger segment's extras, in that segment's own frame (z along the segment)
module seg_extras(s, tip=false, light=false, tendons=true) {
  len=s[0]; w0=s[1]; w1=s[2];
  if (on("skin")) color(SKIN) hull() {                               // silicone skin, ~1.5 mm over the part
    translate([0,0,0.4]) scale([1,flat,1]) cylinder(d=w0+3, h=0.1);
    if (tip) translate([0,0,len-w1*0.45]) scale([1,flat,1]) sphere(d=w1+3);
    else translate([0,0,len-0.2]) scale([1,flat,1]) cylinder(d=w1+3, h=0.1);
  }
  if (on("pcb")) color(PCB) translate([-3.5, -w0*flat*0.5+1.2, len*0.45]) cube([7, 0.8, 7]);  // BMP390 touch sensor in the pad
  if (tendons && on("flex")) color(FLEXC) for (x=[-2.6,2.6]) rod([x,-w0*flat*0.32,0],[x,-w1*flat*0.32,len-1],0.9);
  if (tendons && on("ext"))  color(EXTC)  for (x=[-2.6,2.6]) rod([x, w0*flat*0.32,0],[x, w1*flat*0.32,len-1],0.9);
  if (tip && on("lights")) color(LIGHT) translate([-1.5, w1*flat*0.5-1.9, len-w1*0.75-1.5]) cube([3,1.4,3]);   // nail LED
  if (light && on("lights")) color(LIGHT) translate([0,0,len-3.2]) cylinder(d=4.5, h=2.4);              // flashlight LED + lens
  if (tip && on("chips")) color(CHIP) rod([0,0,1],[0,0,len-5],1.2);                                      // fine wiring up the finger
}
module thumb_unit() {
  bz = 16.8;   // piv_z in hand_device.scad
  if (on("parts")) color(FINGER) { stl("thumb_base_spacer"); translate([0,0,-6]) stl("thumb_spacer"); }
  if (on("steel")) color(STEEL) { translate([0,0,bz-8]) stl("ball_stud");
    for (a=[45,225,315]) rotate([0,0,a]) translate([17.4,0,-1]) cylinder(d=4.4, h=1.6, $fn=16); }   // flange screws
  translate([0,0,bz]) rotate([22,0,18]) translate([0,0,-2.4]) {
    if (on("parts")) color(FINGER) { stl("swashplate"); stl("keeper"); }
    translate([0,0,8]) {
      if (on("parts")) color(FINGER) stl("thumb_proximal");
      seg_extras(thumb_prox);
      translate([0,-20*flat*0.42,28.4]) rotate([6,0,0]) translate([0,20*flat*0.42,0]) {
        if (on("parts")) color(FINGER) stl("thumb_distal");
        seg_extras(thumb_dist, true);
      }
    }
  }
  // 12 tendon heads around the swashplate: alternating flex / extend, 2 rings
  for (r=[0:1]) for (i=[0:5]) let(a=i*60+r*30, rr=[16.2,13.2][r], f=(i%2==0))
    if (on(f?"flex":"ext")) color(f?FLEXC:EXTC) rod([rr*cos(a), rr*sin(a), 0.5], [rr*cos(a)*0.5, rr*sin(a)*0.5, -18], 0.8);
}
module index_unit() {
  kz = 7.6 + 4.76/2 - 0.4;
  if (on("parts")) color(FINGER) stl("index_base");
  if (on("steel")) color(STEEL) { translate([0,0,kz]) sphere(d=4.76, $fn=32);
    for (a=[30:120:270]) rotate([0,0,a]) translate([12,0,-1]) cylinder(d=4, h=1.6, $fn=16); }
  translate([0,0,kz+0.6]) {
    if (on("parts")) color(FINGER) stl("index_knuckle");
    translate([0,0,6.6]) spine_finger();
  }
  for (k=[[0,"ext"],[90,"ext"],[180,"flex"],[270,"flex"]]) if (on(k[1])) color(k[1]=="flex"?FLEXC:EXTC)
    rod([12*cos(k[0]), 12*sin(k[0]), 0.5], [6*cos(k[0]), 6*sin(k[0]), -16], 0.8);
}

// index finger: rigid PETG bones clamped on one TPU strip printed in his relaxed curve
// (strip 2 mm toward the back: the curl tendon gets ~2x the leverage of the straighten tendon)
sp_L = [10, 41, 22, 18];                 // bone lengths (pitch - gap), as in index_spine_test.scad
sp_w = [19, 19, 17.5, 16.5, 14];
module spine_finger() {
  for (i=[0:3]) if (on("parts") && (only == "" || only == str("spine_b", i))) color(FINGER) frame(i) bone_solid(i);
  if (on("tpu")) color(TPU) spine_drilled();
  for (i=[1:3]) frame(i) seg_extras([sp_L[i], sp_w[i], sp_w[i+1]], i==3, i==3, false);
  for (i=[0:3]) frame(i) {
    if (on("flex")) color(FLEXC) rod([0, flex_y(i), 0], [0, flex_y(i), sp_L[i]-(i==3?4:0)], 0.9);
    if (on("ext"))  color(EXTC)  rod([0, ext_y(i), 0],  [0, ext_y(i),  sp_L[i]-(i==3?4:0)], 0.9);
  }
}

// stand-in for his own hand (palm + middle, ring, little fingers)
module finger(len, d, a) {          // a = relaxed [knuckle, middle, tip] angles, curling toward the palm
  l1=len*0.47; l2=len*0.30; l3=len*0.23;
  rotate([a[0],0,0]) {
    hull() { sphere(d=d); translate([0,0,l1]) sphere(d=d*0.95); }
    translate([0,0,l1]) rotate([a[1],0,0]) { hull() { sphere(d=d*0.95); translate([0,0,l2]) sphere(d=d*0.9); }
      translate([0,0,l2]) rotate([a[2],0,0]) hull() { sphere(d=d*0.9); translate([0,0,l3-d*0.4]) sphere(d=d*0.82); } }
  }
}
module own_hand() {
  hull() { for (p=[[-26,6],[14,6],[-26,knuckle_dist-6],[5,knuckle_dist-6]]) translate([p[0],-18,p[1]]) scale([1,1.25,1]) sphere(d=26);   // narrower at the knuckles: no index bones
           translate([22,-24,26]) sphere(d=30); }
  for (f=[[9,94,19,[38,38,12]],[-9,88,18,[42,42,14]],[-26,70,16,[46,45,15]]]) translate([f[0],-14,knuckle_dist]) finger(f[1],f[2],f[3]);
}

module hand_extras() {
  // snaps on the plate underside + Velcro patch + wrist strap
  if (on("steel")) color(STEEL) for (s=snaps) translate([0,-palm_r+8,s[1]]) rotate([0,0,-s[0]]) rotate([-90,0,0]) translate([0,0,ri-1.6]) cylinder(d=10, h=1.6, $fn=24);
  if (on("strap")) color(STRAP) {
    intersection() { translate([0,-palm_r+8,0]) difference() { cylinder(r=ri+0.2, h=400, center=true, $fn=96); cylinder(r=ri-1.4, h=401, center=true, $fn=96); }
      translate([-22,-50,28]) cube([19.5,100,18]); }
  }
  // touch-mux board in the plate pocket + flat cable to the wrist
  if (on("pcb")) color(PCB) translate([-11,8.2,33]) cube([16,1.4,16]);
  if (on("chips")) color(CHIP) { translate([-7,9.6,37]) cube([8,1,8]); translate([-6,8.6,-14]) cube([12,0.5,48]); }
  // Bowden tendon bundle: wrist exit -> over the plate -> thumb base + index base
  if (on("flex")) color(FLEXC) for (k=[-1,1]) {
    path([[k*1.5,26,-16],[k*1.5,14,0],[14+k,10,18],[30+k,0,28]], 1.4);
    path([[k*1.5+4,26,-16],[k*1.5+4,14,0],[18+k,9,40],[31+k,-4,48]], 1.4);
  }
  if (on("ext")) color(EXTC) for (k=[-1,1]) {
    path([[k*1.5-3,26,-16],[k*1.5-3,14,0],[12+k,11,20],[29+k,2,30]], 1.4);
    path([[k*1.5+7,26,-16],[k*1.5+7,14,0],[21+k,9,42],[33+k,-4,48]], 1.4);
  }
}

// ================= forearm cuff contents (cuff coordinates) =================
module cuff_extras() {
  top = function(z) hh(z)+gap+shell;
  // custom 50 x 40 mm controller board + micropump in the low deck
  if (on("pcb")) color(PCB) translate([-25, top(60)+0.5, 32]) cube([50, 1.6, 40]);
  if (on("chips")) color(CHIP) {
    translate([-8, top(60)+2.1, 36]) cube([16, 2.4, 20]);                                   // ESP32-S3 module
    for (i=[0:7]) translate([-23+(i%4)*12, top(60)+2.1, 60+floor(i/4)*6]) cube([9, 1.2, 4.5]);  // TPIC chain (8 of 16 shown)
    for (i=[0:3]) translate([12+(i%2)*6, top(60)+2.1, 38+floor(i/2)*7]) cube([4, 0.9, 4]);     // ADCs, power monitor
  }
  if (on("steel")) color(STEEL) translate([-7.5, top(60)+4.5, 38]) cube([15, 0.3, 17]);   // RF can
  if (on("cool")) color(COOL) {
    translate([-15, top(60)+0.5, 76]) cube([30, 3.8, 24]);                                // Bartels micropump (thin)
    for (s=[-1,1]) path([[s*10, top(60)+1, 88],[s*14, hh(100)+gap+1.2, 100],[s*16, hh(10)+gap+1.2, 10],[s*6, hh(0)+gap+1.2, 3]], 1.8);
  }
  // power-in socket (XT30 2+2) at the top end
  if (on("chips")) color(CHIP) translate([-5, top(cuff_len)+0.5, cuff_len-13]) cube([10, 5, 12]);
  // 18 solenoids, 9 per side rail
  if (on("copper")) color(COPPER) for (sx=[-1,1]) for (i=[0:8]) translate([sx*(hw(55)+gap+shell+4), 6.5, 10+i*10.4]) cylinder(d=10, h=9);
  if (on("steel")) color(STEEL) for (sx=[-1,1]) for (i=[0:8]) translate([sx*(hw(55)+gap+shell+4), 6.5, 8+i*10.4]) cylinder(d=3, h=13, $fn=10);
  // fiber cassette: 18 bundles, each folded 3x between pin rows at z=8 and z=102
  fz=[8, cuff_len-8];
  if (on("steel")) color(STEEL) for (z=fz) translate([0, hh(z)+gap+0.6, z]) rotate([0,90,0]) cylinder(d=1, h=2*hw(z)+4, center=true, $fn=10);
  if (on("nitinol")) color(NITI) for (i=[0:17]) let(a=25+i*130/17) for (k=[-0.5,0,0.5])
    let(r=function(z) [cos(a+k*1.6)*(hw(z)+gap+0.6), sin(a+k*1.6)*(hh(z)+gap+0.6)])
      rod([r(fz[0])[0], r(fz[0])[1], fz[0]], [r(fz[1])[0], r(fz[1])[1], fz[1]], 0.6);
  if (on("nitinol")) color(NITI) for (i=[0:17]) let(a=25+i*130/17, p=[cos(a)*(hw(8)+gap+0.6), sin(a)*(hh(8)+gap+0.6)])
    rod([p[0], p[1], fz[0]], [(i-8.5)*0.5, hh(0)+gap+1, -2], 0.9);
  // 6 buzzers + their driver chips in the palm half
  if (on("chips")) color(CHIP) for (b=[[-0.25,30],[-0.25,48],[0.15,30],[0.15,48],[0.15,66],[0.45,48]]) let(z=b[1], a=-90+b[0]*90)
    translate([cos(a)*(hw(z)+gap+1), sin(a)*(hh(z)+gap+1), z]) rotate([90,0,a+90]) cylinder(d=10, h=3.6, center=true);
}

// ================= upper forearm + arm: EMG band, battery armband, cable =================
function fw(z) = z < elbow_z ? 30 + 12*z/elbow_z : 40;      // stand-in arm half-width
function fh(z) = z < elbow_z ? 22 + 10*z/elbow_z : 38;
module arm_extras() {
  // stand-in forearm + upper arm (see-through, part of "hand")
  if (on("hand")) color(SKIN, 0.4) {
    hull() { scale([fw(0)-1, fh(0)-1, 1]) cylinder(r=1, h=1, $fn=48); translate([0,0,elbow_z]) scale([fw(elbow_z), fh(elbow_z), 1]) cylinder(r=1, h=1, $fn=48); }
    hull() { translate([0,0,elbow_z]) scale([42, 38, 1]) cylinder(r=1, h=1, $fn=48); translate([0,0,bicep_z+90]) scale([40, 40, 1]) cylinder(r=1, h=1, $fn=48); }
  }
  // EMG sleeve band over the muscle bellies (z 150-200) with 6 sensor pods
  ez=175;
  if (on("strap")) color(STRAP) translate([0,0,ez-25]) difference() {
    scale([fw(ez)+1.6, fh(ez)+1.6, 1]) cylinder(r=1, h=50, $fn=72); translate([0,0,-1]) scale([fw(ez)+0.2, fh(ez)+0.2, 1]) cylinder(r=1, h=52, $fn=72); }
  if (on("chips")) color(CHIP) for (a=[-150,-115,-80,-45,-10,25]) translate([cos(a)*(fw(ez)+3.5), sin(a)*(fh(ez)+3.5), ez]) rotate([90,0,a+90]) cube([22, 30, 5], center=true);
  if (on("steel")) color(STEEL) for (a=[-150,-115,-80,-45,-10,25]) for (k=[-1,0,1]) translate([cos(a)*(fw(ez)+0.6), sin(a)*(fh(ez)+0.6), ez+k*8]) rotate([90,0,a+90]) cube([14, 2, 1], center=true);
  // ribbon from the EMG band down to the cuff
  if (on("chips")) color(CHIP) path([[-30, fh(150)*0.2, 150], [-hw(100)-gap-shell-1, 6, 100]], 2);
  // battery armband on the bicep: 4 x 21700 cells in a curved pack, neoprene band, cable down the arm
  if (on("strap")) color(STRAP) translate([0,0,bicep_z-42]) difference() {
    scale([44, 44, 1]) cylinder(r=1, h=84, $fn=80); translate([0,0,-1]) scale([41.5, 41.5, 1]) cylinder(r=1, h=86, $fn=80); }
  if (on("cells")) color(CELLC) for (k=[0:3]) let(p0=[cos(60)*55, sin(60)*55], p1=[cos(135)*55, sin(135)*55], q=p0+(p1-p0)*k/3) translate([q[0], q[1], bicep_z-35]) cylinder(d=21, h=70, $fn=32);
  if (on("strap")) color(STRAP) difference() {                                         // armband pocket over the pack
    hull() for (a=[60,135]) translate([cos(a)*55, sin(a)*55, bicep_z-38]) cylinder(d=26, h=76, $fn=32);
    hull() for (a=[60,135]) translate([cos(a)*55, sin(a)*55, bicep_z-39]) cylinder(d=23, h=78, $fn=32);
    translate([0,0,bicep_z-50]) cylinder(r=44, h=100, $fn=80);
  }
  if (on("pcb")) color(PCB) translate([-30, 40, bicep_z+36]) rotate([0,0,0]) cube([30, 14, 1.4]);       // BMS
  if (on("chips")) color(CHIP) path([[-20, 50, bicep_z-40], [-30, 44, bicep_z-120], [-38, 34, elbow_z], [-28, 30, 200], [-12, hh(cuff_len)+gap+shell+3, cuff_len-6]], 3.2);
}

// ================= scene =================
if (on("shell")) color(PRINT) { cuff_back(); cuff_palm(); hand_side() palm_plate(); }
cuff_extras();
arm_extras();
hand_side() {
  thumb_on_plate() thumb_unit();
  index_on_plate() index_unit();
  hand_extras();
  // grip lock (holds the thumb + index closed on a hammer handle with no power)
  if (on("shell")) color(PRINT) housing();
  if (on("chips")) color(CHIP) bar();
  if (on("parts") && (only=="" || only=="grip_drums")) color(FINGER) lock_drums();
  if (on("steel")) color(STEEL) lock_steel();
  if (on("copper")) color(COPPER) solenoid_standin();
  if (on("hand")) color(SKIN, 0.4) own_hand();
}
