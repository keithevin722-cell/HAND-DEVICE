import sys; sys.path.insert(0,'..')
import numpy as np
from sim import solve
r,z,Br_,Bz,B,_=solve(sleeve=0,Lm=8,Li=1e-6,nmag=1,Rm=3,Rmax=40,Zpad=45); h=r[1]-r[0]
psi=np.cumsum(Bz*r[:,None],axis=0)*h*2*np.pi*1e-6   # flux through each radius, Wb
def run(N,awgd,m,off=3.,V=1.5,Ri=.25):
    fillod=min(7.9,5.1+N*(awgd*1.12)**2/.7/6.5); s=(r>5.1)&(r<max(fillod,5.5))
    c=np.cumsum(psi[s].mean(0))*h; f=lambda x:(np.interp(-x+4,z,c)-np.interp(-x-4,z,c))/8*N   # coil 8 mm tall
    X=np.linspace(0,60,1201); lam=f(X); g=-np.gradient(lam,X*1e-3)
    L=2*np.pi*(5.1+fillod)/2e3*N; R=L*1.72e-8/(np.pi*(awgd*1e-3)**2/4)
    x,v,t=off*1e-3,0,0; dt=1e-5; F0=0; ind=(N**2)*2.2e-8; i=0
    while t<.3:
        k=np.interp(x*1e3,X,g); i+=dt*(V-i*(R+Ri)-k*v)/ind; a=k*i/m-9.81
        F0=max(F0,k*i); v+=a*dt; x+=v*dt; t+=dt
        if x<off*1e-3: x=off*1e-3; v=0
        if v<0 : break
        if x>.05: break
    H=x-off*1e-3+max(v,0)**2/2/9.81
    return round(L,1),round(R,2),round(V/(R+Ri),2),round(F0,2),'N; jump cm',round(H*100,1)
for awg,d in ((26,.405),(28,.321),(30,.255),(32,.202),(34,.160)):
    for N in (100,150): print('AWG',awg,N,'turns: wire m, ohm, A, peak',run(N,d,float(sys.argv[1])/1000))
print('offsets',[ (o,run(150,.255,float(sys.argv[1])/1000,off=o)[-1]) for o in (1,2,3,4,5,6)])
