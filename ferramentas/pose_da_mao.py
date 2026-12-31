#!/usr/bin/env python3
"""Acha a pose da mão no relógio de bolso (fechado e aberto) e a crava em scripts/personagem/mao_do_relogio.gd.
A ponta de cada dedo tem que pousar no aro, sem atravessar a caixa nem a tampa; o polegar aperta a lateral.
Mesma conta do jogo: descanso * Quaternion.from_euler(graus), ordem YXZ.   Uso: python3 ferramentas/pose_da_mao.py"""
import json,os,struct,numpy as np
from scipy.optimize import minimize
from scipy.spatial.transform import Rotation as Q
AQUI=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
b=open(AQUI+'/recursos/personagem/mao_relogio.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); nos=j['nodes']
rest={q['name']:(np.array(q['translation']),Q.from_quat(q['rotation'])) for q in nos if 'translation' in q}
D=['indicador','medio','anelar','minimo']
# tamanho, giro e lugar da mão; raio e ângulo em que os quatro dedos e o polegar tocam o aro
par={'tam': 1.6, 'giro': -38, 'pa': 0.12, 'pos': [-0.018, -0.05, -0.07], 'rt': 0.0815, 'alvos': [62, 33, 7, -18], 'rp': 0.0865, 'ap': 152}; TAM=par['tam']; R=Q.from_euler('z',par['giro'],degrees=True); C=np.array(par['pos'])
def w(p): return R.apply(p*TAM)+C
eul=lambda e:Q.from_euler('YXZ',[e[1],e[0],e[2]],degrees=True)
def fk(cadeia,rot):
    t,q=rest['punho']; P=[]
    for k in cadeia:
        lt,lq=rest[k]; t=t+q.apply(lt); q=q*lq*eul(rot.get(k,(0,0,0))); P.append((t,q))
    return P
BIN=b[28+n:]
def le(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; T={5126:'<f4',5121:'u1',5123:'<u2'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    return np.frombuffer(BIN,T,a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],k)
A=j['meshes'][0]['primitives'][0]['attributes']; V=le(A['POSITION']).astype(float); J=le(A['JOINTS_0']); Wt=le(A['WEIGHTS_0']); NJ=[nos[i]['name'] for i in j['skins'][0]['joints']]
IB={k:m.reshape(4,4).T for k,m in zip(NJ,le(j['skins'][0]['inverseBindMatrices']).astype(float))}
pai={nos[c]['name']:q['name'] for q in nos for c in q.get('children',[]) if 'children' in q and q['name'] in NJ}
def pele(idx,rot):
    G={}
    def g(k):
        if k in G: return G[k]
        lt,lq=rest[k]; m=np.eye(4); m[:3,:3]=(lq*eul(rot.get(k,(0,0,0)))).as_matrix(); m[:3,3]=lt
        G[k]=(g(pai[k]) if k in pai else np.eye(4))@m; return G[k]
    M=np.stack([g(k)@IB[k] for k in NJ]); H=np.c_[V[idx],np.ones(len(idx))]
    return w(np.einsum('vk,vkij,vj->vi',Wt[idx],M[J[idx]],H)[:,:3])
nomes=np.array(NJ)[J]; dono=nomes[np.arange(len(J)),Wt.argmax(1)]
TOCA=np.array([i for i in range(len(V)) if any(w0>.02 and q.startswith('polegar') for q,w0 in zip(nomes[i],Wt[i]))])
PALMA=np.array([i for i in range(len(V)) if dono[i]=='punho' or dono[i].endswith('_0')])
def solido(p,tampa):
    """distancia aproximada ao relogio (corpo de revolucao): caixa arredondada em (r,z)"""
    r=np.hypot(p[...,0],p[...,1]); z=p[...,2]
    def cx(r,z,R,z0,z1):
        a=r-R; b=np.maximum(z0-z,z-z1); return np.where((a>0)&(b>0),np.hypot(np.maximum(a,0),np.maximum(b,0)),np.maximum(a,b))
    d=np.minimum(cx(r,z,.0850,-.0125,.0105),cx(r,z,.062,-.0235,.0))
    d=np.minimum(d,cx(r,z,.0760,0,.0122))
    if tampa: d=np.minimum(d,cx(r,z,.0775,0,.0185))
    return d
def raio(d,k): return TAM*{'indicador':.0080,'medio':.0082,'anelar':.0076,'minimo':.0066,'polegar':.0098}[d]*[1.12,1.0,.92,.86][k]
def amostra(P,d,ini):
    X=[];r=[]
    for k in range(ini,len(P)-1):
        for u in np.linspace(0,1,7): X.append(P[k][0]*(1-u)+P[k+1][0]*u); r.append(raio(d,min(3,k-ini))*(1-u)+raio(d,min(3,k-ini+1))*u)
    return w(np.array(X)),np.array(r)
def dedo(d,tampa,alvo):
    cad=[f'{d}_{k}' for k in range(5)]
    def rot(x): return {f'{d}_1':(-x[0],x[3],0),f'{d}_2':(-x[1],0,0),f'{d}_3':(-x[2],0,0)}
    a=np.radians(alvo); 
    def f(x):
        P=fk(cad,rot(x)); X,r=amostra(P,d,1); g=solido(X,tampa)-r
        t=X[-1]; rt=np.hypot(t[0],t[1]); at=np.arctan2(t[1],t[0]); da=np.arctan2(np.sin(at-a),np.cos(at-a))
        z=(.0185 if tampa else .0118)+r[-1]*.80
        e=np.array([rt-par['rt'],t[2]-z,da*.08*par.get('pa',1)])
        return 1e4*(e@e)*3+2e4*np.sum(np.minimum(g+.0010,0)**2)*3+2e-4*(x[3]**2)+1.5e-5*((x[2]-.65*x[1])**2)+1e-2*sum(max(0,lo-v)**2+max(0,v-hi)**2 for v,lo,hi in zip(x,(-12,5,5,-14),(85,105,75,14)))
    return min((minimize(f,x0,method='Powell',options=dict(maxiter=4000,xtol=1e-3,ftol=1e-7)) for x0 in ([10,55,40,0],[40,40,30,0],[0,80,50,0])),key=lambda s:s.fun),rot
def polegar(tampa,base=None):
    d='polegar'; cad=[k for k in ('polegar_0','polegar_1','polegar_3','polegar_4') if k in rest]
    rot=lambda x:{'polegar_0':x[0:3],'polegar_1':(x[3],x[4],0),'polegar_3':(x[5],0,0)}
    a=np.radians(par['ap'])
    def f(x):
        P=fk(cad,rot(x)); X,r=amostra(P,d,0); g=solido(pele(TOCA,rot(x)),tampa)
        t=X[-1]; m=X[-8]; rt=np.hypot(*t[:2]); rm=np.hypot(*m[:2]); at=np.arctan2(t[1],t[0]); da=np.arctan2(np.sin(at-a),np.cos(at-a))
        e=np.array([rt-par['rp'],t[2]-(.0185 if tampa else .0118)-r[-1]*.55,da*.08,.35*max(0,.092-rm)])
        return 1e4*(e@e)*3+par.get('pe',4e3)*np.sum(np.minimum(g-.0005,0)**2)+(3e-5*np.sum(np.square(x)) if base is None else 4e-3*np.sum(np.square(x-base)))+1e-3*sum(max(0,abs(v)-hi)**2 for v,hi in zip(x,(40,40,30,45,25,60)))
    return min((minimize(f,x0,method='Powell',options=dict(maxiter=5,xtol=1e-2,ftol=1e-5)) for x0 in ((np.zeros(6),[-15,-10,0,10,0,-20],[15,10,0,-20,0,-20]) if base is None else (base,))),key=lambda s:s.fun),rot,cad
out={}
for nome,tampa in (('FECHADA',True),('ABERTA',False)):
    o={}
    for i,d in enumerate(D):
        s,rot=dedo(d,tampa,par['alvos'][i]); P=fk([f'{d}_{k}' for k in range(5)],rot(s.x)); X,r=amostra(P,d,1); g=(solido(X,tampa)-r).min()
        o[d]=[round(float(v),1) for v in (s.x)]; print(nome,d,o[d],'custo %.3f'%s.fun,'ponta r %.4f z %.4f ang %.0f'%(np.hypot(*X[-1][:2]),X[-1][2],np.degrees(np.arctan2(X[-1][1],X[-1][0]))),'entra %.4f'%g)
    s,rot,cad=polegar(tampa,out.get('_x')); out.setdefault('_x',s.x); P=fk(cad,rot(s.x)); X,r=amostra(P,'polegar',0); o['polegar']=[[round(float(v),1) for v in rot(s.x)[k]] for k in ('polegar_0','polegar_1','polegar_3')]
    print(nome,'polegar',o['polegar'],'custo %.3f'%s.fun,'ponta r %.4f z %.4f ang %.0f'%(np.hypot(*X[-1][:2]),X[-1][2],np.degrees(np.arctan2(X[-1][1],X[-1][0]))),'entra %.4f'%solido(pele(TOCA,rot(s.x)),tampa).min(),'palma %.4f'%solido(pele(PALMA,rot(s.x)),tampa).min())
    out[nome]=o
p=AQUI+'/scripts/personagem/mao_do_relogio.gd'; t=open(p).read()
s='## Dobra das juntas [1, 2, 3] e abertura para o lado, em graus; do polegar, o giro das juntas 0, 1 e 3.\n'
for n in ('FECHADA','ABERTA'):
    s+='const %s := {'%n+', '.join('"%s": [%s]'%(k,', '.join('Vector3(%s)'%', '.join(map(str,q)) for q in v) if k=='polegar' else ', '.join(map(str,v))) for k,v in out[n].items())+'}\n'
s+='const TAM := %s\nconst GIRO := %s\nconst ONDE := Vector3(%s)\n'%(par['tam'],float(par['giro']),', '.join(map(str,par['pos'])))
i=t.index('# POSE:'); i=t.index('\n',i)+1; j=t.index('# FIM DA POSE'); open(p,'w').write(t[:i]+s+t[j:])
