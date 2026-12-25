// Mini coil toy: 5 coils walk a slug of three 3x2 mm magnets up a tube and pop up a little worm.
// Needs only PETG, magnet wire, 3 magnets and a AA battery. No glue: the wire clamps the halves.
part="scene"; $fn=64; lift=0;
bore=3.5; core=5.1; od=8.1; foot=3; w=3.2; fl=0.8; n=5; neck=5; floor_z=1.4;
top=foot+n*(w+fl); H=top+neck;
module body() difference(){
  union(){ cylinder(d=od,h=foot); cylinder(d=core,h=H);
    for(k=[1:n]) translate([0,0,foot+k*(w+fl)-fl]) cylinder(d=od,h=fl);
    translate([0,0,H-1]) cylinder(d=6.4,h=1); }
  translate([0,0,floor_z]) cylinder(d=bore,h=H);
  translate([core/2+0.05,-0.6,1]) cube([5,1.2,top]); }     // wire channel through every flange
module half() intersection(){ rotate([0,-90,0]) body(); translate([-60,-20,0]) cube([120,40,20]); }
module base() difference(){
  translate([-6,-10,0]) cube([20,20,3.4]);
  translate([0,0,0.8]) cylinder(d=od+0.25,h=5);
  for(i=[0:5]) translate([11,-7.75+i*3.1-0.3,1.6]) cube([5,0.6,3]); }  // six slits hold the six taps
module worm() intersection(){ union(){
    translate([-18.5,0,1.25]) rotate([0,90,0]) cylinder(d=3,h=19);
    difference(){ hull(){ translate([4,0,0]) cylinder(d=8,h=2.6); translate([1.5,0,0]) cylinder(d=7,h=2.6);}
      for(s=[-1,1]) translate([5,s*1.7,1.4]) cylinder(d=1.7,h=3);
      translate([2.6,0,1.4]) difference(){ cylinder(d=4,h=3); translate([0.9,0,-1]) cylinder(d=4.4,h=5);} } }
  translate([-30,-10,0]) cube([60,20,2.6]); }
if(part=="half") half(); if(part=="base") base(); if(part=="worm") worm();
if(part=="scene") difference(){ union(){ color([.95,.95,.92]) body(); color([1,.45,.12]) translate([0,0,-0.8]) base();
   for(k=[0:n-1]) color([[.85,.3,.2],[.9,.6,.1],[.25,.6,.3],[.2,.45,.85],[.5,.35,.7]][k]) translate([0,0,foot+k*(w+fl)]) difference(){cylinder(d=7.9,h=w);translate([0,0,-1])cylinder(d=core,h=9);} } }
if(part=="scene") color([.55,.8,.3]) translate([-1.25,0,34+4]) rotate([0,-90,180]) translate([0,0,-2.5]) worm();
