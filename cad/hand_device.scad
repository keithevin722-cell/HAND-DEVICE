// HAND-DEVICE: parametric draft parts (v0)
// ALL SIZES ARE PLACEHOLDERS (typical adult hand) until real measurements
// from docs/measurements.md replace them. Units: mm.
//
// Render one part:  openscad -D 'part="index_proximal"' -o out.stl hand_device.scad
// Parts: index_proximal, index_middle, index_distal, thumb_proximal,
//        thumb_distal, swashplate, thumb_base, all

part = "all";

/* [Index finger: length, base width, tip width] */
index_prox   = [45, 19, 17.5];
index_mid    = [26, 17.5, 16.5];
index_dist   = [22, 16.5, 14];

/* [Thumb] */
thumb_prox   = [32, 21, 20];
thumb_dist   = [28, 20, 17];

/* [Construction] */
wall        = 1.6;   // shell wall
cap         = 1.6;   // end-cap thickness
depth_ratio = 0.82;  // finger thickness / width (fingers are slightly flat)
tendon_d    = 1.3;   // tendon hole (nitinol bundle / PTFE liner)
flex_w      = 0.7;   // slot for superelastic nitinol flexure strip
flex_l      = 7;
core_d      = 3.0;   // center wiring/coolant pass-through

/* [Swashplate] */
swash_d      = 30;
swash_t      = 4.5;
ring_r       = [12, 8.5];   // outer / inner tendon rings
ring_n       = 6;           // points per ring -> 12 total
ball_d       = 6.35;        // 1/4" steel ball (RC ball link)

$fn = 64;

// ---------- finger segment ----------
// Hollow tapered shell along +Z, closed caps with tendon holes:
// flexor (palm side, -Y), extensor (back side, +Y), plus flexure slot.
module section(w, z) translate([0,0,z]) scale([1, depth_ratio, 1]) cylinder(d=w, h=0.01);

module shell(len, w0, w1, tip) {
  difference() {
    hull() { section(w0, 0); section(w1, len);
             if (tip) translate([0,0,len]) scale([1,depth_ratio,depth_ratio]) sphere(d=w1*0.98); }
    hull() { section(w0-2*wall, cap); section(w1-2*wall, len-cap); }
  }
}

module seg_holes(len, w0, w1, tip) {
  // tip segments: tendons anchor inside, so holes only at the base end
  for (z = tip ? [-1] : [-1, len-cap-1]) {
    w = (z < 0) ? w0 : w1;
    // flexor + extensor tendon holes
    for (s = [-1, 1]) translate([0, s*w*depth_ratio*0.30, z]) cylinder(d=tendon_d, h=cap+2+w);
    // flexure strip slot (centered, joint axis along X)
    translate([-flex_l/2, -flex_w/2, z]) cube([flex_l, flex_w, cap+2]);
    translate([0,0,z]) cylinder(d=core_d, h=cap+2);
  }
}

module segment(p, tip=false) {
  len = p[0]; w0 = p[1]; w1 = p[2];
  difference() { shell(len, w0, w1, tip); seg_holes(len, w0, w1, tip); }
}

// ---------- swashplate ----------
module swashplate() {
  difference() {
    union() {
      cylinder(d=swash_d, h=swash_t);
      // ball cup boss
      translate([0,0,swash_t]) cylinder(d1=ball_d+5, d2=ball_d+3, h=2.5);
    }
    // tendon points: two rings, offset so pulls blend
    for (r = [0:1]) for (i = [0:ring_n-1]) {
      a = i*360/ring_n + r*(180/ring_n);
      // angled 12 deg tangentially (alternating) for thumb roll
      rotate([0,0,a]) translate([ring_r[r],0,-1])
        rotate([0, 0, 0]) rotate([ (i%2==0 ? 12 : -12), 0, 0]) cylinder(d=tendon_d+0.2, h=swash_t+2);
    }
    // ball socket (snap-in, slightly under half)
    translate([0,0,swash_t+0.4]) sphere(d=ball_d+0.15);
    translate([0,0,-1]) cylinder(d=core_d, h=swash_t+4);
    // thumb mount screw holes
    for (a=[45,225]) rotate([0,0,a]) translate([4.6,0,swash_t-3]) cylinder(d=2.2, h=6);
  }
}

// ---------- thumb base (mounts to palm plate, carries ball stud) ----------
module thumb_base() {
  difference() {
    union() {
      cylinder(d=swash_d+6, h=3);           // flange to palm plate
      cylinder(d=12, h=11);                 // post
      translate([0,0,11+ball_d/2-0.5]) sphere(d=ball_d);  // stand-in for steel ball
    }
    // 12 tendon pass-throughs matching the plate rings
    for (r=[0:1]) for (i=[0:ring_n-1]) rotate([0,0,i*360/ring_n + r*(180/ring_n)])
      translate([ring_r[r]+1.5,0,-1]) cylinder(d=2.4, h=5);   // fits PTFE liner
    // flange screws
    for (a=[0:90:270]) rotate([0,0,a+45]) translate([(swash_d+6)/2-3,0,-1]) cylinder(d=2.6, h=5);
    translate([0,0,-1]) cylinder(d=core_d, h=12);
  }
}

// ---------- layout ----------
module show(p) {
  if (p=="index_proximal") segment(index_prox);
  if (p=="index_middle")   segment(index_mid);
  if (p=="index_distal")   segment(index_dist, true);
  if (p=="thumb_proximal") segment(thumb_prox);
  if (p=="thumb_distal")   segment(thumb_dist, true);
  if (p=="swashplate")     swashplate();
  if (p=="thumb_base")     thumb_base();
}

if (part=="all") {
  names = ["index_proximal","index_middle","index_distal","thumb_proximal","thumb_distal","swashplate","thumb_base"];
  for (i=[0:len(names)-1]) translate([i*38, 0, 0]) show(names[i]);
} else show(part);
