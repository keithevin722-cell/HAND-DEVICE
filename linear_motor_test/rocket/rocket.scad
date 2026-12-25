// Magnet rocket: one coil, 4 of the 6x2 mm discs, one AA battery.
part="both"; $fn=72;
bore=8.6; core=10.2; fl=16; coil0=3; coil1=11; rest=6; top=24;
module pad() difference(){
  union(){ cylinder(d1=52,d2=50,h=coil0);
    cylinder(d=core,h=top);
    translate([0,0,coil1-(fl-core)/2]) cylinder(d1=core,d2=fl,h=(fl-core)/2);  // 45 deg, no supports
    translate([0,0,coil1]) cylinder(d=fl,h=1.2);
  }
  translate([0,0,rest]) cylinder(d=bore,h=top);
  translate([0,0,top-1]) cylinder(d1=bore,d2=bore+1.2,h=1.01);
  for(a=[-12,12]) rotate(a) translate([20,0,-1]) cylinder(d=2.2,h=6);         // tie-down holes for the two wires
}
module rocket() difference(){                                                 // printed tail down
  union(){ cylinder(d=8,h=34); translate([0,0,34]) scale([1,1,2.2]) intersection(){sphere(d=8);translate([-5,-5,0])cube(10);}
    for(a=[0:120:240]) rotate(a) translate([0,-.6,0]) rotate([90,0,0]) mirror([0,0,1]) linear_extrude(1.2) polygon([[3,16.5],[9.5,23],[9.5,26],[3,32]]); }
  translate([0,0,-1]) cylinder(d=6.25,h=9.4);                                 // magnet pocket, 8.4 deep
  translate([0,0,8.39]) cylinder(d1=6.25,d2=0,h=3.2);
}
if(part=="pad") pad(); else if(part=="rocket") rocket(); else { color("orange") pad(); translate([0,0,rest]) color("white") rocket(); }
