"""Passa os clipes para o aprendiz: gira pelas juntas, planta o pé por IK, tira o corpo de dentro do chão."""
import os, sys; sys.path[:0]=[os.path.dirname(__file__), os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
import numpy as np, json
from scipy.spatial.transform import Rotation as R
from ual import Fonte, S
from gltf_pecas import ler
FPS=30.
MAPA={'quadril':'pelvis','tronco':'spine_02','peito':'spine_03','pescoco':'neck_01','cabeca':'Head'}
for a,b in (('e','l'),('d','r')): MAPA.update({f'{m}_{a}':f'{u}_{b}' for m,u in (('ombro','clavicle'),('braco','upperarm'),('ante','lowerarm'),('mao','hand'),('coxa','thigh'),('canela','calf'),('pe','foot'),('ponta','ball'))})
CL={'u1':['Idle_Loop','Sword_Idle','Walk_Loop','Jog_Fwd_Loop','Sprint_Loop','Jump_Start','Jump_Loop','Jump_Land','Roll','Sword_Attack','Hit_Chest','Hit_Head','Death01','PickUp_Table','Interact','Sitting_Idle_Loop','Idle_Talking_Loop','Crouch_Idle_Loop','Crouch_Fwd_Loop','Swim_Idle_Loop','Swim_Fwd_Loop'],
    'u2':['Sword_Regular_Combo','Sword_Heavy_Combo','Sword_Dash','Sword_Block','Idle_Shield_Loop','Hit_Knockback','LayToIdle','TreeChopping_Loop','OverhandThrow','NinjaJump_Start','NinjaJump_Idle_Loop','NinjaJump_Land','Sword_Regular_A_Rec','Sword_Regular_B_Rec','Shield_OneShot','Consume','Slide_Start','Slide_Loop','Slide_Exit']}
if os.environ.get('SO'): CL={f:[c for c in l if c in os.environ['SO'].split(',')] for f,l in CL.items()}   # só alguns clipes; guardar_movimentos.gd soma aos que já existem
e=ler(S+'rig/aprendiz.glb'); info=json.load(open(S+'rig/aprendiz_juntas.json')); J=list(info['juntas']); LOC={k:np.array(v) for k,v in info['juntas'].items()}; PAI=info['pai']; pe=info['pe']
Y=R.from_euler('y',180,degrees=True); Ym=Y.as_matrix()
def ali(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b); v=np.cross(a,b); s=np.linalg.norm(v); return R.from_rotvec(v/max(s,1e-9)*np.arctan2(s,a@b))
def ali_n(a,b):   # vários b
    a=a/np.linalg.norm(a,axis=-1,keepdims=True);b=b/np.linalg.norm(b,axis=-1,keepdims=True); v=np.cross(a,b); s=np.linalg.norm(v,axis=1); return R.from_rotvec(v/np.maximum(s,1e-9)[:,None]*np.arctan2(s,(a*b).sum(1))[:,None])
COXA=-LOC['canela_d'][1]; CAN=-LOC['pe_d'][1]; ALT=pe['altura']
F={}; out={}
# pontos da malha para saber se algo entra no chão
x=e['pecas']['corpo']; Pm=x['P']; Wm=x['W']; import struct
def ibm():
    b=open(S+'rig/aprendiz.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); a=g['accessors'][g['skins'][0]['inverseBindMatrices']]; v=g['bufferViews'][a['bufferView']]
    return np.frombuffer(b[28+n:],'<f4',a['count']*16,v['byteOffset']).reshape(-1,4,4).transpose(0,2,1).astype(float)
IB=ibm(); nm=e['juntas']; ama=np.arange(0,len(Pm),3); ama=ama[(Wm[ama][:,[nm.index(k) for k in nm if k.startswith('pe_') or k.startswith('ponta_')]].sum(1)<.3)]
Pb=np.einsum('jab,vb->vja',IB[:,:3,:3],Pm[ama])+IB[None,:,:3,3]
def montar(quad,G):
    P={'quadril':quad}
    for k in J[1:]:
        p=PAI[k]; P[k]=P[p]+G[p].apply(LOC[k])
    return P
for f,cs in CL.items():
    u=Fonte(S+f'mov/{f}.glb'); P0,G0=u.glob(u.t0[None],u.q0[None]); I=u.ix; p0=P0[0]@Ym.T
    d=lambda a,b:p0[I[b]]-p0[I[a]]
    # pose do aprendiz que equivale ao T da fonte
    Tb={k:R.identity() for k in MAPA}
    for s,b,sg in (('e','l',-1),('d','r',1)):
        z=R.from_euler('z',90*sg,degrees=True); h=np.array([sg,0,0.])
        Tb['braco_'+s]=ali(h,d('upperarm_'+b,'lowerarm_'+b))*z; Tb['ante_'+s]=ali(h,d('lowerarm_'+b,'hand_'+b))*z; Tb['mao_'+s]=ali(h,d('hand_'+b,'middle_01_'+b))*z
        ba=np.array([0,-1.,0]); Tb['coxa_'+s]=ali(ba,d('thigh_'+b,'calf_'+b)); Tb['canela_'+s]=ali(ba,d('calf_'+b,'foot_'+b))
    k=(COXA+CAN)/(np.linalg.norm(d('thigh_r','calf_r'))+np.linalg.norm(d('calf_r','foot_r'))); alt0=p0[I['foot_r']][1]; 
    toe0=d('foot_r','ball_leaf_r'); calc0=np.array([0,-alt0,.06])
    print(f,'escala',round(k,3))
    for c in cs:
        dur,t,q=u.clipe(c,FPS); n=len(t); r=I['root']; raiz=-(t[:,r,2]-t[0,r,2])*k; t[:,r]=u.t0[r]; P,G=u.glob(t,q); P=P@Ym.T
        g={m:Y*G[I[b]]*G0[I[b]].inv()*Y.inv()*Tb[m] for m,b in MAPA.items()}
        hip=(P[:,I['thigh_l']]+P[:,I['thigh_r']])/2; H=hip*k; H[:,1]=(hip[:,1]-alt0)*k+ALT
        quad=H-g['quadril'].apply((LOC['coxa_d']+LOC['coxa_e'])/2)
        sobe=np.zeros(n)
        for volta in range(3):
            anc={s:quad+g['quadril'].apply(LOC['coxa_'+s]) for s in 'ed'}
            for s,b in (('e','l'),('d','r')):
                A=P[:,I['foot_'+b]]; alvo=anc[s]+(A-P[:,I['thigh_'+b]])*k
                # na altura da sola: o ponto mais baixo da bota acompanha o ponto mais baixo do pé da fonte
                gu=Y*G[I['foot_'+b]]*G0[I['foot_'+b]].inv()*Y.inv(); bl=Y*G[I['ball_'+b]]*G0[I['ball_'+b]].inv()*Y.inv()
                ball0=d('foot_'+b,'ball_'+b); ball0[1]=-alt0; tip0=d('ball_'+b,'ball_leaf_'+b); tip0[1]=0
                bx=A+gu.apply(ball0); lo_u=np.minimum(np.minimum((A+gu.apply(calc0))[:,1],bx[:,1]),(bx+bl.apply(tip0))[:,1])
                cal=np.array([0,-ALT,pe['calcanhar']]); bo=np.array([0,-ALT,LOC['ponta_d'][2]]); ti=np.array([0,0,-pe['ponta']-LOC['ponta_d'][2]])
                meu=lambda a:np.minimum(np.minimum((a+g['pe_'+s].apply(cal))[:,1],(a+g['pe_'+s].apply(bo))[:,1]),(a+g['pe_'+s].apply(bo)+g['ponta_'+s].apply(ti))[:,1])
                quer=np.maximum(lo_u,0)*k; lo=meu(alvo); w=np.clip(1-lo_u/.10,0,1)
                alvo[:,1]+=np.maximum((quer-lo)*w,-lo)*(1 if volta<9 else 0)
                a0=anc[s]; v=alvo-a0; D=np.linalg.norm(v,axis=1); lim=(COXA+CAN)*.9985; Dc=np.minimum(D,lim); vn=v/D[:,None]
                joe=P[:,I['calf_'+b]]-P[:,I['thigh_'+b]]; polo=joe-(joe*vn).sum(1)[:,None]*vn; m=np.linalg.norm(polo,axis=1); fr=g['coxa_'+s].apply([0,0,-1.]); fr=fr-(fr*vn).sum(1)[:,None]*vn; fr/=np.linalg.norm(fr,axis=1)[:,None]
                ww=np.clip(m/.06,0,1)[:,None]; polo=polo/np.maximum(m,1e-6)[:,None]*ww+fr*(1-ww); polo/=np.linalg.norm(polo,axis=1)[:,None]
                xx=(COXA**2-CAN**2+Dc**2)/(2*Dc); hh=np.sqrt(np.maximum(COXA**2-xx**2,0)); K=vn*xx[:,None]+polo*hh[:,None]; fim=vn*Dc[:,None]
                falta=D-Dc
                if s=='e': dl=falta*vn[:,1]
                else: dl=np.where(np.abs(dl)>np.abs(falta*vn[:,1]),dl,falta*vn[:,1])
                bc=g['coxa_'+s].apply([0,-1.,0]); ba=g['canela_'+s].apply([0,-1.,0])
                if volta==2: g['coxa_'+s]=ali_n(bc,K)*g['coxa_'+s]; g['canela_'+s]=ali_n(ba,fim-K)*g['canela_'+s]
            if volta<2 and c not in ('Roll','Slide_Start','Slide_Loop','Slide_Exit'): quad[:,1]+=np.minimum(dl,0)
        # corpo solto: nada além do pé entra no piso
        M=montar(quad,{**{j:g.get(j,None) for j in J},**{j:g['cabeca'] for j in ()}}) if 0 else None
        gg={}
        for j in J: gg[j]=g[j] if j in g else gg[PAI[j]]
        PP=montar(quad,gg); RM=np.stack([gg[j].as_matrix() for j in nm],1); TM=np.stack([PP[j] for j in nm],1); wm=Wm[ama]
        yv=np.stack([np.einsum('vj,vj->v',wm,np.einsum('jb,vjb->vj',RM[i][:,1],Pb)+TM[i][:,1]) for i in range(n)]); lo=yv.min(1)
        out[c]=dict(dur=dur,n=n,raiz=raiz.round(4).tolist(),quad=quad,g=gg,loop=c.endswith('_Loop'),lo=lo); af=lo.min()
        print(c,'dur %.2f'%dur,'avanço %.2f'%raiz[-1],'corpo mais baixo %.3f'%af,'desce %.3f'%dl.min(),'quadril y %.2f..%.2f'%(quad[:,1].min(),quad[:,1].max()))
        if af<.0:
            from scipy.ndimage import gaussian_filter1d, maximum_filter1d
            s_=np.maximum(-lo+.004,0); s_=np.maximum(gaussian_filter1d(maximum_filter1d(s_,3),1.2),0); quad[:,1]+=s_; out[c]['quad']=quad
B=list(MAPA); res={}
for c,o in out.items():
    q=[]
    for j in B:
        p=PAI[j]; r=o['g'][j] if not p else o['g'][p].inv()*o['g'][j]; a=r.as_quat()
        for i in range(1,len(a)):
            if a[i]@a[i-1]<0: a[i]*=-1
        q.append(a)
    if c=='Sword_Heavy_Combo':   # o clipe salta 90 graus num quadro só; em 60 fps isso vira um tranco
        suave=lambda v:np.concatenate([v[:1],.25*v[:-2]+.5*v[1:-1]+.25*v[2:],v[-1:]])
        for _ in range(2): q=[suave(a) for a in q]; o['quad']=suave(o['quad']); o['raiz']=suave(np.array(o['raiz'])).round(4).tolist()
        q=[a/np.linalg.norm(a,axis=1,keepdims=True) for a in q]
    res[c]=dict(dur=round(o['dur'],4),n=o['n'],laco=o['loop'],raiz=[-v for v in o['raiz']],quad=np.round(o['quad'],4).ravel().tolist(),q=np.round(np.stack(q,1),4).ravel().tolist())
    if o['loop']: a=np.stack(q,1); print('laço',c,np.abs(np.abs((a[0]*a[-1]).sum(-1))-1).max().round(4))
json.dump(dict(ossos=B,fps=FPS,clipes=res),open(S+'rig/movimentos.json','w')); import pickle; pickle.dump({c:dict(quad=o['quad'],q={j:o['g'][j].as_quat() for j in B},raiz=o['raiz']) for c,o in out.items()},open(S+'rig/mov.pkl','wb'))
