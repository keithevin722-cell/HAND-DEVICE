// Tubular linear motor TEST PIECE (Dec 25). Separate experiment: not part of the hand yet.
// Rod: 7 magnet stacks (4 discs of 6x2 mm each) + 8 iron discs (6x3 mm) in a 7 mm OD tube, like poles facing.
// Stator: 9 coils in 3 phases on a two-piece spool, optional steel wrap.
part = "cutaway"; // cutaway | spool_half | plate | top_cap | bottom_plug
$fn = 96;
mag_d=6; mag_l=8; iron_l=3; n_mag=7; tube_od=7;
n_coil=9; pitch=2*(mag_l+iron_l)/3; fl=0.8;       // coil spacing, flange thickness
bore=7.5; core_od=9.1; flange_od=12.4;             // 19/64 in drill shank = 7.5 mm mandrel
collar_d=20; collar_h=4; plug=6; lift=0;
spool_l = collar_h + n_coil*pitch + fl;
module spool() difference() {                      // axis z, collar on top at z=0, coils below
  union() {
    translate([0,0,-collar_h]) cylinder(d=collar_d,h=collar_h);
    translate([0,0,-spool_l]) cylinder(d=core_od,h=spool_l);
    for(k=[0:n_coil]) translate([0,0,-collar_h-k*pitch-fl]) cylinder(d=flange_od,h=fl);
  }
  translate([0,0,-spool_l-1]) cylinder(d=bore,h=spool_l+2);
  // lead channel: runs down all flanges and out through the collar
  translate([core_od/2+0.05,-0.9,-spool_l-1]) cube([10,1.8,spool_l+2]);
}
module spool_half() intersection(){                // split face on the bed
  rotate([0,-90,0]) spool();
  translate([-200,-50,0]) cube([400,100,50]); }
module plate() difference() {                      // clamp to a bench, hole overhanging the edge
  hull() for(x=[5,85],y=[-17,17]) translate([x,y,0]) cylinder(r=5,h=5);
  translate([20,0,-1]) cylinder(d=14.5,h=8);
  translate([20,-1.5,-1]) cube([18,3,8]);          // slot for the coil leads
}
module top_cap() { cylinder(d=13,h=4); cylinder(d=5.9,h=4+plug); }
module bottom_plug() difference() { union(){ cylinder(d=6.9,h=9); cylinder(d=5.9,h=9+plug); }
  translate([0,0,4.5]) rotate([90,0,0]) cylinder(d=2.4,h=20,center=true); }
module coils() for(k=[0:n_coil-1]) color([[.85,.3,.2],[.25,.6,.3],[.2,.4,.85]][k%3])
  translate([0,0,-collar_h-(k+1)*pitch]) difference(){ cylinder(d=12.2,h=pitch-fl); translate([0,0,-1]) cylinder(d=core_od,h=9);}
module rod() translate([0,0,lift]) {
  color([.8,.65,.3]) translate([0,0,-92]) difference(){ cylinder(d=7,h=92); translate([0,0,-1]) cylinder(d=6.1,h=94);}
  for(k=[0:n_mag-1]) translate([0,0,-plug-iron_l-k*11-8]) { a=k%2;
    color(a?[.8,.15,.15]:[.15,.3,.8]) cylinder(d=6,h=4); color(a?[.15,.3,.8]:[.8,.15,.15]) translate([0,0,4]) cylinder(d=6,h=4);}
  color([.45,.45,.48]) for(k=[0:n_mag]) translate([0,0,-plug-3-k*11]) cylinder(d=6,h=3);
  color("white") translate([0,0,4]) rotate([180,0,0]) top_cap();
  color("white") translate([0,0,-101]) bottom_plug(); }
module cutaway() { difference(){ union(){ color([.95,.95,.92]) spool(); coils();
    color([.6,.62,.65]) translate([0,0,-spool_l]) difference(){cylinder(d=13.4,h=spool_l-collar_h);translate([0,0,-1])cylinder(d=12.4,h=90);}
    color([1,.45,.12]) translate([-20,0,-collar_h-5]) plate(); rod(); }
  translate([-60,-60,-150]) cube([260,60,200]); } }
if(part=="cutaway") cutaway(); if(part=="spool_half") spool_half(); if(part=="plate") plate();
if(part=="top_cap") top_cap(); if(part=="bottom_plug") bottom_plug();
