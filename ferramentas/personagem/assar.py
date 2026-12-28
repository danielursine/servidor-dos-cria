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
i=T.query(S.reshape(-1,3),k=6)[1]; keep=vis[i].reshape(len(F0),-1).any(1); F1=F0[keep]; print('tris',len(F1))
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
J=['quadril','tronco','cabeca','braco_e','ante_e','braco_d','ante_d','coxa_e','canela_e','coxa_d','canela_d']; jx={k:i for i,k in enumerate(J)}
W=np.zeros((n1,11)); 
cab=np.isin(lb,[i for i in range(117) if g[i] in(ix['cabelo'],ix['faixa'])]+[9,101])
quad=np.isin(lb,[14,0,36,49,70,31,108,91,100,110,116,79,109,102,111,21,104,19,25,11,107,53,18])
# lado direito do personagem = x negativo no arquivo
sup={'d':[15,16,106,29,93,35,5],'e':[17,10,94,92,39,4]}; per={'d':[12,20,23,85,27,2,33,59,52,6],'e':[13,24,22,26,3,34,57,61,8]}
W[:,jx['tronco']]=1
def poe(m,a): W[m]=0; W[m]=a[m]
def cj(**k):
    a=np.zeros((n1,11)); 
    for q,v in k.items(): a[:,jx[q]]=v
    return a
t=sm(.60,.66,y); poe((lb==44),cj(tronco=1-t,cabeca=t)); poe(cab,cj(cabeca=1))
bacia=quad&~((lb==0)&(y>.13)); poe(bacia,cj(quadril=1))
for s in'de':
    sg=-1 if s=='d' else 1
    k=sm(-.02,-.17,y)*sm(-.01,.05,sg*x); poe(np.isin(lb,[14,0,36,49,70])&(y<0)&(sg*x>-.01),cj(quadril=1-k,**{'coxa_'+s:k}))
    a=sm(.27,.19,y); b=sm(.13,.20,sg*x+np.maximum(0,.40-y)); poe(np.isin(lb,sup[s]),cj(tronco=1-b,**{'braco_'+s:b*(1-a),'ante_'+s:b*a}))
    a=sm(-.37,-.48,y); poe(np.isin(lb,per[s]),cj(**{'coxa_'+s:1-a,'canela_'+s:a}))
rig=np.isin(lb,[11,107,53,18,25,19]) ; poe(rig,cj(quadril=1))
E1=np.unique(np.sort(np.vstack([F1[:,[0,1]],F1[:,[1,2]],F1[:,[2,0]]]),1),axis=0); A=coo_matrix((np.ones(len(E1)*2),(np.r_[E1[:,0],E1[:,1]],np.r_[E1[:,1],E1[:,0]])),(n1,n1)).tocsr(); D=diags(1/np.maximum(1,np.asarray(A.sum(1)).ravel()))@A
fix=rig|cab
for _ in range(4): W2=.5*W+.5*(D@W); W2[fix]=W[fix]; W=W2
# --- juntas (coordenadas do arquivo -> jogo)
K=1.8/1.9; z0=zz[np.isin(lb,[14,0])].mean(); conv=lambda p:np.stack([-p[...,0],p[...,1]+.95,-(p[...,2]-z0)],-1)*K
cen=lambda ls,a,b:P1[np.isin(lb,ls)&(y>a)&(y<b)].mean(0)
def hip(s): sg=-1 if s=='d' else 1; q=P1[np.isin(lb,[14,0])&(y<-.15)&(sg*x>.02)].mean(0); return np.array([sg*.095,-.06,q[2]])
jt={'quadril':np.array([0,-.03,z0]),'tronco':np.array([0,.0,z0-.0]),'cabeca':np.array([.005,.60,-.055])}
for s in'de':
    sg=-1 if s=='d' else 1
    omb=cen(sup[s],.42,.54); jt['braco_'+s]=np.array([sg*.195,.485,omb[2]]); jt['ante_'+s]=cen(sup[s][:1],.20,.26); jt['mao_'+s]=cen(sup[s][-1:],-.16,-.08)
    jt['coxa_'+s]=hip(s); jt['canela_'+s]=cen(per[s][1:2],-.45,-.38); jt['pe_'+s]=cen(per[s][-1:],-1,0)*[1,1,1]
jt={k:conv(v) for k,v in jt.items()}; print({k:v.round(3).tolist() for k,v in jt.items()})
pai={'quadril':None,'tronco':'quadril','cabeca':'tronco',**{f'{a}_{s}':b for s in'de' for a,b in(('braco','tronco'),('ante','braco_'+s),('coxa','quadril'),('canela','coxa_'+s))}}
def rot(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c_=a@b;Q=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+Q+Q@Q/(1+c_)
baixo=np.array([0,-1.,0]); RB={k:np.eye(3) for k in J}; comp={}
for s in'de':
    for a,b in(('braco','ante'),('ante','mao'),('coxa','canela'),('canela','pe')):
        v=jt[f'{b}_{s}']-jt[f'{a}_{s}']; comp[f'{a}_{s}']=np.linalg.norm(v)
        if a!='canela': RB[f'{a}_{s}']=rot(baixo,v)
pos={}
for k in J:
    p=pai[k]
    if p is None or p in('quadril','tronco') : pos[k]=jt[k]-(jt[p] if p else 0)
    else: pos[k]=np.array([0,-comp[p],0])
json.dump({'juntas':{k:v.round(4).tolist() for k,v in pos.items()},'mao':round(comp['ante_d'],4),'pe':[round(float(v),4) for v in jt['pe_d']-jt['canela_d']+[0,.075,0]]},open(S_+'aprendiz_juntas.json','w'),indent=1)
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
gl=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0,11,12])],nodes=nodes,meshes=meshes,skins=[dict(joints=list(range(11)),inverseBindMatrices=ibA,skeleton=0)],accessors=acc,bufferViews=views,buffers=[dict(byteLength=sum(map(len,bufs)))])
js=json.dumps(gl).encode(); js+=b' '*(-len(js)%4); bb=b''.join(bufs)
open(S_+'aprendiz.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(bb))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bb),b'BIN\0')+bb)
