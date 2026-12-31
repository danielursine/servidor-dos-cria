#!/usr/bin/env python3
"""Acha a pose da mão no relógio de bolso (fechado, solto para a tampa passar e aberto) e a crava em scripts/personagem/mao_do_relogio.gd.
O relógio deita na raiz dos dedos; eles passam por trás e só a ponta volta por cima do aro; o polegar faz a pinça do
outro lado, de unha para a câmera. O contato é medido na pele de verdade (vértices com peso), não numa cápsula.
Mesma conta do jogo: descanso * Quaternion.from_euler(graus), ordem YXZ.   Uso: python3 ferramentas/pose_da_mao.py"""
import json,os,struct,sys,numpy as np
from scipy.optimize import minimize
from scipy.spatial.transform import Rotation as Q
AQUI=os.environ.get('RAIZ') or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# tam: escala da mão; giro: graus; meio: ponto da mão (metros, nos eixos dela) atrás do centro do relógio;
# rt: raio do aro em que a ponta pousa; alvos: ângulo de cada dedo no aro; ap: do polegar.
par={'tam':2.0,'giro':-40.0,'meio':[0.004,0.024],'fundo':0.0,'rt':0.0850,'alvos':[56,30,6,-20],'rp':0.0880,'ap':170,'unha':4}
LARGO=0.0085      # na pose SOLTA a ponta fica mais longe do centro, para a tampa passar
par.update(json.loads(os.environ.get('PAR','{}')))
b=open(AQUI+'/recursos/personagem/mao_relogio.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); nos=j['nodes']; BIN=b[28+n:]
rest={q['name']:(np.array(q['translation']),Q.from_quat(q['rotation'])) for q in nos if 'translation' in q}
def le(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; T={5126:'<f4',5121:'u1',5123:'<u2'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    return np.frombuffer(BIN,T,a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],k)
A=j['meshes'][0]['primitives'][0]['attributes']; V=le(A['POSITION']).astype(float); J=le(A['JOINTS_0']); Wt=le(A['WEIGHTS_0']); NJ=[nos[i]['name'] for i in j['skins'][0]['joints']]
IB={k:m.reshape(4,4).T for k,m in zip(NJ,le(j['skins'][0]['inverseBindMatrices']).astype(float))}
pai={nos[c]['name']:q['name'] for q in nos if q['name'] in NJ for c in q.get('children',[])}
nomes=np.array(NJ)[J]; dono=nomes[np.arange(len(J)),Wt.argmax(1)]
R=Q.from_euler('z',par['giro'],degrees=True); TAM=par['tam']
eul=lambda e:Q.from_euler('YXZ',[e[1],e[0],e[2]],degrees=True)
def ossos(rot):
    G={}
    def g(k):
        if k not in G:
            lt,lq=rest[k]; m=np.eye(4); m[:3,:3]=(lq*eul(rot.get(k,(0,0,0)))).as_matrix(); m[:3,3]=lt; G[k]=(g(pai[k]) if k in pai else np.eye(4))@m
        return G[k]
    for k in NJ: g(k)
    return G
def solido(p,tampa):
    """distância aproximada ao relógio, corpo de revolução em (r,z)"""
    r=np.hypot(p[...,0],p[...,1]); z=p[...,2]
    def cx(R,z0,z1):
        a=r-R; b=np.maximum(z0-z,z-z1); return np.where((a>0)&(b>0),np.hypot(np.maximum(a,0),np.maximum(b,0)),np.maximum(a,b))
    d=np.minimum(cx(.0850,-.0090,.0100),np.minimum(cx(.0775,-.0135,.0122),cx(.062,-.0225,.0)))
    return np.minimum(d,cx(.0800,0,.0600)) if tampa==2 else np.minimum(d,cx(.0775,0,.0170)) if tampa else d
PALMA=np.where(dono=='punho')[0]
def no_mundo(p,C): return R.apply(p*TAM)+C
C=R.apply(np.array([-par['meio'][0],-par['meio'][1],0])*TAM); X=no_mundo(V[PALMA],C)
# a palma encosta na parte de trás: desce até sobrar 1,5 mm de pele amassada
z=0.0
while solido(X+[0,0,z],False).min()<-0.0015: z-=0.0005
C=C+[0,0,z+par['fundo']]; print('lugar',C.round(4))
def malha(d,rot,idx):
    G=ossos(rot); M=np.stack([G[k]@IB[k] for k in NJ]); H=np.c_[V[idx],np.ones(len(idx))]
    return no_mundo(np.einsum('vk,vkij,vj->vi',Wt[idx],M[J[idx]],H)[:,:3],C),G
def ang(p): return np.arctan2(p[1],p[0])
def dif(a,b): return np.arctan2(np.sin(a-b),np.cos(a-b))
def fora(x,lim): return sum(max(0,lo-v)**2+max(0,v-hi)**2 for v,(lo,hi) in zip(x,lim))
# polpa do dedo: pele da última falange virada para a palma
def polpa(d):
    g=np.linalg.inv(IB[d+'_3']); l=(V-g[:3,3])@g[:3,:3]; c=np.linalg.norm(rest[d+'_4'][0]); q=(dono==d+'_3')&(l[:,1]<-.0015)&(-l[:,2]>c*.45); return q
def dedo(d,tampa,alvo,semente=None):
    idx=np.where((np.char.startswith(nomes,d)*(Wt>.05)).any(1))[0][::2]; pp=polpa(d)[idx]; a=np.radians(alvo)
    rot=lambda x:{d+'_1':(-x[0],x[3],0),d+'_2':(-x[1],0,0),d+'_3':(-x[2],0,0)}
    topo=.0170 if tampa else .0110
    def f(x):
        X,G=malha(d,rot(x),idx); g=solido(X,tampa); p=X[pp].mean(0); dorso=R.apply(G[d+'_3'][:3,1])
        e=[np.hypot(p[0],p[1])-par['rt']-(LARGO if tampa==2 else 0),p[2]-topo-.002,dif(ang(p),a)*.03]
        return 3e4*np.dot(e,e)+(4e4 if tampa==2 else 1.5e4)*np.sum(np.minimum(g+.0008,0)**2)+4e-4*x[3]**2+6e-5*(x[2]-.55*x[1])**2+(7e-5*(x[0]-.45*x[1])**2 if d!='minimo' else 0)+par.get('unhas',1.5)*(1-dorso[2])+.05*fora(x,((-8,88),(5,100),(2,58),(-11,11)))
    ini=[semente] if semente is not None else [[20,50,28,0],[45,55,30,0],[5,80,45,0],[72,55,30,0],[60,80,40,0]]
    s=min((minimize(f,q,method='Powell',options=dict(maxiter=12,xtol=1e-2,ftol=1e-5)) for q in ini),key=lambda s:s.fun)
    X,G=malha(d,rot(s.x),idx); return s,X[pp].mean(0),solido(X,tampa).min()
def polegar(tampa,semente=None):
    d='polegar'; idx=np.where((np.char.startswith(nomes,d)*(Wt>.05)).any(1))[0][::2]; pp=polpa(d)[idx]; a=np.radians(par['ap'])
    rot=lambda x:{'polegar_0':x[0:3],'polegar_1':(-x[3],0,0),'polegar_3':(-x[4],0,0)}
    topo=.0170 if tampa else .0110
    def f(x):
        X,G=malha(d,rot(x),idx); g=solido(X,tampa); p=X[pp].mean(0); dorso=R.apply(G['polegar_3'][:3,1])
        e=[np.hypot(p[0],p[1])-par['rp']-(LARGO if tampa==2 else 0),p[2]-topo-.002,dif(ang(p),a)*.05]
        return 3e4*np.dot(e,e)+(4e4 if tampa==2 else 1.5e4)*np.sum(np.minimum(g+.0008,0)**2)+2.0*(1-dorso[2])*par.get('unha',1.0)+(2e-4*np.dot(x[:3],x[:3]) if semente is None else 1e-3*np.sum((x-semente)**2))+.05*fora(x,((-45,45),(-45,45),(-50,50),(-12,45),(-15,50)))
    ini=[semente] if semente is not None else [[0,0,0,10,15],[-20,10,0,20,20],[20,-10,0,15,25],[0,25,-15,20,20]]
    s=min((minimize(f,q,method='Powell',options=dict(maxiter=12,xtol=1e-2,ftol=1e-5)) for q in ini),key=lambda s:s.fun)
    X,G=malha(d,rot(s.x),idx); return s,X[pp].mean(0),solido(X,tampa).min(),R.apply(G['polegar_3'][:3,1]),rot(s.x)
out={'FECHADA':{},'SOLTA':{},'ABERTA':{}}
ETAPAS=(('FECHADA',1),('SOLTA',2),('ABERTA',0))
for i,d in enumerate(['indicador','medio','anelar','minimo']):
    sem=None
    for nome,tampa in ETAPAS:
        s,p,g=dedo(d,tampa,par['alvos'][i],sem); sem=s.x; out[nome][d]=[round(float(v),1) for v in s.x]
        print(nome,d,out[nome][d],'custo %.2f'%s.fun,'polpa r %.4f z %.4f ang %.0f'%(np.hypot(p[0],p[1]),p[2],np.degrees(ang(p))),'entra %.4f'%g)
sem=None
for nome,tampa in ETAPAS:
    s,p,g,dz,r=polegar(tampa,sem); sem=s.x; out[nome]['polegar']=[[round(float(v),1) for v in r[k]] for k in ('polegar_0','polegar_1','polegar_3')]
    print(nome,'polegar',out[nome]['polegar'],'custo %.2f'%s.fun,'polpa r %.4f z %.4f ang %.0f'%(np.hypot(p[0],p[1]),p[2],np.degrees(ang(p))),'entra %.4f'%g,'unha',dz.round(2))
p=os.environ.get('GD') or AQUI+'/scripts/personagem/mao_do_relogio.gd'; t=open(p).read()
s='## Dobra das juntas [1, 2, 3] e abertura para o lado, em graus; do polegar, o giro das juntas 0, 1 e 3.\n'
for n in out:
    s+='const %s := {'%n+', '.join('"%s": [%s]'%(k,', '.join('Vector3(%s)'%', '.join(map(str,q)) for q in v) if k=='polegar' else ', '.join(map(str,v))) for k,v in out[n].items())+'}\n'
s+='const TAM := %s\nconst GIRO := %s\nconst ONDE := Vector3(%s)\n'%(TAM,float(par['giro']),', '.join('%.4f'%v for v in C))
i=t.index('# POSE:'); i=t.index('\n',i)+1; k=t.index('# FIM DA POSE'); open(p,'w').write(t[:i]+s+t[k:])
