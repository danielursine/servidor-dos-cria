import os, sys; sys.path[:0]=[os.path.dirname(__file__), os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
import numpy as np, json, struct
from scipy.spatial import cKDTree; from scipy.sparse import coo_matrix, diags; from scipy.optimize import minimize_scalar
from gltf_pecas import T as TT, C as CC
import dedos
S=os.path.join(os.environ['TRABALHO'],''); K=1.8/1.9
def cru(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); d=b[28+n:]
    def ac(i): a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); c=CC[a['type']]; return np.frombuffer(d,np.dtype(TT[a['componentType']]),a['count']*c,o).reshape(-1,c).copy()
    return g,ac
# ---- medidas (ligação da escultura) do 57199ee
g5,a5=cru(S+'vers/57199ee/recursos/personagem/aprendiz.glb'); J5=[g5['nodes'][k]['name'] for k in g5['skins'][0]['joints']]
IB=a5(g5['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); B5=np.linalg.inv(IB); jt={k:B5[i][:3,3] for i,k in enumerate(J5)}; RB={k:B5[i][:3,:3] for i,k in enumerate(J5)}
info=json.load(open(S+'vers/57199ee/recursos/personagem/aprendiz_juntas.json')); pos={k:np.array(v,float) for k,v in info['juntas'].items()}
z0=None
# ---- malha do 53f8e02 (a que o Daniel escolheu), intacta
g,ac=cru(S+'vers/53f8e02/recursos/personagem/aprendiz.glb'); ms={m['name']:m['primitives'][0] for m in g['meshes']}
P=ac(ms['corpo']['attributes']['POSITION']).astype(float); F=ac(ms['corpo']['indices']).reshape(-1,3).astype(int); print({k:list(v['attributes']) for k,v in ms.items()},len(P),len(F))
z=np.load(S+'arte/mesh.npz'); V=z['V']; l=np.load(S+'arte/seg.npy'); T=cKDTree(V)
inv=lambda p,z0:np.stack([-p[:,0]/K,p[:,1]/K-.95,z0-p[:,2]/K],-1)
r=minimize_scalar(lambda q:T.query(inv(P[::7],q))[0].mean(),bounds=(-.2,.2),method='bounded'); z0=r.x
z5=minimize_scalar(lambda q:T.query(inv(a5(g5['meshes'][0]['primitives'][0]['attributes']['POSITION']).astype(float)[::7],q))[0].mean(),bounds=(-.2,.2),method='bounded').x; print('z0',z0,z5)
desl=np.array([0,0,(z0-z5)*K])   # leva as medidas do 57199ee para o quadro desta malha
jt={k:v+desl for k,v in jt.items()}
conv=lambda p:np.stack([-p[...,0],p[...,1]+.95,-(p[...,2]-z0)],-1)*K
Q=inv(P,z0); lb=l[T.query(Q)[1]]; x,y,zz=Q.T; n1=len(P)
_,sold=np.unique((P*20000).round(),axis=0,return_inverse=True); sold=sold.ravel()
sm=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
# ---- juntas novas: medidas na escultura (jt), e no repouso (pos, relativas ao pai)
PAI={'quadril':'','tronco':'quadril','peito':'tronco','pescoco':'peito','cabeca':'pescoco','martelo':'quadril','relogio':'quadril','no':'cabeca'}
loc={k:pos[k] for k in ('quadril','tronco','peito')}
glob={'quadril':pos['quadril'],'tronco':pos['quadril']+pos['tronco']}; glob['peito']=glob['tronco']+pos['peito']
cab=glob['peito']+pos['cabeca']
jt['pescoco']=conv(np.array([.004,.505,-.052])); RB['pescoco']=np.eye(3); loc['pescoco']=(jt['pescoco']-jt['peito'])*[0,1,1]; loc['cabeca']=cab-glob['peito']-loc['pescoco']
for k,lab in (('martelo',[11,107,53,18]),('relogio',[25]),('no',None)):
    if lab: q=V[np.isin(l,lab)]; 
    if k=='martelo': a=q[q[:,1]>np.percentile(q[:,1],90)].mean(0)+[0,.03,0]
    if k=='relogio': a=np.array([q[:,0].mean(),.09,q[:,2].mean()])
    if k=='no': continue
    jt[k]=conv(a); RB[k]=np.eye(3); loc[k]=jt[k]-jt['quadril']; print(k,jt[k].round(3),conv(q).min(0).round(3),conv(q).max(0).round(3))
ded=json.load(open(S+'rig/dedos.json')); DN=['polegar','indicador','medio','anelar','minimo']; EIXO={}
for s,sg in (('e',-1),('d',1)):
    o='ombro_'+s; PAI[o]='peito'; PAI['braco_'+s]=o; PAI['ante_'+s]='braco_'+s; PAI['mao_'+s]='ante_'+s; PAI['coxa_'+s]='quadril'; PAI['canela_'+s]='coxa_'+s; PAI['pe_'+s]='canela_'+s; PAI['ponta_'+s]='pe_'+s
    om=np.array([sg*.045,pos['braco_d'][1]-.01,pos['braco_d'][2]-.02]); loc[o]=om; loc['braco_'+s]=pos['braco_'+s]-om; RB[o]=np.eye(3); jt[o]=jt['peito']+om
    for k in ('ante','mao','coxa','canela','pe'): loc[f'{k}_{s}']=pos[f'{k}_{s}']
    loc['ponta_'+s]=np.array([0,-info['pe']['altura']+.035,-.145]); jt['ponta_'+s]=jt['pe_'+s]+RB['pe_'+s]@loc['ponta_'+s]; RB['ponta_'+s]=RB['pe_'+s]
    fs=-1 if s=='d' else 1    # no arquivo a direita dele é x negativo
    for d,nm in enumerate(DN):
        b,m,t=[np.array(ded[s][d][i:i+3]) for i in (0,3,6)]
        if d==0: b,m=np.array([28.6,-5.6,-.4]),np.array([27.5,-10.6,1.0 if s=='d' else 1.3]); m2=m*.42+t*.58
        else: m2=m*.45+t*.55
        ax=None; pts=[conv(q*[fs,1,1]/100/K) for q in (b,m,m2,t)]; ant='mao_'+s
        v=np.cross(pts[1]-pts[0],pts[3]-pts[1]); v/=np.linalg.norm(v); zf=RB['mao_'+s]@np.array([0,0,1.]); 
        for i in range(3):
            k=f'{nm}{i+1}_{s}'; PAI[k]=ant; jt[k]=pts[i]; RB[k]=RB['mao_'+s]; loc[k]=RB['mao_'+s].T@(pts[i]-jt[ant]); ant=k
        EIXO[f'{nm}_{s}']={'eixo':(RB['mao_'+s].T@v).round(4).tolist(),'ponta':(RB['mao_'+s].T@(pts[3]-pts[2])).round(4).tolist(),'raio':round(ded[s][d][9]/100,4)}
del PAI['no']
J=[]
def poe_j(k):
    if k in J: return
    if PAI[k]: poe_j(PAI[k])
    J.append(k)
for k in PAI: poe_j(k)
jx={k:i for i,k in enumerate(J)}; print(len(J),'ossos')
# ---- pesos
W=np.zeros((n1,len(J))); W[:,jx['tronco']]=1
def cj(**k):
    a=np.zeros((n1,len(J)))
    for q,v in k.items(): a[:,jx[q]]+=v
    return a
def poe(m,a): W[m]=a[m]
gr=lambda q:np.isin(lb,q)
MART=[11,107,53,18]
cabeca_=[i for i in range(117) if i in ()]  # preenchido abaixo
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'grupos.py')).read())
t1=sm(.475,.545,y); t2=sm(.57,.64,y); poe(gr([44]),cj(tronco=1-t1,pescoco=t1*(1-t2),cabeca=t1*t2)); poe(gr(CAB),cj(cabeca=1))
quad=gr([14,0,36,49,70,31,108,91,100,110,116,79,109,102,111,21,104,19,25]); poe(quad&~((lb==0)&(y>.13)),cj(quadril=1))
sup={'d':[15,5],'e':[17,4]}; brac={'d':[16,106,29,93,35],'e':[10,94,92,39]}
per={'d':dict(barra=[12],pele=[20],guarda=[23,85,27],bota=[2,33,59,52],sola=[6]),'e':dict(barra=[13],pele=[24],guarda=[22,26],bota=[3,34,57,61],sola=[8])}
rig=np.zeros(n1,bool)
for s,sg in (('d',-1),('e',1)):
    ax_=sg*x
    k=sm(.0,-.19,y)*sm(-.012,.05,ax_); poe(gr([14,0,36,49,70])&(y<.02)&(ax_>-.012),cj(quadril=1-k,**{'coxa_'+s:k}))
    b=sm(.10,.185,ax_+np.maximum(0,.38-y)); c=sm(.17,.225,ax_+np.maximum(0,.45-y)*1.2); a=sm(.285,.185,y); m_=sm(.045,-.005,y)
    poe(gr(sup[s]),cj(peito=1-b,**{'ombro_'+s:b*(1-c),'braco_'+s:b*c*(1-a),'ante_'+s:b*c*a*(1-m_),'mao_'+s:b*c*a*m_}))
    poe(gr(brac[s]),cj(**{'ante_'+s:1})); rig|=gr(brac[s])
    a=sm(-.355,-.50,y); poe(gr(per[s]['pele']),cj(**{'coxa_'+s:1-a,'canela_'+s:a}))
    poe(gr(per[s]['barra']),cj(**{'coxa_'+s:1})); poe(gr(per[s]['guarda']),cj(**{'canela_'+s:1})); rig|=gr(per[s]['guarda'])
    f=sm(-.765,-.865,y); pl=(P-jt['pe_'+s])@RB['pe_'+s]; q=sm(-.115,-.175,pl[:,2])
    poe(gr(per[s]['bota']+per[s]['sola']),cj(**{'canela_'+s:1-f,'pe_'+s:f*(1-q),'ponta_'+s:f*q}))
    # dedos: em centímetros, x para fora
    H=Q*K*100*[sg,1,1]; mm=gr([5 if s=='d' else 4])&(y<-.02); d=dedos.dedo(s,H)
    for i,nm in enumerate(DN):
        e=mm&(d==i); b0,m0,t0=[np.array(ded[s][i][q:q+3]) for q in (0,3,6)]
        if i==0: b0,m0=np.array([28.6,-5.6,-.4]),np.array([27.5,-10.6,1.])
        u1=(m0-b0)/np.linalg.norm(m0-b0); u2=(t0-m0)/np.linalg.norm(t0-m0); m2=m0*.45+t0*.55
        # quanto já passou de cada junta, medido na bissetriz da dobra
        k1=sm(-1.0,.9,(H-b0)@u1) if i else sm(-1.6,2.6,(H-b0)@u1); um=(u1+u2)/np.linalg.norm(u1+u2); k2=sm(-.75,.75,(H-m0)@um); k3=sm(-.6,.6,(H-m2)@u2); k2=np.minimum(k2,k1); k3=np.minimum(k3,k2)
        poe(e,cj(**{'mao_'+s:1-k1,f'{nm}1_{s}':k1-k2,f'{nm}2_{s}':k2-k3,f'{nm}3_{s}':k3}))
hm=gr(MART); poe(hm,cj(martelo=1)); 
q=sm(.10,.02,y); 
# o relógio de latão mexe junto com o pano em que encosta: peso igual em toda a peça
kr=W[(lb==0)&(y<.02)]; pr=P[(lb==0)&(y<.02)]; kr=kr[cKDTree(pr).query(P[lb==25])[1]].mean(0); W[lb==25]=kr
q=np.minimum(q,sm(0,.10,cKDTree(P[gr([21,100,110,108])]).query(P)[0])); poe(gr([19,104]),cj(quadril=1-q)+q[:,None]*kr)
rig|=gr([19,104,25])|hm|gr(CAB)
mao=(gr([4,5])&(y<-.10))
Fs=sold[F]; ns=sold.max()+1; E=np.unique(np.sort(np.vstack([Fs[:,[0,1]],Fs[:,[1,2]],Fs[:,[2,0]]]),1),axis=0); E=E[E[:,0]!=E[:,1]]
ls_=np.zeros(ns,int); ls_[sold]=lb; mh=np.zeros(ns,bool); mh[sold[hm]]=True; mr=np.isin(ls_,[25]); E=E[(mh[E[:,0]]==mh[E[:,1]])&(mr[E[:,0]]==mr[E[:,1]])]   # martelo e relógio não passam peso para o pano
A=coo_matrix((np.ones(len(E)*2),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(ns,ns)).tocsr(); D=diags(1/np.maximum(1,np.asarray(A.sum(1)).ravel()))@A
cnt=np.bincount(sold,minlength=ns); Ws=np.zeros((ns,len(J))); np.add.at(Ws,sold,W); Ws/=cnt[:,None]; fx=np.zeros(ns,bool); fx[sold[rig|mao]]=True; W0=Ws.copy()
for _ in range(4): Ws2=.5*Ws+.5*(D@Ws); Ws2[fx]=W0[fx]; Ws=Ws2
# axila: a costura da regata com o braço ganha uma passagem larga
SA,SB=np.isin(ls_,[7,30,0]),np.isin(ls_,[15,17]); per_=np.zeros(ns); ea=E[(SA[E[:,0]]&SB[E[:,1]])|(SB[E[:,0]]&SA[E[:,1]])]; per_[ea.ravel()]=1
for _ in range(5): per_=np.maximum(per_,(A@per_>0)*per_.max()*.999*(np.isin(ls_,[7,30,15,17]))) if _<3 else .5*per_+.5*(D@per_)
per_[fx]=0; per_=np.clip(per_,0,1)[:,None]
for _ in range(18): Ws=Ws*(1-per_*.6)+per_*.6*(D@Ws)
W=Ws[sold]
for s_ in 'ed':   # acima do cotovelo nada segue o antebraço
    v_=sm(.27,.33,y)*np.isin(lb,[7,30,15,17]); e_=v_[:,None]*W[:,[jx['ante_'+s_],jx['mao_'+s_]]]; W[:,jx['braco_'+s_]]+=e_.sum(1); W[:,[jx['ante_'+s_],jx['mao_'+s_]]]-=e_
u_=sm(.04,.21,y); W[:,jx['quadril']]+=W[:,jx['tronco']]*(1-u_); W[:,jx['tronco']]*=u_
u_=sm(.17,.42,y); W[:,jx['peito']]+=W[:,jx['tronco']]*u_; W[:,jx['tronco']]*=1-u_
o=np.argsort(-W,1)[:,:4]; ww=np.take_along_axis(W,o,1); ww[ww<.02]=0; ww/=ww.sum(1,keepdims=True); o[ww==0]=0
# ---- gravar: posição, normal e textura saem byte a byte do arquivo original; só muda o que prende aos ossos
bl=bytearray(); bv=[]; acs=[]
def add(a,ct,tp,alvo=None,mm=False):
    while len(bl)%4: bl.append(0)
    bv.append({'buffer':0,'byteOffset':len(bl),'byteLength':a.nbytes,**({'target':alvo} if alvo else {})}); bl.extend(a.tobytes()); d={'bufferView':len(bv)-1,'componentType':ct,'count':len(a),'type':tp}
    if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
    acs.append(d); return len(acs)-1
fm=hm[F].sum(1)>=2; print('martelo tris',fm.sum()); nos=[{'name':k,'translation':loc[k].tolist()} for k in J]
for k in J:
    f=[jx[q] for q in J if PAI[q]==k]
    if f: nos[jx[k]]['children']=f
IBn=np.zeros((len(J),16),'f4')
for i,k in enumerate(J): m=np.eye(4); m[:3,:3]=RB[k]; m[:3,3]=jt[k]; IBn[i]=np.linalg.inv(m).T.ravel()
# ---- remendo: a escultura não tem pano atrás do martelo; uma faixa por dentro, na cor da bermuda, tapa o buraco quando ele sai da cintura
from scipy.interpolate import RBFInterpolator
from PIL import Image
UV=ac(ms['corpo']['attributes']['TEXCOORD_0']).astype(float); pint=np.asarray(Image.open(S+'vers/53f8e02/recursos/personagem/aprendiz_pintura.png').convert('RGB')).astype(float)
eix=lambda q:jt['coxa_d']+(jt['canela_d']-jt['coxa_d'])*((q[...,1]-jt['coxa_d'][1])/(jt['canela_d'][1]-jt['coxa_d'][1]))[...,None]
def remendo(lab,y0,y1,ny,t0,t1,nt,fundo):
    m=(lb==lab)&(P[:,0]>jt['coxa_d'][0]-.03); q=P[m]; d=q-eix(q); th=np.arctan2(d[:,2],d[:,0]); ra=np.hypot(d[:,0],d[:,2]); k=(th>t0-.7)&(th<t1+.7)&(q[:,1]>y0-.08)&(q[:,1]<y1+.08)
    if lab==12: k&=ra>np.median(ra[k])*.97
    X=np.stack([th[k]*.12,q[k,1]],1); f=RBFInterpolator(X,ra[k],kernel='linear',smoothing=.01,neighbors=24)
    ys,ts=np.meshgrid(np.linspace(y0,y1,ny),np.linspace(t0,t1,nt),indexing='ij'); r=f(np.stack([ts.ravel()*.12,ys.ravel()],1))-fundo
    c=eix(np.stack([0*ys.ravel(),ys.ravel(),0*ys.ravel()],1)); V_=c+np.stack([r*np.cos(ts.ravel()),0*r,r*np.sin(ts.ravel())],1); V_[:,1]=ys.ravel()
    i=np.arange(ny*nt).reshape(ny,nt); a,b,c_,d_=i[:-1,:-1].ravel(),i[:-1,1:].ravel(),i[1:,1:].ravel(),i[1:,:-1].ravel(); T_=np.vstack([np.stack([a,c_,b],1),np.stack([a,d_,c_],1)])
    N_=np.zeros_like(V_); fn=np.cross(V_[T_[:,1]]-V_[T_[:,0]],V_[T_[:,2]]-V_[T_[:,0]]); [np.add.at(N_,T_[:,j_],fn) for j_ in range(3)]
    N_/=np.linalg.norm(N_,axis=1,keepdims=True)
    if (N_*(V_-c)).sum()<0: N_=-N_; T_=T_[:,::-1]
    # ponto de cor lisa da própria peça
    ce=UV[F[(lb[F]==lab).all(1)]].mean(1); px=np.array([pint[int(v*pint.shape[0])%pint.shape[0]-3:int(v*pint.shape[0])%pint.shape[0]+4,int(u*pint.shape[1])%pint.shape[1]-3:int(u*pint.shape[1])%pint.shape[1]+4].reshape(-1,3) for u,v in ce if 4<int(v*pint.shape[0])%pint.shape[0]<pint.shape[0]-5 and 4<int(u*pint.shape[1])%pint.shape[1]<pint.shape[1]-5])
    ce=np.array([q_ for q_ in ce if 4<int(q_[1]*pint.shape[0])%pint.shape[0]<pint.shape[0]-5 and 4<int(q_[0]*pint.shape[1])%pint.shape[1]<pint.shape[1]-5])
    e_=px.std(1).mean(1)*2+np.abs(px.mean(1)-np.median(px.mean(1),0)).mean(1); uv=ce[e_.argmin()]; print('remendo',lab,len(T_),'cor',px[e_.argmin()].mean(0).round())
    di,iv=cKDTree(P[m]).query(V_,k=4); wv=(W[m][iv]/(di[...,None]+.004)).sum(1); return V_,N_,np.tile(uv,(len(V_),1)),wv,T_
RM=[remendo(14,.632,.945,11,-1.52,.40,9,.0015),remendo(12,.584,.655,4,-1.15,.40,9,.0005)]
no=n1; RV=np.vstack([q[0] for q in RM]); RN=np.vstack([q[1] for q in RM]); RU=np.vstack([q[2] for q in RM]); RW=np.vstack([q[3] for q in RM]); RT=[]
for q in RM: RT.append(q[4]+no); no+=len(q[0])
RT=np.vstack(RT); ro=np.argsort(-RW,1)[:,:4]; rw=np.take_along_axis(RW,ro,1); rw/=rw.sum(1,keepdims=True); rw[rw<.02]=0; rw/=rw.sum(1,keepdims=True); ro[rw==0]=0
o=np.vstack([o,ro]); ww=np.vstack([ww,rw]); EX={'POSITION':RV,'NORMAL':RN,'TEXCOORD_0':RU}
_ac=ac
def com(i,k): a_=_ac(i); return np.vstack([a_,EX[k].astype(a_.dtype)])
cena=[0]; mes=[]
def malha(nome,orig,f):
    at=ms[orig]['attributes']; u,i=np.unique(f,return_inverse=True); i=i.reshape(-1,3)
    mes.append({'name':nome,'primitives':[{'attributes':{'POSITION':add(com(at['POSITION'],'POSITION')[u],5126,'VEC3',34962,True),'NORMAL':add(com(at['NORMAL'],'NORMAL')[u],5126,'VEC3',34962),'TEXCOORD_0':add(com(at['TEXCOORD_0'],'TEXCOORD_0')[u],5126,'VEC2',34962),'JOINTS_0':add(o[u].astype('u1'),5121,'VEC4',34962),'WEIGHTS_0':add(ww[u].astype('<f4'),5126,'VEC4',34962)},'indices':add(i.astype('<u2').ravel()[:,None],5123,'SCALAR',34963)}]}); nos.append({'name':nome,'mesh':len(mes)-1,'skin':0}); cena.append(len(nos)-1); print(nome,len(u),len(i))
ap_=(hm[F].sum(1)==1); print('aparas',ap_.sum()); FC=np.vstack([F[~fm&~ap_],RT]); malha('corpo','corpo',FC); malha('corpo_curto','corpo_curto',FC); malha('martelo_cinto','corpo',F[fm])
ib=add(IBn,5126,'MAT4'); gl={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':cena}],'nodes':nos,'meshes':mes,'skins':[{'joints':list(range(len(J))),'inverseBindMatrices':ib,'skeleton':0}],'accessors':acs,'bufferViews':bv,'buffers':[{'byteLength':len(bl)}]}
js=json.dumps(gl).encode(); js+=b' '*(-len(js)%4); bl+=b'\0'*(-len(bl)%4)
open(S+'rig/aprendiz.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(bl))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bl),b'BIN\0')+bytes(bl))
json.dump({'juntas':{k:loc[k].round(5).tolist() for k in J},'pai':PAI,'pe':info['pe'],'dedos':EIXO},open(S+'rig/aprendiz_juntas.json','w'),indent=1)

q=P[hm]; bx=q[q[:,1]<np.percentile(q[:,1],8)].mean(0)-jt['martelo']; print('ponta do cabo',bx.round(3),'martelo em',loc['martelo'].round(3),'coxa',loc['coxa_d'].round(3),loc['canela_d'].round(3)); hq=q-jt['martelo']; print('cabeça',hq[hq[:,1]>-.1].min(0).round(3),hq[hq[:,1]>-.1].max(0).round(3))
