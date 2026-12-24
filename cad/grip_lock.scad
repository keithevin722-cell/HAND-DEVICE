// HAND-DEVICE: GRIP LOCK  (v1, Dec 24)
// Lets him hold a hammer without the nitinol carrying the load.
//
// How it works (one channel):
//   The tendon from the nitinol/solenoid yoke and the line that runs on to the finger
//   are both wound on one small drum (opposite directions, same radius, so 1:1).
//   Inside the drum is a one-way roller clutch (HF0612). Its inner race is a 6 mm
//   D-shaft with a small steel gear on the end.
//     UNLOCKED: the gear spins free, so the drum turns both ways. Normal hand.
//     LOCKED:   a tooth on the lock bar drops into the gear. Now the drum can still
//               turn in the CLOSING direction (the clutch free-wheels), but not in the
//               OPENING direction. The fingers close around the handle and stay there;
//               the load goes steel clutch -> shaft -> gear -> lock bar -> housing,
//               with no power and no heat in the nitinol.
//   The lock bar is a push-push latch (like a ball-point pen): one tap of a small
//   solenoid locks, the next tap releases. Nothing is powered while held either way.
//   The top of the bar is also a button he can press through his sleeve.
//
// Four channels: thumb flexor (FPL), thumb adductor (pulls it into the palm),
// index FDP, index FDS. Everything lives on the back of the cuff at the wrist,
// so the hand itself looks exactly the same.
//
// Units mm.  part = "box" | "housing" | "drum" | "bar" | "test_housing" | "test_drum"
part = "box";
standins = true;
$fn = 48;

/* [Bought parts] */
clutch = [10, 12];     // HF0612 drawn-cup roller clutch: OD, width (6 mm bore, 1.76 N*m rated)
press  = 9.85;         // press-fit bore for the clutch in PETG (test; ream to taste)
shaft_d = 6;           // 6 mm hardened D-shaft
gear = [14, 8];        // steel spur gear, module 1, 12 teeth, 6 mm bore, set screw: OD, face width
gear_teeth = 12;

/* [Drum] */
drum_w   = 14;
groove_d = 12;         // line radius 6 mm -> 150 N line pull = 0.9 N*m (half the clutch rating)
flange_d = 15.4;
groove_w = 3.2;
wall     = 2.4;        // housing side walls

/* [Layout on the cuff (cuff coordinates: z from wrist, +y back of forearm)] */
rows_z = [5, 20];      // two rows of two channels
row_x  = 14;           // drum centres at x = +-14
base_y = 27.4;         // cuff top surface at the wrist
axis_y = base_y + 6;   // drum axis (bottom sits down in the foam gap)
bar_travel = 2;

// ---------------- one channel ----------------
module drum() difference() {
  rotate([0,90,0]) cylinder(d=flange_d, h=drum_w, center=true);
  for (s=[-1,1]) translate([s*(drum_w/4), 0, 0]) rotate([0,90,0]) difference() {
    cylinder(d=flange_d+1, h=groove_w, center=true);
    cylinder(d=groove_d, h=groove_w+1, center=true);
  }
  rotate([0,90,0]) cylinder(d=press, h=clutch[1]+0.02, center=true);        // clutch press fit
  rotate([0,90,0]) cylinder(d=press+0.6, h=drum_w+2, center=true, $fn=6);   // (lead-in both ends)
  // line anchors: radial hole in each groove + knot pocket across
  for (s=[-1,1]) translate([s*(drum_w/4), 0, 0]) rotate([s*90,0,0]) { cylinder(d=1.2, h=8, $fn=12); translate([0,0,5.2]) cylinder(d=2.4, h=3, $fn=12); }
}
module channel_body() {    // two side walls with shaft holes, joined by a floor
  difference() {
    union() {
      for (s=[-1,1]) translate([s*(drum_w/2+0.6+wall/2), 0, 0]) cube([wall, flange_d+4, flange_d+5], center=true);
      translate([0, -flange_d/2-1.5, 0]) cube([drum_w+1.2+2*wall, 3, flange_d+5], center=true);
    }
    rotate([0,90,0]) cylinder(d=shaft_d+0.25, h=60, center=true);
  }
}
module standin_channel(gear_side=1) {
  color([.78,.8,.84]) rotate([0,90,0]) translate([0,0,-drum_w/2-3]) cylinder(d=shaft_d, h=drum_w+6+gear[1]+3);
  color([.78,.8,.84]) translate([gear_side*(drum_w/2+0.6+wall+1+gear[1]/2), 0, 0]) gear_shape();
  color([.5,.5,.55]) rotate([0,90,0]) cylinder(d=clutch[0], h=clutch[1]-0.5, center=true);
}
module gear_shape() rotate([0,90,0]) linear_extrude(gear[1], center=true)
  difference() { union() { circle(d=gear[0]-2.2); for (i=[0:gear_teeth-1]) rotate(i*360/gear_teeth) translate([gear[0]/2-1.6,0]) square([1.8,1.3], center=true); } circle(d=shaft_d); }

// ---------------- 4-channel box ----------------
function ch_pos(r, s) = [s*row_x, axis_y, rows_z[r]];
gear_x = row_x + drum_w/2 + 0.6 + wall + 1 + gear[1]/2;     // gear centre (outboard)

module housing() color([1,.45,.12]) difference() {
  union() {
    for (r=[0:1]) for (s=[-1,1]) translate(ch_pos(r,s)) channel_body();
    // floor plate following the cuff, + outer guide posts for the bar
    translate([-gear_x-6, base_y-0.5, rows_z[0]-10]) cube([2*gear_x+12, 3, rows_z[1]-rows_z[0]+20]);
    for (s=[-1,1]) for (z=[rows_z[0]-7, rows_z[1]+7]) translate([s*(gear_x+gear[1]/2+3), base_y, z]) cylinder(d=4, h=flange_d+2, $fn=24, center=false);
    // latch block for the push-push cam (centre front)
    translate([-4, base_y, (rows_z[0]+rows_z[1])/2-3]) cube([8, 16, 6]);
  }
  // line exits toward the Bowden at the wrist (z < 0) and in from the yokes (z+)
  for (r=[0:1]) for (s=[-1,1]) for (dx=[-1,1]) translate(ch_pos(r,s) + [dx*drum_w/4, groove_d/2, 0]) rotate([0,0,0]) cylinder(d=1.6, h=1, center=true);
  // guide-post holes (bar slides on them): 2.1 mm steel pins
  for (s=[-1,1]) for (z=[rows_z[0]-7, rows_z[1]+7]) translate([s*(gear_x+gear[1]/2+3), base_y-1, z]) cylinder(d=2.1, h=30, $fn=16);
  // heart-cam groove for the latch follower (push-push)
  translate([0, base_y+8, (rows_z[0]+rows_z[1])/2+3.01]) mirror([0,0,1]) linear_extrude(1.2) heart_cam();
}
module heart_cam() difference() {   // pen-click track, 2 mm travel + 1 mm catch
  offset(r=0.5) polygon([[0,-1.5],[2,1.5],[0.6,0.2],[0,0.9],[-0.6,0.2],[-2,1.5]]);
  offset(r=-0.1) polygon([[0,-0.6],[1.1,1.0],[0.5,0.3],[0,0.6],[-0.5,0.3],[-1.1,1.0]]);
}
// lock bar: a bridge over all four gears; a tongue drops into each gear's teeth
bar_y = axis_y + gear[0]/2 + 0.6;     // bar underside when UNLOCKED (tongue tips just clear the teeth)
module bar(locked=false) color([.15,.15,.16]) translate([0, locked ? -bar_travel : 0, 0]) difference() {
  union() {
    translate([-gear_x-gear[1]/2-6, bar_y+2.2, rows_z[0]-9]) cube([2*gear_x+gear[1]+12, 2.4, rows_z[1]-rows_z[0]+18]);
    for (r=[0:1]) for (s=[-1,1]) translate([s*gear_x, bar_y+0.6, rows_z[r]]) hull() {
      translate([0,1.8,0]) cube([gear[1]-1, 0.2, 6], center=true);
      translate([0,-0.6,0]) cube([gear[1]-1, 0.2, 1.4], center=true);     // tongue tip fits one tooth gap
    }
    translate([-5, bar_y+4.6, rows_z[0]-6]) cube([10, 1.6, 6]);           // press-button pad (through the sleeve)
  }
  for (s=[-1,1]) for (z=[rows_z[0]-7, rows_z[1]+7]) translate([s*(gear_x+gear[1]/2+3), base_y, z]) cylinder(d=4.4, h=30, $fn=24);
}
module solenoid_standin() color([.8,.45,.2]) translate([0, bar_y+11, (rows_z[0]+rows_z[1])/2]) rotate([90,0,0]) cylinder(d=10, h=6);   // Adafruit #2776 pushes the bar down

module lock_box(locked=false) {
  housing(); bar(locked);
  if (standins) {
    for (r=[0:1]) for (s=[-1,1]) translate(ch_pos(r,s)) { color([.93,.74,.62]) drum(); standin_channel(s); }
    solenoid_standin();
  }
}

// pieces by material, for the 3D viewer
module lock_drums()  for (r=[0:1]) for (s=[-1,1]) translate(ch_pos(r,s)) drum();
module lock_steel()  for (r=[0:1]) for (s=[-1,1]) translate(ch_pos(r,s)) standin_channel(s);

// ---------------- bench test: one channel + a fixed catch ----------------
// Print this first. Clamp the block to a bench, wind a line on the drum, and hang
// weight off it: it should hold 15 kg (150 N) in the opening direction and spin
// free in the closing direction. If it slips, the clutch needs a stiffer seat.
module test_housing() color([1,.45,.12]) difference() {
  union() {
    channel_body();
    translate([-(drum_w/2+0.6+wall), -flange_d/2-3, -flange_d/2-2.5-12]) cube([drum_w+1.2+2*wall+gear[1]+6, 3, flange_d+5+24]);   // clamp plate
    gx = drum_w/2+0.6+wall+1+gear[1]/2;
    translate([drum_w/2+0.6+wall, -flange_d/2-3, gear[0]/2+0.6]) cube([gear[1]+6, flange_d/2+3, 4]);   // fixed catch arm over the gear
    translate([gx, 0, gear[0]/2+0.6]) hull() { translate([0,0,1]) cube([gear[1]-1, 6, 0.2], center=true); translate([0,0,-1.4]) cube([gear[1]-1, 1.4, 0.2], center=true); }   // tongue in one tooth gap
  }
  for (z=[-flange_d/2-8, flange_d/2+8]) translate([0, -20, z]) rotate([-90,0,0]) cylinder(d=4.4, h=30, $fn=24);   // clamp/screw holes
  rotate([0,90,0]) cylinder(d=shaft_d+0.25, h=60, center=true);
}

if (part=="box") lock_box(false);
if (part=="box_locked") lock_box(true);
if (part=="housing") housing();
if (part=="drum") drum();
if (part=="bar") bar();
if (part=="test_housing") test_housing();
if (part=="test_drum") drum();
