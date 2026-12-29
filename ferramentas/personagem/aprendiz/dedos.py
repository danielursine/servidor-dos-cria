import os, sys; sys.path[:0]=[os.path.dirname(__file__), os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
import numpy as np, json
from scipy.optimize import least_squares
S=os.path.join(os.environ['TRABALHO'],'')
z=np.load(S+'arte/mesh.npz'); V=z['V']*(1.8/1.9)*100; l=np.load(S+'arte/seg.npy')
D={'d':dict(im=([-12,-20],[-1.0,-2.7]),ma=([-12,-15,-19.5],[-4.7,-5.2,-6.2]),am=([-12,-15,-18],[-8.1,-8.4,-8.6])),
   'e':dict(im=([-12,-16,-20],[-.6,-1.1,-2.0]),ma=([-12,-15,-19],[-4.7,-4.9,-5.5]),am=([-12,-18],[-7.8,-7.9]))}
def corte(s,k,y): a,b=D[s][k]; return np.interp(-y,-np.array(a,float),b)
def dedo(s,P):
    """0 polegar, 1 indicador ... 4 minimo; P em cm, x para fora"""
    x,y,z=P.T; pol=(x<np.interp(-y,[0,12,15.8,17.4],[29.2,29.3,29.2,27.4]))&(z>-1.2)&(y>-17.6)
    r=np.where(z>corte(s,'im',y),1,np.where(z>corte(s,'ma',y),2,np.where(z>corte(s,'am',y),3,4))); return np.where(pol,0,r)
def seg(P,a,b): t=np.clip(((P-a)@(b-a))/((b-a)@(b-a)),0,1); return np.linalg.norm(P-a-t[:,None]*(b-a),axis=1)
if __name__=='__main__':
    out={}
    for s,lab,sg in (('d',5,-1),('e',4,1)):
        P=V[l==lab]*[sg,1,1]; k=dedo(s,P); out[s]=[]
        for d in range(5):
            Q=P[(k==d)&(P[:,1]<(-12.3 if d else -10.5))]; tip=Q[np.argmin(Q[:,1]+.5*Q[:,0])]
            top=Q[Q[:,1]>Q[:,1].max()-1.2].mean(0)
            x0=np.r_[top,top*.5+tip*.5+[(1.2 if d else 0),0,0],tip+[0,1,0],1.0]
            f=lambda q:np.minimum(seg(Q,q[:3],q[3:6]),seg(Q,q[3:6],q[6:9]))-q[9]
            r=least_squares(f,x0,loss='soft_l1',f_scale=.2); q=r.x; out[s].append(q.round(2).tolist()); print(s,d,len(Q),'B',q[:3].round(1),'M',q[3:6].round(1),'T',q[6:9].round(1),'r',q[9].round(2),'erro',np.abs(f(q)).mean().round(2))
    json.dump(out,open(S+'rig/dedos.json','w'))
