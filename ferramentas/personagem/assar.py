"""Reduz para 9 mil triângulos, assa a pintura, calcula pesos e grava aprendiz.glb."""
import numpy as np,xatlas,json,struct,fast_simplification as fs
from PIL import Image
from scipy.ndimage import distance_transform_edt
from scipy.sparse import coo_matrix,diags
from cor import *
P0,F0=fs.simplify(V.astype('f4'),F.astype('i4'),target_count=9000,agg=2,lossless=False); 
for ag in(3,5,7,9,10):
    if len(F0)<=9500: break
    P0,F0=fs.simplify(P0,F0,target_count=9000,agg=ag)
print('low',len(F0))
# descarta o que nunca aparece de fora
vis=np.zeros(len(V),bool); rg_=np.random.default_rng(1)
k=np.arange(50)+.5; ph=np.arccos(1-2*k/50); th=np.pi*(1+5**.5)*k
for a,b in zip(ph,th):
    d=np.array([np.sin(a)*np.cos(b),np.cos(a),np.sin(a)*np.sin(b)]); u=np.cross(d,[0,1,.01]); u/=np.linalg.norm(u); v=np.cross(d,u)
    S=np.vstack([V,V[F].mean(1)]); X=((S@u+1.1)*170).astype(int); Y=((S@v+1.1)*170).astype(int); D=np.full(400*400,-9.); zd=S@d; np.maximum.at(D,Y*400+X,zd)
    vis|=(zd>D[Y*400+X]-.012)[:len(V)]
print('visivel',vis.mean())
S=(P0[F0][:,None]*np.array([[1,0,0],[0,1,0],[0,0,1],[.33,.33,.34],[.5,.5,0],[0,.5,.5],[.5,0,.5]])[None,:,:,None]).sum(2)
i=T.query(S.reshape(-1,3),k=6)[1]; keep=vis[i].reshape(len(F0),-1).any(1); F1=F0[keep]; 
# o martelinho do cinto saiu deformado da escultura: fora
lf=l[T.query(P0[F1].mean(1))[1]]; F1=F1[~np.isin(lf,[11,107,53,18])]; print('tris',len(F1))
u=np.unique(F1); mp=np.full(len(P0),-1); mp[u]=range(len(u)); P1=P0[u].astype(float); F1=mp[F1]
# o rosto ganha mais espaco na pintura
ct=np.array([.008,.70,.07]); kr=1+1.6*sm(.10,.05,np.linalg.norm(P1-ct,axis=1)); Px=ct+(P1-ct)*kr[:,None]
at=xatlas.Atlas(); at.add_mesh(Px.astype('f4'),F1.astype('u4')); po=xatlas.PackOptions(); po.resolution=1024; po.padding=3; at.generate(xatlas.ChartOptions(),po)
vm,Fi,UV=at[0]; Pm=P1[vm]; print('verts',len(vm),'atlas',at.width,at.height,'util',at.utilization)
# UV do xatlas ja vem 0..1
G=1024; C_=np.zeros((G,G,3)); M_=np.zeros((G,G,4)); dono=np.zeros((G,G),bool)
pts=[];cel=[];nfs=[]
for t in Fi:
    q=UV[t]*G; mn=np.floor(q.min(0)-1).astype(int); mx=np.ceil(q.max(0)+1).astype(int)
    yy,xx=np.mgrid[mn[1]:mx[1]+1,mn[0]:mx[0]+1]; xx=xx.ravel();yy=yy.ravel(); w=np.c_[xx+.5,yy+.5]-q[0]; e1,e2=q[1]-q[0],q[2]-q[0]; de=e1[0]*e2[1]-e1[1]*e2[0]
    if abs(de)<1e-9: continue
    b=(w[:,0]*e2[1]-w[:,1]*e2[0])/de; c2=(e1[0]*w[:,1]-e1[1]*w[:,0])/de; o=(b>=-.02)&(c2>=-.02)&(b+c2<=1.02)&(xx>=0)&(yy>=0)&(xx<G)&(yy<G)
    pts.append(Pm[t[0]]*(1-b[o]-c2[o])[:,None]+Pm[t[1]]*b[o,None]+Pm[t[2]]*c2[o,None]); cel.append(yy[o]*G+xx[o])
    nn=np.cross(Pm[t[1]]-Pm[t[0]],Pm[t[2]]-Pm[t[0]]); nfs.append(np.repeat(nn[None]/(np.linalg.norm(nn)+1e-12),o.sum(),0))
import cor; cor.so_de_fora(vis)
pts=np.vstack(pts);cel=np.concatenate(cel); col,re=pinta(pts,True,np.vstack(nfs))
C_.reshape(-1,3)[cel]=col; ms=np.stack([re==ix[k] for k in('pele','cabelo','faixa')]+[(re==ix['jardineira'])|(re==ix['barra'])],1)*255.; M_.reshape(-1,4)[cel]=ms; dono.reshape(-1)[cel]=True
j=distance_transform_edt(~dono,return_distances=False,return_indices=True); C_=C_[j[0],j[1]]; M_=M_[j[0],j[1]]
import os; S_=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','recursos','personagem',''); os.makedirs(S_,exist_ok=True)
Image.fromarray(C_.astype('u1')).save(S_+'aprendiz_pintura.png',optimize=True); Image.merge('RGBA',[Image.fromarray(M_[...,q].astype('u1')).resize((512,512),Image.BOX) for q in range(4)]).save(S_+'aprendiz_mascara.png',optimize=True)
# --- pesos
n1=len(P1); lb=l[T.query(P1)[1]]; x,y,zz=P1.T
J=['quadril','tronco','peito','cabeca']+[f'{o}_{s}' for s in 'ed' for o in ('braco','ante','mao','dedos')]+[f'{o}_{s}' for s in 'ed' for o in ('coxa','canela','pe')]; jx={k:i for i,k in enumerate(J)}
W=np.zeros((n1,len(J)))
cab=np.isin(lb,[i for i in range(117) if g[i] in(ix['cabelo'],ix['faixa'])]+[9,101])
quad=np.isin(lb,[14,0,36,49,70,31,108,91,100,110,116,79,109,102,111,21,104,19,25])
# lado direito do personagem = x negativo no arquivo
sup={'d':[15,16,106,29,93,35,5],'e':[17,10,94,92,39,4]}; per={'d':[12,20,23,85,27,2,33,59,52,6],'e':[13,24,22,26,3,34,57,61,8]}
W[:,jx['tronco']]=1
def poe(m,a): W[m]=0; W[m]=a[m]
def cj(**k):
    a=np.zeros((n1,len(J)))
    for q,v in k.items(): a[:,jx[q]]=v
    return a
t=sm(.58,.65,y); poe((lb==44),cj(tronco=1-t,cabeca=t)); poe(cab,cj(cabeca=1))
bacia=quad&~((lb==0)&(y>.13)); poe(bacia,cj(quadril=1))
for s in'de':
    sg=-1 if s=='d' else 1
    k=sm(-.02,-.17,y)*sm(-.01,.05,sg*x); poe(np.isin(lb,[14,0,36,49,70])&(y<0)&(sg*x>-.01),cj(quadril=1-k,**{'coxa_'+s:k}))
    a=sm(.27,.20,y); b=sm(.13,.20,sg*x+np.maximum(0,.40-y)); m_=sm(.055,-.005,y); d_=sm(-.095,-.14,y)
    poe(np.isin(lb,sup[s]),cj(tronco=1-b,**{'braco_'+s:b*(1-a),'ante_'+s:b*a*(1-m_),'mao_'+s:b*a*m_*(1-d_),'dedos_'+s:b*a*m_*d_}))
    a=sm(-.37,-.48,y); f=sm(-.79,-.87,y); poe(np.isin(lb,per[s]),cj(**{'coxa_'+s:1-a,'canela_'+s:a*(1-f),'pe_'+s:a*f}))
rig=np.isin(lb,[25,19]) ; poe(rig,cj(quadril=1))
E1=np.unique(np.sort(np.vstack([F1[:,[0,1]],F1[:,[1,2]],F1[:,[2,0]]]),1),axis=0); A=coo_matrix((np.ones(len(E1)*2),(np.r_[E1[:,0],E1[:,1]],np.r_[E1[:,1],E1[:,0]])),(n1,n1)).tocsr(); D=diags(1/np.maximum(1,np.asarray(A.sum(1)).ravel()))@A
fix=rig|cab
for _ in range(4): W2=.5*W+.5*(D@W); W2[fix]=W[fix]; W=W2
# a coluna dobra em dois lugares: cintura (tronco) e peito
u_=sm(.20,.36,y); W[:,jx['peito']]=W[:,jx['tronco']]*u_; W[:,jx['tronco']]*=1-u_
# --- juntas medidas em fatias da escultura (coordenadas do arquivo -> jogo)
K=1.8/1.9; z0=zz[np.isin(lb,[14,0])].mean(); conv=lambda p:np.stack([-p[...,0],p[...,1]+.95,-(p[...,2]-z0)],-1)*K
def meio(ls,h):
    q=V[np.isin(l,ls)&(np.abs(V[:,1]-h)<.01)]; m=(q.min(0)+q.max(0))/2; m[1]=h; return m
def hip(s): sg=-1 if s=='d' else 1; q=P1[np.isin(lb,[14,0])&(y<-.15)&(sg*x>.02)].mean(0); return np.array([sg*.105,-.06,q[2]])
jt={'quadril':np.array([0,-.03,z0]),'tronco':np.array([0,.13,z0]),'peito':np.array([0,.29,z0-.015]),'cabeca':np.array([.005,.60,-.055])}
for s in'de':
    sg=-1 if s=='d' else 1
    o_=meio(sup[s],.49); o_[0]=sg*.192; jt['braco_'+s]=o_; jt['ante_'+s]=meio(sup[s],.235); jt['mao_'+s]=meio(sup[s],.025); jt['dedos_'+s]=meio(sup[s],-.115)
    jt['coxa_'+s]=hip(s); jt['canela_'+s]=meio(per[s],-.425); jt['pe_'+s]=meio(per[s],-.80)
giro={}
for s in'de':   # para onde aponta cada bota
    q=V[np.isin(l,per[s])&(V[:,1]<-.88)][:,[0,2]]; w,u=np.linalg.eigh(np.cov((q-q.mean(0)).T)); d=u[:,1]*np.sign(u[1,1]); giro[s]=np.arctan2(d[0],d[1])
jt={k:conv(v) for k,v in jt.items()}
pai={'quadril':None,'tronco':'quadril','peito':'tronco','cabeca':'peito'}
for s in'ed': pai.update({'braco_'+s:'peito','ante_'+s:'braco_'+s,'mao_'+s:'ante_'+s,'dedos_'+s:'mao_'+s,'coxa_'+s:'quadril','canela_'+s:'coxa_'+s,'pe_'+s:'canela_'+s})
def rot(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c_=a@b;Q=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+Q+Q@Q/(1+c_)
# Repouso: membros retos para baixo e pés para a frente. A ligação guarda a pose medida
# da escultura, então a malha sai endireitada e igual dos dois lados.
baixo=np.array([0,-1.,0]); RB={k:np.eye(3) for k in J}; comp={}
for a,b in(('braco','ante'),('ante','mao'),('mao','dedos'),('coxa','canela'),('canela','pe')):
    for s in'de':
        v=jt[f'{b}_{s}']-jt[f'{a}_{s}']; RB[f'{a}_{s}']=rot(baixo,v); comp.setdefault(a,[]).append(np.linalg.norm(v))
for s in'de':
    RB['dedos_'+s]=RB['mao_'+s]; c_,s_=np.cos(giro[s]),np.sin(giro[s]); RB['pe_'+s]=np.array([[c_,0,s_],[0,1,0],[-s_,0,c_]])
comp={k:float(np.mean(v)) for k,v in comp.items()}
par=lambda n:np.array([(jt[n+'_d'][0]-jt[n+'_e'][0])/2]+list((jt[n+'_d'][1:]+jt[n+'_e'][1:])/2))
pos={'quadril':jt['quadril'],'tronco':jt['tronco']-jt['quadril'],'peito':jt['peito']-jt['tronco'],'cabeca':(jt['cabeca']-jt['peito'])*[0,1,1]}
for s,sg in(('e',-1),('d',1)):
    pos['braco_'+s]=(par('braco')-jt['peito'])*[sg,1,1]; pos['coxa_'+s]=(par('coxa')-jt['quadril'])*[sg,1,1]
    for f_,p_ in(('ante','braco'),('mao','ante'),('dedos','mao'),('canela','coxa'),('pe','canela')): pos[f'{f_}_{s}']=np.array([0,-comp[p_],0])
q=np.vstack([(conv(V[np.isin(l,per[s])&(V[:,1]<-.86)])-jt['pe_'+s])@RB['pe_'+s] for s in'de'])
pe={'altura':-float(q[:,1].min()),'ponta':-float(q[:,2].min()),'calcanhar':float(q[:,2].max())}
print('giro das botas',{k:round(float(np.degrees(v)),1) for k,v in giro.items()},'pe',pe); print({k:v.round(3).tolist() for k,v in pos.items()})
json.dump({'juntas':{k:v.round(4).tolist() for k,v in pos.items()},'pe':{k:round(v,4) for k,v in pe.items()}},open(S_+'aprendiz_juntas.json','w'),indent=1)
# --- glb
def curto(P):
    Q=P.copy(); q=np.isin(lb,[i for i in range(117) if g[i]==ix['cabelo']]) ; cc=np.array([.005,.80,-.03]); d=P[q]-cc; rr=np.array([.108,.115,.125]); m=np.linalg.norm(d/rr,axis=1); f=np.minimum(1,(1.0+.35*(m-1))/m) ; Q[q]=cc+d*np.where(m>1,f,1)[:,None]; return Q
def normais(P):
    n=np.zeros_like(P); fn=np.cross(P[F1[:,1]]-P[F1[:,0]],P[F1[:,2]]-P[F1[:,0]]); [np.add.at(n,F1[:,a],fn) for a in range(3)]; return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
Wm=W[vm]; o=np.argsort(-Wm,1)[:,:4]; ww=np.take_along_axis(Wm,o,1); ww[ww<.02]=0; ww/=ww.sum(1,keepdims=True); o[ww==0]=0
bufs=[];views=[];acc=[]
def add(a,ct,tp,tgt=None,mm=False):
    b=a.tobytes(); off=sum(map(len,bufs)); bufs.append(b+b'\0'*(-len(b)%4)); views.append(dict(buffer=0,byteOffset=off,byteLength=len(b),**({'target':tgt} if tgt else {}))); acc.append(dict(bufferView=len(views)-1,componentType=ct,count=len(a),type=tp,**(dict(min=a.min(0).tolist(),max=a.max(0).tolist()) if mm else {}))); return len(acc)-1
uvA=add(UV.astype('<f4'),5126,'VEC2',34962); jA=add(o.astype('u1'),5121,'VEC4',34962); wA=add(ww.astype('<f4'),5126,'VEC4',34962); iA=add(Fi.astype('<u2').ravel(),5123,'SCALAR',34963)
# conv e uma rotacao de 180 graus: preserva o sentido das faces
meshes=[]
for nome,Pq in(('corpo',P1),('corpo_curto',curto(P1))):
    nn=normais(Pq)*[-1,1,-1]; meshes.append(dict(name=nome,primitives=[dict(attributes=dict(POSITION=add(conv(Pq)[vm].astype('<f4'),5126,'VEC3',34962,True),NORMAL=add(nn[vm].astype('<f4'),5126,'VEC3',34962),TEXCOORD_0=uvA,JOINTS_0=jA,WEIGHTS_0=wA),indices=iA)]))
ib=[]
for k in J:
    m=np.eye(4); m[:3,:3]=RB[k]; m[:3,3]=jt[k]; ib.append(np.linalg.inv(m).T)
ibA=add(np.array(ib,'<f4').reshape(-1,16),5126,'MAT4')
nodes=[dict(name=k,translation=pos[k].tolist()) for k in J]
for k in J:
    f=[jx[q] for q in J if pai[q]==k]
    if f: nodes[jx[k]]['children']=f
nodes+= [dict(name='corpo',mesh=0,skin=0),dict(name='corpo_curto',mesh=1,skin=0)]
gl=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0,len(J),len(J)+1])],nodes=nodes,meshes=meshes,skins=[dict(joints=list(range(len(J))),inverseBindMatrices=ibA,skeleton=0)],accessors=acc,bufferViews=views,buffers=[dict(byteLength=sum(map(len,bufs)))])
js=json.dumps(gl).encode(); js+=b' '*(-len(js)%4); bb=b''.join(bufs)
open(S_+'aprendiz.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(bb))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bb),b'BIN\0')+bb)
