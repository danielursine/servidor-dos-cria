# Mão esquerda riggada de @webxr-input-profiles/assets 1.0.20 (generic-hand/left.glb, MIT). Uso no LEIAME.md.
import bpy,math,json,sys,os
AQUI=globals().get('AQUI') or os.path.dirname(os.path.abspath(__file__))
import numpy as np
from mathutils import Vector,Matrix
S=1.55
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.environ.get('MAO_GLB','left.glb'))
o=[q for q in bpy.data.objects if q.type=='MESH' and len(q.vertex_groups)][0]; arm=[q for q in bpy.data.objects if q.type=='ARMATURE'][0]
H={b.name:np.array(arm.matrix_world@b.head_local) for b in arm.data.bones}
me=o.data; V=np.array([o.matrix_world@v.co for v in me.vertices]); me.calc_loop_triangles(); T=np.array([t.vertices for t in me.loop_triangles])
gn=[g.name for g in o.vertex_groups]; W=np.zeros((len(V),len(gn)))
for v in me.vertices:
    for g in v.groups: W[v.index,g.group]=g.weight
W/=W.sum(1,keepdims=True)
# costura: junta vertices iguais
key={};mp=[];
for i,p in enumerate(np.round(V,6)): mp.append(key.setdefault(tuple(p),i))
T=np.array(mp)[T]; T=np.array([t for t in T if len(set(t))==3])
F={'index':'index-finger','middle':'middle-finger','ring':'ring-finger','pinky':'pinky-finger'}
def rot(ax,a,c):
    M=Matrix.Translation(Vector(c))@Matrix.Rotation(math.radians(a),4,Vector(ax))@Matrix.Translation(-Vector(c)); return np.array(M)
def posa(P):
    B={n:np.eye(4) for n in gn}
    for f,pre in F.items():
        a=P[f]; M=np.eye(4)
        for k,j in enumerate(['proximal','intermediate','distal']):
            n=f'{pre}-phalanx-{j}'; c=(M@np.append(H[n],1))[:3]; ax=M[:3,:3]@np.array([0,1,0])
            R=rot(ax,-a[k],c)
            if k==0: R=R@np.array(rot((M[:3,:3]@np.array([1,0,0])),a[3],c))
            M=R@M; B[n]=M
        B[pre+'-tip']=M
    t=P['thumb']; M=np.eye(4)
    d=H['thumb-tip']-H['thumb-metacarpal']; d/=np.linalg.norm(d); fl=np.cross(d,[1,0,0.0]); fl/=np.linalg.norm(fl)
    for k,j in enumerate(['thumb-metacarpal','thumb-phalanx-proximal','thumb-phalanx-distal']):
        c=(M@np.append(H[j],1))[:3]; R=rot(M[:3,:3]@fl,t[k],c)
        if k==0: R=rot((1,0,0),t[3],c)@R
        M=R@M; B[j]=M
    B['thumb-tip']=M
    return B
def pele(X,WW,B): 
    A=np.array([B[n] for n in gn]); h=np.c_[X,np.ones(len(X))]; return np.einsum('vb,bij,vj->vi',WW,A,h)[:,:3]
# unhas: placa curva no dorso da ponta (dorso = -X no repouso; polegar: contrario da flexao)
NV=[];NT=[];NW=[]
def unha(tip,dist,dorso,larg,comp):
    p0=H[dist];p1=H[tip]; ax=p1-p0; ax/=np.linalg.norm(ax); up=np.array(dorso,float); up-=ax*up.dot(ax); up/=np.linalg.norm(up); sd=np.cross(ax,up)
    from mathutils.bvhtree import BVHTree
    bv=BVHTree.FromPolygons([Vector(v) for v in V],[tuple(int(q) for q in t) for t in T]); b=len(NV); nu,nv=7,6
    for i in range(nu):
        for j in range(nv):
            u=i/(nu-1)*2-1; v=j/(nv-1); w=larg*(1-.35*max(0,v-.6)/.4*abs(u))*(.82 if j==0 else 1)
            q=p1+ax*(comp*(v-.62)+ (-.0010*u*u if v>.9 else 0))+sd*u*w*.5
            r=bv.ray_cast(Vector(q+up*.03),Vector(-up)); s=np.array(r[0]) if r[0] else q
            NV.append(s+up*(.00045 if 0<j and 0<i<nu-1 else -.0003)); x=np.zeros(len(gn)); x[gn.index(dist)]=1; NW.append(x)
    for i in range(nu-1):
        for j in range(nv-1):
            a=b+i*nv+j; NT.extend([[a,a+nv,a+1],[a+1,a+nv,a+nv+1]])
for f,pre in F.items(): unha(pre+'-tip',pre+'-phalanx-distal',(-1,0,0),{'index':.0105,'middle':.0108,'ring':.0100,'pinky':.0086}[f],.0125)
d=H['thumb-tip']-H['thumb-phalanx-distal']; d/=np.linalg.norm(d); fl=np.cross(d,[1,0,0.]); dorso=-np.cross(fl,d); unha('thumb-tip','thumb-phalanx-distal',dorso,.0130,.0150)
NV=np.array(NV);NT=np.array(NT);NW=np.array(NW)
PF=json.load(open(os.path.join(AQUI,'pose.json')))
def quadro(P):
    a=math.radians(P['phi']); c,s=math.cos(a),math.sin(a)
    M=np.array([[0,-1,0],[0,0,-1],[1,0,0.]]); R=np.array([[c,-s,0],[s,c,0],[0,0,1]]); tl=math.radians(P.get('tomba',0)); X=np.array([[1,0,0],[0,math.cos(tl),-math.sin(tl)],[0,math.sin(tl),math.cos(tl)]])
    return lambda X0:(X0-np.array(P['centro']))@(X@R@M).T*S+np.array(P['pos'])
def tudo(nome):
    P=PF[nome]; B=posa(P); Q=quadro(P); return Q(pele(V,W,B)),Q(pele(NV,NW,B)),Q(np.array([H['wrist'],H['wrist']+np.array([0,0,.1])]))
def malha(n,v,t,cor):
    m=bpy.data.meshes.new(n); m.from_pydata([tuple(x) for x in v],[],[tuple(int(q) for q in x) for x in t]); m.shade_smooth(); ob=bpy.data.objects.new(n,m); bpy.context.scene.collection.objects.link(ob)
    mt=bpy.data.materials.new(n); mt.use_nodes=True; mt.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(*cor,1); m.materials.append(mt); return ob
def braco(pulso,dirr,normal):
    # antebraco e bracadeira: aneis elipticos a partir do pulso
    d=dirr/np.linalg.norm(dirr); n=normal-d*normal.dot(d); n/=np.linalg.norm(n); s=np.cross(d,n); L=[]
    perf=[('pele',[(-.012,.0275,.0205),(.03,.030,.023),(.055,.034,.027)]),
      ('couro',[(.008,.0318,.0248),(.006,.0350,.0280),(.010,.0372,.0300),(.020,.0372,.0300),(.024,.0350,.0282),(.060,.0385,.0315),(.100,.0430,.0360),(.150,.0480,.0410)]),
      ('fio',[(.0125,.0376,.0304),(.0135,.0386,.0314),(.0160,.0386,.0314),(.0170,.0376,.0304)])]
    out=[]
    for nome,an in perf:
        k=22; v=[]; t=[]
        for z,a,b in an:
            for i in range(k):
                g=2*math.pi*i/k; v.append(pulso+S*(d*z+s*math.cos(g)*a+n*math.sin(g)*b))
        for r in range(len(an)-1):
            for i in range(k):
                a0=r*k+i;a1=r*k+(i+1)%k; t+= [[a0,a1,a0+k],[a1,a1+k,a0+k]]
        out.append((nome,np.array(v),np.array(t)))
    return out
