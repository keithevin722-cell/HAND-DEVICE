// HAND-DEVICE: test index finger on a rubber (TPU) spine
//
// One continuous TPU strip runs through the middle of the bones and is printed in his
// relaxed curve, so with the power off the finger springs back to a natural curl.
// The PETG bones clamp around the strip in two halves (back + palm) with M2 screws.
// Side cheeks at every joint stop the sideways wobble rubber alone would allow.
// Three strips with different joint thicknesses let you feel which spring is right.
//
// part = "assembly" | "spine" | "bone"      (bone: pick with bone= and half=)
part   = "assembly";
t_joint = 1.25;           // joint thickness of the strip: print 1.0, 1.25 and 1.5
bone   = 1;               // 0 base block, 1 proximal, 2 middle, 3 distal
half   = "back";          // "back" or "palm"
lay    = false;           // true = rotate to the print orientation

/* [His relaxed angles, degrees from straight: match a side photo of his good hand] */
rest = [40, 38, 12];      // knuckle (MCP), middle joint (PIP), tip joint (DIP)

/* [Sizes, mm] */
pitch = [14, 45, 26, 22];         // pivot-to-pivot length: base block, proximal, middle, distal
wid   = [19, 19, 17.5, 16.5, 14]; // width at each pivot (and the tip)
flat  = 0.8;                      // height = width x flat
gap   = 4;                        // joint gap (the bare strip)
W     = 7;                        // strip width (sideways)
t_s   = 2.4;                      // strip thickness inside the bones
rc    = 4;                        // side-cheek radius around each joint
cheek = 1.2;                      // cheek thickness
tend  = 1.3;                      // tendon hole (braided line or 0.8 mm cable)
ys    = 2.0;                      // strip sits this far toward the back of the finger, like a real hand:
                                  // the curl tendon gets ~2x the leverage of the straighten tendon
$fn = 48;

L = [for (i=[0:3]) pitch[i] - gap];
function wi(i) = wid[i];
function wo(i) = wid[i+1];

// frame of bone i: z runs along the bone, +y = back of finger, the strip lies in the y = ys plane
module frame(i) {
  if (i == 0) children();
  else frame(i-1) translate([0,ys,L[i-1]+gap/2]) rotate([rest[i-1],0,0]) translate([0,-ys,gap/2]) children();
}

// ---------- the TPU strip ----------
module spine() {
  for (i=[0:3]) frame(i) translate([0,ys,0]) {
    translate([-W/2, -t_s/2, i==0 ? 0 : 1.2]) cube([W, t_s, L[i] - (i==0 ? 1.2 : 2.4) - (i==3 ? -1.2 : 0)]);
    if (i < 3) {                                      // taper down into the joint
      hull() { translate([-W/2,-t_s/2,L[i]-1.3]) cube([W,t_s,0.1]); translate([-W/2,-t_joint/2,L[i]]) cube([W,t_joint,0.1]); }
      translate([-W/2,-t_joint/2,L[i]]) cube([W, t_joint, gap/2]);
      translate([0,0,L[i]+gap/2]) rotate([0,90,0]) cylinder(d=t_joint, h=W, center=true, $fn=24);
    }
    if (i > 0) {
      translate([-W/2,-t_joint/2,-gap/2]) cube([W, t_joint, gap/2]);
      hull() { translate([-W/2,-t_joint/2,0]) cube([W,t_joint,0.1]); translate([-W/2,-t_s/2,1.2]) cube([W,t_s,0.1]); }
    }
  }
}
module spine_holes(i, d) for (z = screw_z(i)) translate([0,0,z]) rotate([90,0,0]) cylinder(d=d, h=40, center=true, $fn=16);
// tendon heights: curl line low on the palm side, straighten line between the strip and the back surface
function hmin(i) = min(wi(i), wo(i))*flat;
function flex_y(i) = -(hmin(i)/2 - 2.6);
function ext_y(i)  = (ys + t_s/2 + hmin(i)/2) / 2;
function screw_z(i) = i==0 ? [L[0]*0.45] : i==3 ? [L[3]*0.4] : [L[i]*0.28, L[i]*0.72];
module spine_drilled() difference() {
  spine();
  for (i=[0:3]) frame(i) spine_holes(i, 2.3);
  // thickness marks on the base tab: 1, 2 or 3 notches
  n = t_joint < 1.1 ? 1 : t_joint < 1.4 ? 2 : 3;
  for (k=[1:n]) translate([-W/2-1, ys-t_s, 1+k*2.2]) cube([1.6, 2*t_s, 0.9]);
}

// ---------- bones ----------
module body(i) {
  w0 = wi(i); w1 = wo(i);
  hull() {
    scale([w0/2, w0*flat/2, 1]) cylinder(r=1, h=0.01);
    if (i == 3) translate([0, -w1*flat*0.08, L[i]+1.4]) scale([w1/2, w1*flat/2, w1*0.42]) sphere(r=1);   // rounded fingertip
    else translate([0,0,L[i]]) scale([w1/2, w1*flat/2, 1]) cylinder(r=1, h=0.01);
  }
}
module bone_solid(i) {
  w0 = wi(i); w1 = wo(i); h1 = w1*flat; h0 = w0*flat;
  difference() {
    union() {
      body(i);
      // side cheeks reaching over the next joint (bone i+1 is narrowed to fit between them)
      if (i < 3) for (sx=[-1,1]) hull() {
        translate([sx*(w1/2-cheek/2-0.6), 0, L[i]-rc]) cube([cheek, 2*rc, 0.1], center=true);
        translate([sx*(w1/2-cheek/2-0.6), 0, L[i]+gap/2]) rotate([0,90,0]) cylinder(r=rc, h=cheek, center=true);
      }
    }
    // narrowed root so the previous bone's cheeks fit around it (0.3 mm clearance each side)
    if (i > 0) for (sx=[-1,1]) translate([sx*(w0/2 - 0.6 - cheek - 0.3) + (sx>0 ? 0 : -20), -20, -1]) cube([20, 40, rc + gap/2 + 1.5]);
    // palm-side chamfers: 45 deg each side of the joint, so it can curl ~90 deg past straight
    if (i < 3) translate([0,ys-0.05,L[i]+gap/2]) rotate([45,0,0]) translate([-30,-60,0]) cube([60,60,60]);
    if (i > 0) translate([0,ys-0.05,-gap/2]) rotate([-45,0,0]) translate([-30,-60,-60]) cube([60,60,60]);
    // strip pocket (0.15 mm clearance)
    translate([-W/2-0.15, ys-t_s/2-0.1, -1]) cube([W+0.3, t_s+0.2, L[i]+3]);
    // tendons: pull line on the palm side, straighten line on the back side
    for (y=[flex_y(i), ext_y(i)]) translate([0, y, -1]) cylinder(d=tend, h=L[i]+(i==3?-3:2), $fn=16);
    if (i == 3) for (y=[flex_y(i), ext_y(i)]) translate([0, y, L[i]-4.2]) rotate([0,90,0]) cylinder(d=tend, h=w1, center=true, $fn=16);  // tie-off cross holes
    // screws: clearance + counterbore from the back, pilot in the palm half
    for (z = screw_z(i)) translate([0,0,z]) {
      rotate([-90,0,0]) cylinder(d=2.3, h=30, $fn=16);
      rotate([-90,0,0]) translate([0,0,h0*0.5-2.2]) cylinder(d=4.2, h=30, $fn=20);
      rotate([90,0,0]) cylinder(d=1.7, h=30, $fn=16);
    }
    // base block: two M3 mounting holes so it can clamp in a vise or bolt to the knuckle
    if (i == 0) for (x=[-5.5,5.5]) translate([x, 0, 4]) rotate([90,0,0]) cylinder(d=3.2, h=40, center=true, $fn=16);
  }
}
module bone_half(i, h) intersection() {
  bone_solid(i);
  translate([-50, h=="back" ? ys : ys-100, -50]) cube([100, 100, 200]);
}

// ---------- output ----------
if (part == "assembly") {
  color([0.2,0.2,0.22]) spine_drilled();
  for (i=[0:3]) frame(i) {
    color([0.93,0.74,0.62,0.55]) bone_half(i, "back");
    color([0.93,0.74,0.62,0.85]) bone_half(i, "palm");
  }
}
if (part == "spine") {
  if (lay) translate([0,0,W/2]) rotate([0,90,0]) spine_drilled();   // print on its side: the curve lies flat on the bed
  else spine_drilled();
}
if (part == "bone") {
  if (lay) rotate([half=="back" ? 90 : -90, 0, 0]) translate([0,-ys,0]) bone_half(bone, half);   // split face down on the bed
  else bone_half(bone, half);
}
