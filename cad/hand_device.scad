// HAND-DEVICE: parametric draft parts (v1, detailed)
// ALL SIZES ARE PLACEHOLDERS (typical adult hand) until real measurements
// from docs/measurements.md replace them. Units: mm.
//
// Export one part:  openscad -D 'part="index_proximal"' -o out.stl hand_device.scad
// Parts: index_proximal, index_middle, index_distal, thumb_proximal,
//        thumb_distal, swashplate, thumb_base, assembly, all
// Add -D 'cut=true' for a cutaway (render only, don't print).

part = "all";
cut  = false;
lay  = false;
ball = true;    // show the steel ball on thumb_base (set false when exporting STL)
from_stl = true; // assembly imports exported STLs (fast preview)   // render helper: lay finger parts horizontal

/* [Index finger: length, base width, tip width] */
index_prox   = [45, 19, 17.5];
index_mid    = [26, 17.5, 16.5];
index_dist   = [22, 16.5, 14];

/* [Thumb] */
thumb_prox   = [28, 21, 20];   // 4 mm shorter: the v2 ball joint sits 4 mm further out, so overall length is unchanged
thumb_dist   = [28, 20, 17];

/* [Construction] */
wall        = 1.6;   // shell wall
cap         = 1.8;   // end-cap thickness
flat        = 0.80;  // finger thickness / width
tendon_d    = 1.3;   // tendon bore (nitinol bundle in PTFE liner)
tube_od     = 3.2;   // internal tendon guide tube
flex_w      = 0.7;   // superelastic nitinol flexure strip slot
flex_l      = 8;
core_d      = 3.0;   // center wiring / coolant pass-through
pad_depth   = 0.7;   // pocket for TPU grip pad

/* [Thumb base underside relief: clears the bony point on his hand] */
relief_d      = 16;    // pocket diameter at its deepest (placeholder, measure the bump + 3 mm)
relief_depth  = 6.0;   // how far the point sticks out + ~1.5 mm clearance (placeholder)
relief_flare  = 2.3;    // countersink flare at the opening, so there's no hard edge
relief_offset = [0,0]; // move the pocket to sit over the point (x, y)
cushion_w     = 1.0;   // groove for a soft silicone/foam ring around the opening

base_ring  = [16.2, 13.2];  // thumb base tendon-hole rings (outside the relief pocket)
base_flange = 40;

/* [Index knuckle mini swashplate] */
k_plate_d = 20;     // mini swashplate diameter
k_plate_t = 3.6;
k_ring_r  = 7.2;    // 4 tendon points at 90 deg: EXT (back), LUM (palm), DI1 (thumb side), PI1 (middle side)
k_ball_d  = 4.76;   // 3/16" steel ball
k_pass_d  = 4.2;    // center pass-through for FDP + FDS tendons and wiring
k_side_max = 30;    // HARD LIMIT: side swing (toward thumb / middle finger), degrees each way

/* [Swashplate] */
swash_d  = 30;
swash_t  = 4.5;
ring_r   = [12, 8.5];
ring_n   = 6;
ball_d   = 6.35;     // 1/4" steel ball

PRINT = [1.0, 0.45, 0.12];   // orange PETG/nylon
STEEL = [0.78, 0.80, 0.84];
TENDON_F = [1.0, 0.55, 0.2];
TENDON_E = [0.45, 0.65, 1.0];

$fn = 72;

// ---------- helpers ----------
module slice(w, z, s=1) translate([0,0,z]) scale([1, flat, 1]) cylinder(d=w*s, h=0.01);
module eblob(w, z, sx=1, sy=1, sz=1, oy=0) translate([0, oy, z]) scale([w*sx/2, w*flat*sy/2, w*sz/2]) sphere(1, $fn=48);

// Organic outer body: rounded condyles at both joints, slight waist,
// knuckle bulge on the back, fleshy pad on the palm side.
module body(len, w0, w1, tip) {
  wm = (w0+w1)/2;
  hull() {
    eblob(w0, w0*0.22, 1, 1, 0.45);
    slice(w0, w0*0.22);
    slice(wm, len*0.5, 0.91);
    if (tip) {
      eblob(w1, len - w1*0.42, 1, 1, 0.95);
      eblob(w1, len - w1*0.55, 0.92, 0.9, 0.7, -w1*flat*0.10);
    } else {
      slice(w1, len - w1*0.22);
      eblob(w1, len - w1*0.22, 1, 1, 0.45);
    }
    // blended into the hull so they read as soft anatomy, not bumps
    eblob(w0, w0*0.42, 0.78, 1.12, 0.5, w0*flat*0.06);          // knuckle on the back
    eblob(wm, len*0.52, 0.86, 1.1, len/wm*0.62, -wm*flat*0.07); // fleshy palm pad
  }
}

module cavity(len, w0, w1, tip) {
  hull() {
    slice(w0-2*wall, cap);
    slice((w0+w1)/2-2*wall, len*0.5, 0.95);
    slice(w1-2*wall, len - cap - (tip ? w1*0.45 : 0));
  }
}

module tubes(len, w0, w1, tip) {
  ends = len - (tip ? w1*0.5 : 0);
  for (s=[-1,1]) translate([0, s*w1*flat*0.27, 0]) cylinder(d=tube_od, h=ends);
  cylinder(d=core_d+1.6, h=ends);
}
module bores(len, w0, w1, tip) {
  ends = len - (tip ? w1*0.5 : 0);
  for (s=[-1,1]) translate([0, s*w1*flat*0.27, -1]) cylinder(d=tendon_d, h=ends+(tip?0.6:2));
  translate([0,0,-1]) cylinder(d=core_d, h=ends+(tip?-1:2));
  if (tip) translate([0,0,ends-3]) scale([1,flat,1]) cylinder(d=w1*0.45, h=2.4);
}

module joints(len, w0, w1, tip, joint0=true) {
  for (z = tip ? [0] : joint0 ? [0, len] : [len]) {
    translate([-flex_l/2, -flex_w/2, z-4]) cube([flex_l, flex_w, 8]);
    for (x=[-flex_l/2+1.5, flex_l/2-1.5]) translate([x, -6, z + (z==0 ? 2.6 : -2.6)]) rotate([-90,0,0]) cylinder(d=1.1, h=12, $fn=16);
    translate([0,0,z + (z==0 ? 0.6 : -0.6)]) difference() {
      scale([1,flat,1]) cylinder(d=(z==0?w0:w1)+2, h=0.6, center=true);
      scale([1,flat,1]) cylinder(d=(z==0?w0:w1)-0.8, h=2, center=true);
    }
  }
}

module pad_pocket(len, w0, w1, tip) {
  wm=(w0+w1)/2;
  z0 = len*0.18; z1 = len*(tip?0.78:0.82);
  translate([0, -0.62*wm*flat + pad_depth, 0])
    hull() for (z=[z0,z1]) translate([0,0,z]) rotate([90,0,0]) cylinder(d=wm*0.62, h=5);
}

// LED pocket under the nail (2020-size addressable RGB LED, e.g. SK6805-2020),
// with a wire hole down to the center channel. Nail cap is printed in clear resin.
led_pocket = [3.0, 1.4, 3.0];   // x (width), y (depth into finger), z (along finger)
module nail_led(len, w1) {
  translate([0, w1*flat*0.5 - 0.5 - led_pocket[1], len - w1*0.75])
    translate([-led_pocket[0]/2, 0, -led_pocket[2]/2]) cube(led_pocket);
  // wire channel from LED pocket to center core
  hull() {
    translate([0, w1*flat*0.5 - 1.2, len - w1*0.75]) rotate([90,0,0]) cylinder(d=1.2, h=0.1, $fn=16);
    translate([0, 0, len - w1*0.75 - 3]) rotate([90,0,0]) cylinder(d=1.2, h=0.1, $fn=16);
  }
}
module tip_details(len, w1) {
  nail_led(len, w1);
  // nail plate: flat 0.5 mm pocket on the back of the tip
  translate([0, w1*flat*0.5 - 0.5, len - w1*1.05]) rotate([-4,0,0])
    hull() { translate([0,0,0]) scale([w1*0.30,1,1]) rotate([-90,0,0]) cylinder(r=1, h=4, $fn=48);
             translate([0,0,w1*0.62]) scale([w1*0.33,1,w1*0.25]) rotate([-90,0,0]) cylinder(r=1, h=4, $fn=48); }
  for (i=[0:6]) translate([0, -w1*flat*0.42, len - w1*0.95 + i*1.25])
    rotate([90,0,0]) difference() {
      cylinder(d=w1*0.62 - abs(i-3)*1.1, h=3, center=true, $fn=48);
      cylinder(d=w1*0.62 - abs(i-3)*1.1 - 0.5, h=4, center=true, $fn=48);
      translate([-w1,0,-5]) cube([2*w1,w1,10]);
    }
}

// Hidden flashlight in the index fingertip: a mid-power white LED (3535 size,
// ~0.5-1 W) on a small aluminum star, shining out through a 3 mm lens at the
// very end of the tip. A thin skin-tone silicone window hides the lens when off.
light_lens_d = 3.2;
light_led    = [4.0, 4.0, 2.4];
module flashlight(len, w1) {
  zl = len - w1*0.30;
  translate([-light_led[0]/2, -light_led[1]/2, zl]) cube(light_led);           // LED + heat spreader pocket
  translate([0,0,zl]) cylinder(d=light_lens_d, h=w1, $fn=32);                 // lens bore out the tip
  translate([0,0,zl+light_led[2]+0.8]) cylinder(d=light_lens_d+1.6, h=0.6, $fn=32); // lens seat
  hull() {                                                                     // power wires to the core
    translate([0,0,zl]) cylinder(d=1.4, h=0.1, $fn=16);
    translate([0,0,len - w1*0.5 - 1.5]) cylinder(d=1.4, h=0.1, $fn=16);
  }
}

module segment(p, tip=false, light=false, joint0=true) {
  len=p[0]; w0=p[1]; w1=p[2];
  color(PRINT) difference() {
    union() {
      difference() { body(len, w0, w1, tip); cavity(len, w0, w1, tip); }
      intersection() { tubes(len, w0, w1, tip); body(len, w0, w1, tip); }
      intersection() {
        body(len, w0, w1, tip);
        for (z=[len*0.33, len*0.66]) translate([0,0,z]) scale([1,flat,1]) cylinder(d=w0, h=1.2);
      }
    }
    bores(len, w0, w1, tip);
    joints(len, w0, w1, tip, joint0);
    if (!tip) pad_pocket(len, w0, w1, tip);
    if (tip) tip_details(len, w1);
    if (light) flashlight(len, w1);
  }
}

// ---------- thumb ball joint v2 (Dec 25) ----------
// v1 could not be assembled: the base post ran into the solid plate under the socket.
// Stack: thumb_base <- hex foot of ball_stud (M3 flat-head screw up from the pocket, runs into the
// ball as a steel core) <- keeper ring <- swashplate (solid socket roof takes the tendon load)
// <- thumb_proximal foot. Two M2 flat-head screws go up through keeper + swashplate into the foot.
piv_z   = 16.8;      // ball centre above the underside of the base flange
tb_d    = 8;         // thumb ball
sock_r  = tb_d/2 + 0.12;
sock_z  = 2.4;       // ball centre above the swashplate's underside
stem_r  = 2.0;
hex_af  = 6.0;  hex_h = 2.0;
post_top = piv_z - 6.0;
keep_t  = 1.6;
seat_z  = 8.0;       // top of the pedestal = where the thumb sits
tscrew_x = 6.3;      // two M2 screws on the x axis
module stadium(g=0, r=5.7, lobe=2.3) hull() { circle(r=r+g); for (s=[-1,1]) translate([s*tscrew_x,0]) circle(r=lobe+g); }
module ball_stud() color(STEEL) difference() {       // z=0 is the ball centre
  union() {
    sphere(d=tb_d, $fn=96);
    translate([0,0,-tb_d*sqrt(2)/2+stem_r]) cylinder(r1=stem_r, r2=tb_d/2*sin(45), h=tb_d*sqrt(2)/2-stem_r-tb_d/2*cos(45));  // 45 deg: prints with no support
    translate([0,0,post_top-piv_z-0.01]) cylinder(r=stem_r, h=6);
    translate([0,0,post_top-piv_z-hex_h]) cylinder(d=hex_af/cos(30), h=hex_h+0.3, $fn=6);
  }
  translate([0,0,post_top-piv_z-hex_h-1]) cylinder(d=2.6, h=hex_h+1+(piv_z-post_top)+2.2, $fn=24);   // M3 taps itself in
}
// Print this one: lying on a hex flat so the layers run along the neck (upright ones snapped, Dec 26).
// The ball gets a small flat where it touches the bed; one on the side does not affect the joint.
module ball_stud_flat() translate([0,0,hex_af/2]) rotate([90,0,0]) intersection() {
  ball_stud(); translate([-20,-hex_af/2,-20]) cube([40,40,40]); }
module tilt_cone(z0) // room for the stem at 30 deg tilt; z0 = underside, in ball-centre coordinates
  translate([0,0,z0-0.01]) cylinder(r1=stem_r/cos(30)+0.25-z0*tan(30), r2=stem_r/cos(30)+0.25, h=-z0+0.01, $fn=72);
module keeper() color(FINGER_K) difference() {       // same z as the swashplate
  linear_extrude(keep_t) stadium(-0.15);
  translate([0,0,sock_z]) { sphere(r=sock_r, $fn=96); tilt_cone(-sock_z); }
  for (s=[-1,1]) translate([s*tscrew_x,0,-1]) { cylinder(d=2.3, h=5, $fn=24); translate([0,0,0.99]) cylinder(d1=4.1, d2=2.3, h=1.1, $fn=24); }
}
FINGER_K = [0.25,0.25,0.28];
module swashplate() {
  color(PRINT) difference() {
    union() {
      hull() { cylinder(d=swash_d-1.6, h=swash_t); translate([0,0,0.8]) cylinder(d=swash_d, h=swash_t-1.6); }
      linear_extrude(seat_z) stadium();
    }
    translate([0,0,-0.01]) linear_extrude(keep_t+0.01) stadium(0.05);     // keeper recess
    translate([0,0,-1]) cylinder(r=sock_r, h=1+sock_z);                    // ball goes in from below
    translate([0,0,sock_z]) { sphere(r=sock_r, $fn=96); translate([0,0,sock_r-1]) cylinder(d=2.4, h=1.5, $fn=24); }  // + grease pocket
    for (s=[-1,1]) translate([s*tscrew_x,0,-1]) cylinder(d=2.3, h=20, $fn=24);
    for (r=[0:1]) for (i=[0:ring_n-1]) {
      a = i*360/ring_n + r*(180/ring_n);
      rotate([0,0,a]) translate([ring_r[r],0,-3]) cylinder(d=tendon_d+0.25, h=swash_t+6, $fn=24);
      rotate([0,0,a]) translate([ring_r[r],0,swash_t-0.6]) cylinder(d1=tendon_d+0.2, d2=tendon_d+1.6, h=0.7, $fn=24);
    }
    for (i=[0:ring_n-1]) { rotate([0,0,i*60+14]) translate([ring_r[0]+0.4,0,swash_t-0.4]) rotate([0,0,-90])
        linear_extrude(1) text(str(i+1), size=2.2, halign="center", valign="center", font="Liberation Sans:style=Bold"); }
    rotate([0,0,60]) translate([8.2,0,-1]) cylinder(d=2.4, h=20, $fn=24);   // sensor wires
    translate([swash_d/2-0.6,0,-1]) cylinder(d=1.6, h=swash_t+2, $fn=16);
  }
}
// foot on the thumb's first segment: flat seat, two M2 pilot holes, and side exits for the two
// tendons that bend the thumb tip (they run down to swashplate holes at 90 and 270 deg)
module thumb_proximal_v2() difference() {
  union() { segment(thumb_prox, joint0=false);
    hull() { linear_extrude(0.01) stadium(); intersection() { translate([0,0,4.6]) linear_extrude(1.6) stadium(); body(thumb_prox[0],thumb_prox[1],thumb_prox[2],false); } } }
  for (s=[-1,1]) translate([s*tscrew_x,0,-1]) cylinder(d=1.7, h=6.2, $fn=20);
  translate([0,0,-10]) cylinder(d=60,h=10);
  for (s=[-1,1]) { y=thumb_prox[2]*flat*0.27; hull() { translate([0,s*y,6.4]) sphere(d=1.8,$fn=20); translate([0,s*8.5,-1]) sphere(d=1.8,$fn=20); } translate([0,s*y,5.5]) cylinder(d=1.8,h=3,$fn=20); }
  hull() { translate([0,0,6.6]) sphere(d=2.4,$fn=20); rotate([0,0,60]) translate([8.2,0,-0.6]) sphere(d=2.4,$fn=20); }
}

// ---------- thumb base ----------
module thumb_base(show_ball=true) {
  color(PRINT) difference() {
    union() {
      hull() { cylinder(d=base_flange-1, h=2.4); translate([0,0,0.6]) cylinder(d=base_flange, h=1.2); }
      cylinder(d1=relief_d+2*relief_flare+3, d2=10.4, h=post_top);
    }
    for (r=[0:1]) for (i=[0:ring_n-1]) rotate([0,0,i*360/ring_n + r*(180/ring_n)])
      translate([base_ring[r],0,-1]) { cylinder(d=2.4, h=12, $fn=24); translate([0,0,2.6]) cylinder(d1=2.4, d2=3.6, h=0.9, $fn=24); }
    for (a=[0:90:270]) rotate([0,0,a+45]) translate([base_flange/2-2.6,0,-1]) { cylinder(d=2.7, h=6, $fn=24); translate([0,0,2.2]) cylinder(d1=2.7, d2=5, h=1.3, $fn=24); }
    rotate([0,0,60]) translate([12.9,0,-1]) cylinder(d=2.4, h=8, $fn=24);                    // sensor wires
    translate([0,0,post_top-hex_h-0.15]) cylinder(d=(hex_af+0.25)/cos(30), h=5, $fn=6);        // hex foot of the ball stud
    translate([0,0,-1]) cylinder(d=3.3, h=20, $fn=24);                                         // M3 screw
    translate([0,0,relief_depth-0.3]) cylinder(d1=6.2, d2=3.3, h=1.7, $fn=40);                 // flat head sits flush in the pocket roof
    translate([relief_offset[0], relief_offset[1], 0]) {
      translate([0,0,-0.01]) cylinder(d1=relief_d+2*relief_flare, d2=relief_d, h=relief_flare*0.8, $fn=64);
      cylinder(d=relief_d, h=relief_depth - relief_d*0.18, $fn=64);
      translate([0,0,relief_depth - relief_d*0.18]) scale([1,1,0.36]) sphere(d=relief_d, $fn=64);
      translate([0,0,-0.01]) difference() {
        cylinder(d=relief_d+2*relief_flare+0.8+2*cushion_w, h=0.9, $fn=64);
        cylinder(d=relief_d+2*relief_flare+0.8, h=2, center=true, $fn=64);
      }
    }
  }
  if (show_ball) translate([0,0,piv_z]) ball_stud();
}


// ---------- index knuckle (MCP) mini swashplate ----------
module index_knuckle() {
  color(PRINT) difference() {
    union() {
      hull() { cylinder(d=k_plate_d-1.2, h=k_plate_t); translate([0,0,0.6]) cylinder(d=k_plate_d, h=k_plate_t-1.2); }
      translate([0,0,k_plate_t]) cylinder(d1=k_plate_d-2, d2=index_prox[1]*0.82, h=3);   // seat for the proximal segment
    }
    // 4 tendon points: +Y back (EXT), -Y palm (LUM), +X thumb side (DI1), -X middle side (PI1)
    for (a=[0:90:270]) rotate([0,0,a]) translate([k_ring_r,0,-1]) cylinder(d=tendon_d+0.25, h=k_plate_t+6, $fn=24);
    labels=["DI1","EXT","PI1","LUM"];
    for (i=[0:3]) rotate([0,0,i*90]) translate([k_ring_r+0.2,0,k_plate_t+3-0.5]) rotate([0,0,90])
      linear_extrude(1) text(labels[i], size=1.6, halign="center", valign="center", font="Liberation Sans:style=Bold");
    // ball socket from below, and center pass-through for FDP/FDS
    translate([0,0,-0.6]) sphere(d=k_ball_d+0.15, $fn=40);
    cylinder(d=k_pass_d, h=20, $fn=32);
    for (a=[0,90]) rotate([0,0,a]) translate([-0.35, -(k_ball_d+3)/2, -1]) cube([0.7, k_ball_d+3, 2.2]);
    // screw holes to fix the proximal segment
    for (a=[45,225]) rotate([0,0,a]) translate([5,0,0]) cylinder(d=1.8, h=10, $fn=20);
  }
}

module index_base(show_ball=true) {   // mounts in the palm plate, carries the knuckle ball stud
  color(PRINT) difference() {
    union() {
      hull() { cylinder(d=k_plate_d+8, h=2.2); translate([0,0,0.5]) cylinder(d=k_plate_d+9, h=1.2); }
      cylinder(d1=13, d2=8, h=6);
      translate([0,0,6]) cylinder(d1=5, d2=3, h=1.6);
      // side-swing stops (thumb side +X, middle-finger side -X): the knuckle plate's
      // underside lands on these at k_side_max. Palm and back directions stay open for bending.
      // two posts per side, flanking the DI1 / PI1 tendon holes
      for (sx=[-1,1]) for (sy=[-1,1]) let(x=8*cos(30), c=7.6+k_ball_d/2-0.4, ztop=c+0.6-x*sin(k_side_max)-0.25)
        translate([sx*x, sy*4, 0]) hull() { translate([0,0,ztop-0.6]) cylinder(d=2.2, h=0.6, $fn=24); cylinder(d=3.2, h=1, $fn=24); }
    }
    for (a=[0:90:270]) rotate([0,0,a]) translate([k_ring_r+2,0,-1]) { cylinder(d=2.4, h=5, $fn=24); translate([0,0,2.3]) cylinder(d1=2.4, d2=3.4, h=0.8, $fn=24); }
    // FDP/FDS pass beside the stud (two holes) since the stud is solid
    for (s=[-1,1]) translate([s*3.2, -3.2, -1]) cylinder(d=1.8, h=10, $fn=20);
    for (a=[0:120:240]) rotate([0,0,a+30]) translate([(k_plate_d+8)/2-2.2,0,-1]) { cylinder(d=2.2, h=5, $fn=20); translate([0,0,1.7]) cylinder(d1=2.2, d2=4, h=1, $fn=20); }
    translate([0,0,4]) cylinder(d=2.5, h=6, $fn=20);
  }
  if (show_ball) color(STEEL) translate([0,0,7.6+k_ball_d/2-0.4]) sphere(d=k_ball_d, $fn=40);
}

// ---------- assembly preview ----------
module tendon_line(a, b, c) color(c) hull() { translate(a) sphere(0.45, $fn=8); translate(b) sphere(0.45, $fn=8); }

module index_finger(bend=14) {
  segment(index_prox);
  translate([0,0,index_prox[0]+0.6]) rotate([-bend,0,0]) {
    segment(index_mid);
    translate([0,0,index_mid[0]+0.6]) rotate([-bend,0,0]) segment(index_dist, true);
  }
  for (s=[-1,1]) tendon_line([0, s*index_prox[2]*flat*0.27, -26], [0, s*index_prox[2]*flat*0.27, 0], s<0?TENDON_F:TENDON_E);
}

module thumb_unit(tilt=22) {
  thumb_base();
  translate([0,0,piv_z]) rotate([tilt, 0, 18]) translate([0,0,-sock_z]) {
    swashplate(); keeper();
    translate([0,0,seat_z]) {
      thumb_proximal_v2();
      translate([0,0,thumb_prox[0]+0.6]) rotate([-16,0,0]) segment(thumb_dist, true);
    }
  }
  for (r=[0:1]) for (i=[0:ring_n-1]) let(a=i*360/ring_n + r*(180/ring_n), rr=base_ring[r])
    tendon_line([rr*cos(a), rr*sin(a), 0], [rr*cos(a)*0.55, rr*sin(a)*0.55, -24], (i%2==0)?TENDON_F:TENDON_E);
}

module P(n) if (from_stl) color(PRINT) import(str("../stl/", n, "_v1.stl")); else show(n);
module flexj(z, w, a) translate([0,-w*flat*0.42,z]) rotate([a,0,0]) translate([0,w*flat*0.42,0]) children();
module index_finger_s(bend=12, side=0, kflex=0) {
  P("index_base");
  color(STEEL) translate([0,0,7.6+k_ball_d/2-0.4]) sphere(d=k_ball_d, $fn=40);
  translate([0,0,7.6+k_ball_d/2-0.4]) rotate([kflex,side,0]) translate([0,0,0.6]) {
    P("index_knuckle");
    translate([0,0,k_plate_t+3]) index_chain(bend);
  }
  for (a=[0:90:270]) let(rr=k_ring_r+2) tendon_line([rr*cos(a), rr*sin(a), 0], [rr*cos(a)*0.6, rr*sin(a)*0.6, -22], (a==90||a==0)?TENDON_E:TENDON_F);
  for (x=[-3.2,3.2]) tendon_line([x,-3.2,0],[x*0.6,-2,-22], TENDON_F);
}
module index_chain(bend) {
  P("index_proximal");
  flexj(index_prox[0]+0.4, index_prox[2], bend) {
    P("index_middle");
    flexj(index_mid[0]+0.4, index_mid[2], bend) P("index_distal");
  }
}
module thumb_unit_s(tilt=22) {
  P("thumb_base");
  translate([0,0,piv_z]) ball_stud();
  translate([0,0,piv_z]) rotate([tilt, 0, 18]) translate([0,0,-sock_z]) {
    P("swashplate"); P("keeper");
    translate([0,0,seat_z]) {
      P("thumb_proximal");
      flexj(thumb_prox[0]+0.4, thumb_prox[2], 14) P("thumb_distal");
    }
  }
  for (r=[0:1]) for (i=[0:ring_n-1]) let(a=i*360/ring_n + r*(180/ring_n), rr=base_ring[r])
    tendon_line([rr*cos(a), rr*sin(a), 0], [rr*cos(a)*0.55, rr*sin(a)*0.55, -24], (i%2==0)?TENDON_F:TENDON_E);
}
module assembly() {
  translate([-30,0,0]) thumb_unit_s();
  translate([24,0,0]) index_finger_s();
}


// ---------- animation (part="animate", drive $t from 0 to 1) ----------
// Index curls and straightens; thumb circles on the swashplate, rolls toward
// the fingers, then curls its tip. Active pull tendons get thicker.
function ease(x) = (1 - cos(360*x)) / 2;          // 0 -> 1 -> 0 over one cycle
module tendon_a(a, b, c, on) color(c) hull() { translate(a) sphere(on ? 0.85 : 0.4, $fn=10); translate(b) sphere(on ? 0.85 : 0.4, $fn=10); }

module animate_scene(t) {
  curl  = ease(t);                    // index curl 0..1..0
  az    = 360 * t;                    // thumb tilt direction sweeps a full circle
  tilt  = 8 + 14 * ease(t*2 % 1);     // tilt opens and closes twice
  roll  = 25 * sin(360*t);            // roll toward / away from the fingers
  tcurl = ease((t + 0.25) % 1);       // thumb tip curl, offset in phase

  // thumb unit
  translate([-30,0,0]) {
    P("thumb_base");
    color(STEEL) translate([0,0,12.7+ball_d/2-0.6]) sphere(d=ball_d, $fn=48);
    translate([0,0,12.7+ball_d/2-0.6]) rotate([0,0,az]) rotate([tilt,0,0]) rotate([0,0,-az+roll]) translate([0,0,-swash_t-0.5]) {
      P("swashplate");
      translate([0,0,swash_t+3.5]) {
        P("thumb_proximal");
        flexj(thumb_prox[0]+0.4, thumb_prox[2], 4 + 40*tcurl) P("thumb_distal");
      }
    }
    // the tendons on the side the plate tilts toward are pulling
    for (r=[0:1]) for (i=[0:ring_n-1]) let(a=i*360/ring_n + r*(180/ring_n), rr=base_ring[r], d=abs(((a - az + 540) % 360) - 180))
      tendon_a([rr*cos(a), rr*sin(a), 0], [rr*cos(a)*0.55, rr*sin(a)*0.55, -24], (i%2==0)?TENDON_F:TENDON_E, d < 60);
  }
  // index finger on its knuckle swashplate: curls, and swings side to side
  // (side swing narrows as the knuckle bends, like real collateral ligaments)
  translate([24,0,0]) {
    b    = 4 + 62*curl;
    kfl  = 30*curl;                                   // knuckle bend
    side = 26*sin(720*t) * (1 - 0.85*curl);           // side swing (max 30, the hard stop), narrows when bent
    P("index_base");
    color(STEEL) translate([0,0,7.6+k_ball_d/2-0.4]) sphere(d=k_ball_d, $fn=40);
    translate([0,0,7.6+k_ball_d/2-0.4]) rotate([kfl, side, 0]) translate([0,0,0.6]) {
      P("index_knuckle");
      translate([0,0,k_plate_t+3]) {
        P("index_proximal");
        flexj(index_prox[0]+0.4, index_prox[2], b) {
          P("index_middle");
          flexj(index_mid[0]+0.4, index_mid[2], b*0.85) P("index_distal");
        }
      }
    }
    // knuckle tendons: EXT(+Y) LUM(-Y) DI1(+X) PI1(-X); thicker = pulling
    for (k=[[0,90,TENDON_E, curl<0.1 && sin(360*t)<0], [1,270,TENDON_F, curl>0.15], [2,0,TENDON_E, side>4], [3,180,TENDON_F, side<-4]])
      let(a=k[1], rr=k_ring_r+2) tendon_a([rr*cos(a), rr*sin(a), 0], [rr*cos(a)*0.6, rr*sin(a)*0.6, -22], k[2], k[3]);
    for (x=[-3.2,3.2]) tendon_a([x,-3.2,0],[x*0.6,-2,-22], TENDON_F, curl > 0.15 && sin(360*t) > 0);
  }
}

// ---------- layout ----------
module show(p) {
  if (p=="index_proximal") segment(index_prox);
  if (p=="index_middle")   segment(index_mid);
  if (p=="index_distal")   segment(index_dist, true, true);
  if (p=="thumb_proximal") thumb_proximal_v2();
  if (p=="ball_stud") translate([0,0,piv_z-post_top+hex_h]) ball_stud();   // hex foot on the bed
  if (p=="ball_stud_flat") ball_stud_flat();
  if (p=="keeper") keeper();
  if (p=="thumb_distal")   segment(thumb_dist, true);
  if (p=="swashplate")     swashplate();
  if (p=="thumb_base")     thumb_base(ball);
  if (p=="index_knuckle")  index_knuckle();
  if (p=="index_base")     index_base(ball);
  if (p=="assembly")       assembly();
  if (p=="animate")        animate_scene($t);
}

module cutaway() difference() { children(); translate([0,-60,-60]) cube([120,120,200]); }

if (part=="all") {
  names = ["index_proximal","index_middle","index_distal","thumb_proximal","thumb_distal","swashplate","thumb_base","index_knuckle","index_base"];
  for (i=[0:len(names)-1]) translate([i*40, 0, 0]) show(names[i]);
} else {
  fing = part!="swashplate" && part!="thumb_base" && part!="assembly" && part!="animate" && part!="index_knuckle" && part!="index_base" && part!="ball_stud" && part!="ball_stud_flat" && part!="keeper";
  rotate(lay && fing ? [0,90,0] : [0,0,0]) if (cut) cutaway() show(part); else show(part);
}
