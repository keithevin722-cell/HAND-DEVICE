use <cuff_palm.scad>
// fit-test version: hinge lugs removed, wrist end cut flat so it stands on its whole edge
translate([0,0,-1.5]) intersection() { palm_plate(); translate([-100,-100,1.5]) cube([200,200,200]); }
