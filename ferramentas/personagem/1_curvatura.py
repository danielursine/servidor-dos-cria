"""Mede a curvatura: as dobras côncavas separam cabelo, faixa, correias..."""
from ler import *; from scipy.sparse import coo_matrix,diags
V,N,F=glb(); n=len(V)
E=np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); E=np.unique(np.sort(E,1),axis=0)
d=V[E[:,1]]-V[E[:,0]]; L=np.linalg.norm(d,axis=1)+1e-9
# curvatura com sinal na aresta: >0 concavo
k=((N[E[:,1]]-N[E[:,0]])*d).sum(1)/L**2   # convexo>0
c=np.zeros(n);w=np.zeros(n)
for a in(0,1): np.add.at(c,E[:,a],k);np.add.at(w,E[:,a],1)
c/=w
A=coo_matrix((np.ones(len(E)*2),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(n,n)).tocsr(); D=diags(1/np.asarray(A.sum(1)).ravel())@A
cs=c.copy()
for _ in range(3): cs=.5*cs+.5*(D@cs)
print('curv pct',np.percentile(cs,[1,5,20,50,80,95,99]).round(1))
np.savez('mesh.npz',V=V,N=N,F=F,E=E,c=cs)
