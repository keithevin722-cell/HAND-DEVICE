"""Thumb mount check + spacer builder.
Makes a 6 mm spacer and a notched thumb base that fit the printed palm plate (PALMPLT10),
whose braces stand up to 5.7 mm in front of the ring face, then checks the joint for collisions.
Run after exporting the thumb STLs and stl/palm_plate_v1_placeholder.stl. Needs trimesh, manifold3d."""
import numpy as np, trimesh, manifold3d as mf
from trimesh.transformations import rotation_matrix as R, translation_matrix as T
d=np.radians; S='/home/claude/hand-device/stl/'
def M(m):
    m=m.copy(); m.merge_vertices(); return mf.Manifold(mf.Mesh(np.asarray(m.vertices,np.float32),np.asarray(m.faces,np.uint32)))
L=lambda n:trimesh.load(S+n+'_v1.stl')
P={n:L(n) for n in 'thumb_base ball_stud keeper swashplate thumb_proximal thumb_distal'.split()}
for n,m in P.items(): print(n,m.is_watertight,len(m.split(only_watertight=False)),(m.bounds[1]-m.bounds[0]).round(1))
PV,SZ,ST=16.8,2.4,8.
TOP=T([34,-8,32])@R(d(14),[1,0,0])@R(d(62),[0,1,0])@T([0,0,3]); inv=np.linalg.inv(TOP)
plate=M(trimesh.load(S+'palm_plate_v1_placeholder.stl').apply_transform(inv))   # plate seen from the thumb ring
stud=P['ball_stud'].copy().apply_transform(T([0,0,PV-8])); base=P['thumb_base']; fixed=M(base)+M(stud)
cyl=lambda r,p,q:trimesh.creation.cylinder(r,segment=[p,q],sections=48)
c=lambda r,a,z:[r*np.cos(d(a)),r*np.sin(d(a)),z]
h=6.
crop=plate^M(cyl(24,[0,0,.05],[0,0,30]))
dil=mf.Manifold.minkowski_sum(crop, mf.Manifold.sphere(.35,12)) if hasattr(mf.Manifold,'minkowski_sum') else None
print('dilated',dil and round(dil.volume()),round(crop.volume()))
hol=mf.Manifold()
for a in (45,135,225,315): hol+=M(cyl(1.4,c(17.4,a,-1),c(17.4,a,h+1)))
slots=mf.Manifold()
for i in range(6):
    s=M(cyl(1.3,c(13,i*60,-1),c(13,i*60,h+1)))+M(cyl(1.3,c(16.4,i*60,-1),c(16.4,i*60,h+1))); slots+=mf.Manifold.batch_hull([s])
sp=M(cyl(20,[0,0,0],[0,0,h]))-M(cyl(14.6,[0,0,-1],[0,0,h+1]))-hol-slots
sp=sp-dil
parts=sorted(sp.decompose(),key=lambda x:-x.volume()); print('spacer pieces',[round(x.volume()) for x in parts])
nb=M(base)-dil.translate([0,0,-h]); bp=sorted(nb.decompose(),key=lambda x:-x.volume()); print('base pieces',[round(x.volume()) for x in bp],'was',round(base.volume))
def tm(x): m=x.to_mesh(); return trimesh.Trimesh(np.asarray(m.vert_properties)[:,:3],m.tri_verts)
top=parts[0]^M(cyl(20,[0,0,h-.4],[0,0,h-.1])); ann=np.pi*(400-14.6**2)*.3; bot=parts[0]^M(cyl(20,[0,0,.1],[0,0,.4]))
print('seat area top %',round(top.volume()/ann*100),'bottom %',round(bot.volume()/ann*100))
for a in (45,135,225,315):
    w=M(cyl(3.2,c(17.4,a,0),c(17.4,a,h))); print(a,'spacer around screw %',round((parts[0]^w).volume()/((w-M(cyl(1.4,c(17.4,a,-1),c(17.4,a,h+1)))).volume())*100),'base around screw %',round((bp[0]^M(cyl(2.4,c(17.4,a,0),c(17.4,a,1.1)))).volume()/(np.pi*(2.4**2-1.35**2)*1.1)*100),'head r2.3 hits',round((plate^M(cyl(2.3,c(17.4,a,h+1.2),c(17.4,a,h+4)))).volume(),1),'thin driver r1.6 hits',round((plate^M(cyl(1.6,c(17.4,a,h+2),c(17.4,a,h+60)))).volume(),1))
tm(parts[0]).export(S+'thumb_spacer_v1.stl'); tm(bp[0]).export(S+'thumb_base_spacer_v1.stl')

# collision check with the final parts, spacer fitted
sw=P['swashplate']; kp=P['keeper']; pr=P['thumb_proximal'].copy().apply_transform(T([0,0,ST])); dl=P['thumb_distal'].copy().apply_transform(T([0,0,ST])@T([0,-20*.8*.42,28.4])@R(d(6),[1,0,0])@T([0,20*.8*.42,0]))
mv=[M(sw)+M(kp),M(pr),M(dl)]; F=(bp[0]+M(stud)).translate([0,0,h])
print('spacer/plate',round((parts[0]^plate).volume(),2),'base+stud/plate',round((F^plate).volume(),2),'base/spacer',round((F^parts[0]).volume(),2),'keeper/swash',round((M(sw)^M(kp)).volume(),2),'thumb/swash',round((M(sw)^M(pr)).volume(),2))
w=0
for a in (0,10,20,30):
    for dd in range(0,360,15) if a else [0]:
        G=(T([0,0,h+PV])@R(d(dd),[0,0,1])@R(d(a),[1,0,0])@R(d(-dd),[0,0,1])@T([0,0,-SZ]))[:3]
        for x in mv: y=x.transform(G); w=max(w,(plate^y).volume(),(F^y).volume(),(parts[0]^y).volume())
print('worst moving overlap, 0-30 deg in 24 directions: %.2f mm3'%w)
