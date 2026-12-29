"""Clipes do UAL no esqueleto do aprendiz. Quadro: metros, frente = -z, direita dele = +x."""
import os, sys; sys.path[:0]=[os.path.dirname(__file__), os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
import numpy as np, json, struct
from scipy.spatial.transform import Rotation as R, Slerp
from gltf_pecas import T as TT, C as CC
S=os.path.join(os.environ['TRABALHO'],'')
class Fonte:
    def __init__(s,f):
        b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); d=b[28+n:]; s.g=g
        def ac(i): a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); c=CC[a['type']]; return np.frombuffer(d,np.dtype(TT[a['componentType']]),a['count']*c,o).reshape(-1,c).astype(float)
        s.ac=ac; s.nos=g['nodes']; s.J=g['skins'][0]['joints']; s.nome=[s.nos[k]['name'] for k in s.J]; s.pai=[-1]*len(s.J)
        for i,k in enumerate(s.J):
            for f_ in s.nos[k].get('children',[]):
                if f_ in s.J: s.pai[s.J.index(f_)]=i
        s.ix={k:i for i,k in enumerate(s.nome)}; s.an={a['name']:a for a in g['animations']}
        s.t0=np.array([s.nos[k].get('translation',[0,0,0]) for k in s.J],float); s.q0=np.array([s.nos[k].get('rotation',[0,0,0,1]) for k in s.J],float)
    def glob(s,t,q):
        n=t.shape[0]; P=np.zeros_like(t); G=[None]*len(s.J)
        ordem=sorted(range(len(s.J)),key=lambda i:s.prof(i))
        for i in ordem:
            r=R.from_quat(q[:,i]); p=s.pai[i]
            if p<0: G[i]=r; P[:,i]=t[:,i]
            else: G[i]=G[p]*r; P[:,i]=P[:,p]+G[p].apply(t[:,i])
        return P,G
    def prof(s,i): return 0 if s.pai[i]<0 else 1+s.prof(s.pai[i])
    def clipe(s,nome,fps=30.):
        a=s.an[nome]; dur=max(s.g['accessors'][q['input']]['max'][0] for q in a['samplers']); n=int(round(dur*fps))+1; ts=np.linspace(0,dur,n)
        t=np.repeat(s.t0[None],n,0); q=np.repeat(s.q0[None],n,0)
        for c in a['channels']:
            if c['target']['node'] not in s.J: continue
            i=s.J.index(c['target']['node']); m=a['samplers'][c['sampler']]; tt=s.ac(m['input']).ravel(); v=s.ac(m['output']); u=np.clip(ts,tt[0],tt[-1]); pa=c['target']['path']
            if pa=='translation': t[:,i]=np.stack([np.interp(u,tt,v[:,k]) for k in range(3)],1)
            elif pa=='rotation': q[:,i]=Slerp(tt,R.from_quat(v))(u).as_quat() if len(tt)>1 else np.repeat(v[:1],n,0)
        return dur,t,q
if __name__=='__main__':
    for f in ('u1','u2'):
        u=Fonte(S+f'mov/{f}.glb'); P,G=u.glob(u.t0[None],u.q0[None]); print(u.nome)
        for k in ('root','pelvis','spine_02','neck_01','Head','clavicle_r','upperarm_r','lowerarm_r','hand_r','middle_01_r','thigh_r','calf_r','foot_r','ball_r','ball_leaf_r'):
            if k in u.ix: print(k,P[0,u.ix[k]].round(3),G[u.ix[k]].as_euler('xyz',degrees=True).round(0))
        for c in u.an:
            d,t,q=u.clipe(c); r=u.ix['root']; print(c,round(d,2),'raiz dz %.2f dx %.2f dy %.2f'%(t[-1,r,2]-t[0,r,2],t[-1,r,0]-t[0,r,0],t[-1,r,1]-t[0,r,1]),'giro',round(np.degrees((R.from_quat(q[-1,r])*R.from_quat(u.q0[r]).inv()).magnitude()),1), 't0',t[0,r].round(2))
