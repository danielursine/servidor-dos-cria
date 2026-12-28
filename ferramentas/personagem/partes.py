"""Separa a malha em partes numeradas pelas dobras e desenha mapas com os números (cab, cor, per .png)."""
import numpy as np
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
from PIL import Image,ImageDraw
z=np.load('mesh.npz');V,N,F,E,c=[z[k] for k in('V','N','F','E','c')];n=len(V)
ok=c>-3; e=E[ok[E[:,0]]&ok[E[:,1]]]
_,l=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),directed=False)
ct=np.bincount(l); good=ct>250; m=np.full(len(ct),-1); m[good]=np.argsort(np.argsort(-ct[good])); l=m[l]
A,B=np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]]
while (l<0).any():
    s=(l[A]>=0)&(l[B]<0); 
    if not s.any(): break
    l[B[s]]=l[A[s]]
np.save('seg.npy',l); print(l.max()+1)
rng=np.random.default_rng(3); C=rng.integers(70,235,(l.max()+2,3))
def vista(nome,ux,sx,dz,sd,y0,y1,x0,x1,k,col=None,rot=True):
    px=V[:,ux]*sx; s=(px>x0)&(px<x1)&(V[:,1]>y0)&(V[:,1]<y1)&(N[:,dz]*sd>-.15); P,Q,px,q=V[s],N[s],px[s],l[s]
    W,H=int((x1-x0)*k)+4,int((y1-y0)*k)+4; Z=P[:,dz]*sd; X=((px-x0)*k).astype(int);Y=((y1-P[:,1])*k).astype(int)
    r=max(2,int(k*.0032)); D=np.full(H*W,-9.); I=np.full(H*W,-1)
    ii=np.nonzero(s)[0]
    for dx in range(r):
        for dy in range(r):
            g=(np.minimum(Y+dy,H-1))*W+np.minimum(X+dx,W-1); np.maximum.at(D,g,Z)
    for dx in range(r):
        for dy in range(r):
            g=(np.minimum(Y+dy,H-1))*W+np.minimum(X+dx,W-1); t=Z>=D[g]-1e-9; I[g[t]]=ii[t]
    im=np.full((H*W,3),245,np.uint8); v=I>=0; J=I[v]
    lum=np.clip(.4*N[J,dz]*sd+.5*N[J,1]+.3*N[J,ux]*sx+.45,.25,1.1)[:,None]
    im[v]=np.clip((C[l[J]] if col is None else col[J])*lum,0,255); im=Image.fromarray(im.reshape(H,W,3)); d=ImageDraw.Draw(im)
    if rot:
        L=np.full(H*W,-1);L[v]=l[J];L=L.reshape(H,W)
        for a in np.unique(L):
            if a<0: continue
            yy,xx=np.nonzero(L==a)
            if len(yy)<150: continue
            j=np.argmin((yy-np.median(yy))**2+(xx-np.median(xx))**2); d.text((xx[j]-6,yy[j]-6),str(a),fill='white',stroke_width=2,stroke_fill='black')
    im.save(nome); return im
if __name__=='__main__':
    a=[vista('x.png',*q,.58,.96,-.2,.2,2400) for q in((0,1,2,1),(0,-1,2,-1))]; b=[vista('x.png',*q,.58,.96,-.22,.18,2400) for q in((2,-1,0,1),(2,1,0,-1))]
    b[1]=vista('x.png',2,1,0,-1,.58,.96,-.22,.18,2400); b[0]=vista('x.png',2,-1,0,1,.58,.96,-.18,.22,2400)
    w,h=a[0].size; o=Image.new('RGB',(2*w,2*h)); [o.paste(i,p) for i,p in zip(a+b,((0,0),(w,0),(0,h),(w,h)))]; o.save('cab.png')
    a=[vista('x.png',*q,-.05,.6,-.4,.4,1200) for q in((0,1,2,1),(0,-1,2,-1))]; w,h=a[0].size; o=Image.new('RGB',(2*w,h)); [o.paste(i,(j*w,0)) for j,i in enumerate(a)]; o.save('cor.png')
    a=[vista('x.png',*q,-.96,.08,-.4,.4,1200) for q in((0,1,2,1),(0,-1,2,-1))]; w,h=a[0].size; o=Image.new('RGB',(2*w,h)); [o.paste(i,(j*w,0)) for j,i in enumerate(a)]; o.save('per.png')
