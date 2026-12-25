import numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle as Rc
from sim import solve
r,z,Brr,Bz,B,_=solve(h=.125); h=r[1]-r[0]
psi=np.cumsum(Bz*r[:,None],axis=0)*h
fig,ax=plt.subplots(figsize=(13,6.4)); s=1
def box(x,y0,l,t,c,**k):
    for sg in (1,-1): ax.add_patch(Rc((x,y0 if sg>0 else -y0-t),l,t,fc=c,ec='#333',lw=.6,**k))
for k in range(8): ax.add_patch(Rc((-40+k*11,-3),3,6,fc='#8a8d93',ec='#333',lw=.6))
for k in range(7):
    x=-37+k*11; a,b=('#d9534f','#4a78c9') if k%2 else ('#4a78c9','#d9534f'); la,lb=('N','S') if k%2 else ('S','N')
    for i,(c,l) in enumerate(((a,la),(b,lb))):
        ax.add_patch(Rc((x+4*i,-3),4,6,fc=c,ec='#333',lw=.6)); ax.text(x+4*i+2,0,l,color='w',ha='center',va='center',fontsize=11,weight='bold')
box(-46,3.05,92,.45,'#d4a84b')
box(-33.4,3.75,66.8,.8,'#f4f1e8')
P=['#e07b39','#4f9d5d','#8064a8']
for k in range(9):
    x=-33+k*22/3+.4; box(x,4.55,22/3-.8,1.55,P[k%3])
    ax.text(x+3.27,5.3,'ABC'[k%3],color='w',ha='center',va='center',fontsize=9,weight='bold')
box(-33,6.2,66,.5,'#5d6066')
box(-37.4,3.75,4,6.25,'#f4f1e8')
ax.add_patch(Rc((-50,-6.5),4,13,fc='#f4f1e8',ec='#333',lw=.6)); ax.add_patch(Rc((46,-3.45),9,6.9,fc='#f4f1e8',ec='#333',lw=.6)); ax.plot(50.5,0,'o',mfc='w',mec='#333',ms=8)
for sg in (1,-1): ax.contour(z,sg*r,psi,levels=np.linspace(psi.min(),psi.max(),16)[1:-1],colors='k',linewidths=.55,alpha=.55,linestyles='solid')
def lab(t,xy,xt): ax.annotate(t,xy,xt,bbox=dict(fc='w',ec='none',pad=1.5),ha='center',fontsize=11,arrowprops=dict(arrowstyle='-',color='#333',lw=.9))
lab('4 of your 6 × 2 mm discs per\nstack, every other one flipped',(-22,2),(-24,17)); lab('Iron discs\n6 × 3 mm',(5.5,2),(4,17)); lab('9 coils, 3 phases (A B C)\n100 turns each',(21.5,5.6),(28,17))
lab('Steel wrap (optional)',(-8,-6.6),(-14,-17)); lab('Brass tube, 7 mm OD',(39,-3.3),(41,-17)); lab('Two-piece\nprinted spool',(-35.4,-9),(-35,-17.8)); lab('Cord + weight\nhooks here',(51,-1.2),(57,-12)); lab('Thin lines: magnetic field',(11,-9.5),(12,-17))
for x,l in ((-46,6),(40,6)): ax.add_patch(Rc((x,-3),l,6,fc='#f4f1e8',ec='#333',lw=.6))
ax.annotate('',(60,9),(48,9),arrowprops=dict(arrowstyle='<->',lw=2)); ax.text(54,10.2,'moves 10–12 mm',ha='center',fontsize=11)
ax.set_xlim(-54,66); ax.set_ylim(-21,21); ax.set_aspect('equal'); ax.axis('off'); ax.set_title('Magnet tendon test motor: 66 mm of coils, about 13.4 mm across',fontsize=14)
fig.savefig('diagram.png',dpi=130,bbox_inches='tight',facecolor='w')
