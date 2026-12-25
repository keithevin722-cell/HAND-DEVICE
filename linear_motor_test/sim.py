"""Axisymmetric magnetostatic check of the tubular linear motor test piece.
Solves for psi = r*A_phi with finite volumes; iron saturates (iterated mu)."""
import numpy as np, scipy.sparse as sp, scipy.sparse.linalg as sl, sys
mu0=4e-7*np.pi
def solve(sleeve=0.5, Lm=8., Li=3., nmag=7, Rm=3., Br=1.30, Rs=6.2, h=0.125, flip=True, Lsl=66., Zpad=25., Rmax=26.):
    Lst=nmag*Lm+(nmag+1)*Li
    nr=int(Rmax/h); Z=Lst/2+Zpad; nz=int(2*Z/h)
    r=(np.arange(nr)+.5)*h; z=-Z+(np.arange(nz)+.5)*h
    R,ZZ=np.meshgrid(r,z,indexing='ij')
    s=ZZ+Lst/2; p=Lm+Li; k=np.floor((s-Li)/p); loc=(s-Li)-k*p
    inst=(s>0)&(s<Lst)&(R<Rm)
    mag=inst&(s>Li)&(loc<Lm)&(k<nmag); iron=inst&~mag
    M=np.where(mag,(np.where(k%2==0,1.,-1.) if flip else 1.)*Br/mu0,0.)
    if sleeve: iron=iron|((R>Rs)&(R<Rs+sleeve)&(abs(ZZ)<Lsl/2))
    mur=np.where(iron,500.,np.where(mag,1.05,1.))
    hm=h*1e-3; n=nr*nz; id=np.arange(n).reshape(nr,nz)
    for it in range(14):
        nu=1/(mu0*mur); rm=r*1e-3
        rf=np.arange(1,nr)*hm
        cr=.5*(nu[1:]+nu[:-1])/rf[:,None]          # faces between radial cells
        cz=.5*(nu[:,1:]+nu[:,:-1])/rm[:,None]
        d=np.zeros((nr,nz)); 
        d[1:]+=cr; d[:-1]+=cr; d[:,1:]+=cz; d[:,:-1]+=cz
        d[0]+=nu[0]/(rm[0]/2)*2; d[-1]+=2*nu[-1]/(Rmax*1e-3); d[:,0]+=2*nu[:,0]/rm; d[:,-1]+=2*nu[:,-1]/rm
        A=sp.coo_matrix((np.r_[d.ravel(),-cr.ravel(),-cr.ravel(),-cz.ravel(),-cz.ravel()],
          (np.r_[id.ravel(),id[1:].ravel(),id[:-1].ravel(),id[:,1:].ravel(),id[:,:-1].ravel()],
           np.r_[id.ravel(),id[:-1].ravel(),id[1:].ravel(),id[:,:-1].ravel(),id[:,1:].ravel()])),shape=(n,n)).tocsc()
        # J_phi = -dMz/dr (bound current); remanence term nu*Br handled with M/mur
        H=M/mur; b=np.zeros((nr,nz)); dH=(H[:-1]-H[1:])*hm/1.   # sheet current * dz
        b[:-1]+=dH/2; b[1:]+=dH/2
        psi=sl.spsolve(A,b.ravel()).reshape(nr,nz)
        Bz=np.gradient(psi,hm,axis=0)/rm[:,None]; Brr=-np.gradient(psi,hm,axis=1)/rm[:,None]
        B=np.hypot(Bz,Brr); 
        new=np.where(iron,np.clip(1+2.0/np.maximum(B,1e-3)*0+ np.where(B<1.4,1500,np.maximum(B,1e-3)/np.maximum(mu0*(200*np.exp((np.minimum(B,2.4)-1.4)*6.2)),1e-9)),2,1500),mur)
        if not iron.any() or it>3 and np.max(abs(new-mur)[iron]/mur[iron])<.03: break
        mur=np.where(iron,np.exp(.5*np.log(mur)+.5*np.log(new)),mur)
    return r,z,Brr,Bz,B,iron
if __name__=='__main__':
    pitch=22/3; w=pitch-.8; Ri,Ro=4.55,6.1; N=100; aw=np.pi*(.255e-3)**2/4     # AWG 30, 100 turns/coil
    Rc=N*2*np.pi*(Ri+Ro)/2*1e-3*1.72e-8/aw; Rab=6*Rc
    cen=(np.arange(9)-4)*pitch; xs=np.linspace(-6,6,241)
    print(f"coil {Rc:.2f} ohm, two phases in series {Rab:.2f} ohm")
    for name,kw in dict(no_sleeve=dict(sleeve=0),sleeve=dict(sleeve=.5),same_way=dict(sleeve=.5,flip=False)).items():
        r,z,Brr,Bz,B,iron=solve(**kw); h=r[1]-r[0]; s=(r>Ri)&(r<Ro)
        c=np.cumsum((2*np.pi*r[s,None]*1e-3*Brr[s]).mean(0)*N)*h
        K=np.array([[sum((np.interp(cen[i]-x+w/2,z,c)-np.interp(cen[i]-x-w/2,z,c))/w for i in range(p,9,3)) for x in xs] for p in range(3)])
        kab=abs(K[0]-K[1]).max(); km=(np.sqrt((K**2).sum(0))/np.sqrt(3*Rc))
        print(f"{name:10s} A-B hold {kab:.2f} N/A | 3-phase {km.min():.2f}-{km.max():.2f} N/sqrtW")
        for I in (.25,.5,1,1.5): print(f"   {I} A  {I*Rab:.1f} V {I*I*Rab:.1f} W  {I*kab:.1f} N = {I*kab/9.81*1000:.0f} g")
