import sys; sys.path.insert(0,'../linear_motor_test')
import numpy as np
from sim import solve
r,z,Brr,Bz,B,_=solve(sleeve=0,Lm=6,Li=1e-6,nmag=1,Rm=1.5,Br=1.3,Zpad=25,Rmax=20,h=.0625)
Ri,Ro,w,N=2.55,3.95,3.2,50; h=r[1]-r[0]; s=(r>Ri)&(r<Ro)
c=np.cumsum((2*np.pi*r[s,None]*1e-3*Brr[s]).mean(0)*N)*h
F=lambda d:abs(np.interp(d+w/2,z,c)-np.interp(d-w/2,z,c))/w*1000   # mN per amp, coil centre d mm from slug centre
R=N*np.pi*(Ri+Ro)*1e-3*0.339; I=1.5/(R+.3); m=3*np.pi*2.25*2*7.5e-3
print(f'coil {R:.2f} ohm, about {I:.1f} A from a AA, slug {m:.2f} g')
for d in (0.5,1,2,3,4,5,8): print(d,'mm:',round(F(d)*I,1),'mN =',round(F(d)*I/9.81,1),'g')
