"""Fecha os dedos em volta do cabo: acha os ângulos em que cada falange encosta no cilindro."""
import os, sys; sys.path[:0]=[os.path.dirname(__file__), os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
import numpy as np, json
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as R
S=os.path.join(os.environ['TRABALHO'],''); A=os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))+'/recursos/personagem/aprendiz_juntas.json'
j=json.load(open(S+'rig/aprendiz_juntas.json')); L={k:np.array(v)*100 for k,v in j['juntas'].items()}; D=j['dedos']; DN=['polegar','indicador','medio','anelar','minimo']
def cadeia(nm,s,r):
    ps=[]; g=R.identity(); p=np.zeros(3)
    for i in range(3): p=p+g.apply(L[f'{nm}{i+1}_{s}']); ps.append(p); g=g*r[i]
    ps.append(p+g.apply(np.array(D[f'{nm}_{s}']['ponta'])*100)); return np.array(ps)
def reta(P,c,ax): v=P-c; return np.linalg.norm(v-(v@ax)[:,None]*ax,axis=1)
am=np.linspace(0,1,7)[:,None]
def amostra(ps,i): return ps[i]*(1-am)+ps[i+1]*am
out={}
for s,sg in (('d',1),('e',-1)):
    kn=np.mean([L[f'{n}1_{s}'] for n in DN[1:]],0); zc=kn[2]; print(s,'nós',kn.round(1),{n:L[f'{n}1_{s}'].round(1).tolist() for n in DN})
    ax=np.array([0,0,1.])
    for rh,nome in ((1.9,'cabo'),(.5,'punho')):
        # centro do cabo: encostado na palma, logo abaixo dos nós
        c=np.array([kn[0]-sg*(1.5+rh+.75),kn[1]+.9,zc]); poses={}
        for nm in DN[1:]:
            v=np.array(D[f'{nm}_{s}']['eixo']); rf=D[f'{nm}_{s}']['raio']*100*.92
            def f(q):
                ps=cadeia(nm,s,[R.from_rotvec(v*t) for t in q]); d=[reta(amostra(ps,i),c,ax)-rh-rf for i in range(3)]
                return np.r_[np.r_[d[0][3:],d[1],d[2]],3*np.minimum(np.concatenate(d),0),.15*(q-[1.,1.2,.8]),2*np.maximum(q-[1.6,1.9,1.3],0),2*np.minimum(q,0)]
            r=least_squares(f,[.5,.6,.3],bounds=([0,.3,.1],[1.5,1.8,1.2])); q=r.x; ps=cadeia(nm,s,[R.from_rotvec(v*t) for t in q]); d=np.concatenate([reta(amostra(ps,i),c,ax)-rh-rf for i in range(3)]); print(nome,nm,np.degrees(q).round(),'folga %.2f..%.2f'%(d.min(),d.max()),'ponta',ps[3].round(1))
            for i in range(3): poses[f'{nm}{i+1}_{s}']=R.from_rotvec(v*q[i]).as_quat().round(4).tolist()
        # polegar: vem por dentro, por cima do cabo, e deita sobre o indicador e o médio
        nm='polegar'; rf=D[f'{nm}_{s}']['raio']*100*.85; zi=L[f'indicador1_{s}'][2]
        alvo=c+np.array([-sg*(rh+rf)*.80,-(rh+rf)*.62,zi-c[2]+1.2])
        def rs(q): return [R.from_rotvec(q[:3]),R.from_rotvec(q[3:6]),R.from_rotvec(q[6:9])]
        def f(q):
            ps=cadeia(nm,s,rs(q)); d=np.concatenate([reta(amostra(ps,i),c,ax)-rh-rf for i in (1,2)]); return np.r_[(ps[3]-alvo)*1.2,3*np.minimum(d,0),.5*d,.9*q[:3],1.0*q[3:6],1.0*q[6:9]]
        q=least_squares(f,np.zeros(9)).x; ps=cadeia(nm,s,rs(q)); d=np.concatenate([reta(amostra(ps,i),c,ax)-rh-rf for i in (1,2)]); print(nome,'polegar',np.degrees(np.linalg.norm(q.reshape(3,3),axis=1)).round(),'folga %.2f..%.2f'%(d.min(),d.max()),'ponta',ps[3].round(1),'alvo',alvo.round(1))
        for i,r in enumerate(rs(q)): poses[f'{nm}{i+1}_{s}']=r.as_quat().round(4).tolist()
        out.setdefault(nome,{}).update(poses)
        if nome=='cabo': out['centro_'+s]=(c/100).round(4).tolist(); print('centro do cabo',c.round(2))
j['pegada']=out; json.dump(j,open(A,'w'),separators=(',',':'))
