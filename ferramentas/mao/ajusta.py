import os; AQUI=os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(AQUI,'pose.py')).read())
from scipy.optimize import minimize
names=['index','middle','ring','pinky']; ang=[38,10,-17,-43]; tz=.024
pol=lambda a,r,z:np.array([r*math.cos(math.radians(a)),r*math.sin(math.radians(a)),z])
AL=[pol(a,.082,tz) for a in ang]; TH=pol(214,.083,.024)
def dec(x):
    P={'phi':x[0],'tomba':x[1],'centro':[0,-0.005,-0.01],'pos':[x[2]/100,x[3]/100,x[4]/100]}
    for i,f in enumerate(names): P[f]=list(map(float,x[5+4*i:9+4*i]))
    P['thumb']=list(map(float,x[21:25])); return P
x0=np.array([-34,0,2.5,-3.5,-3.2, 30,60,45,4, 28,64,48,0, 28,62,46,-4, 28,60,44,-9, 5,10,10,20.])
sub=slice(None,None,3); Vs=V[sub];Ws=W[sub]
mid=np.array([0,35,50,38,0]); 
def custo(x):
    P=dec(x);B=posa(P);Q=quadro(P); c=0
    for f,al in zip(names,AL):
        p=Q(((B[F[f]+'-tip']@np.r_[H[F[f]+'-tip'],1.])[:3])[None])[0]; c+=((p-al)**2).sum()*4e4
        a=np.array(P[f]); lim=[(5,75),(25,95),(12,65),(-16,16)]; c+=sum(max(0,l-q)**2+max(0,q-h)**2 for q,(l,h) in zip(a,lim))*.05; c+=.0015*(a[2]-.65*a[1])**2
    p=Q(((B['thumb-tip']@np.r_[H['thumb-tip'],1.])[:3])[None])[0]; c+=((p-TH)**2).sum()*4e4
    t=np.array(P['thumb']); c+=sum(max(0,l-q)**2+max(0,q-h)**2 for q,(l,h) in zip(t,[(-25,30),(-10,45),(-5,60),(-30,45)]))*.05
    X=Q(pele(Vs,Ws,B)); r=np.hypot(X[:,0],X[:,1]); dentro=np.minimum(.086-r,np.minimum(X[:,2]+.020,.0145-X[:,2])); c+=(np.clip(dentro,0,None)**2).sum()*6e3
    c+=.004*(x[0]+34)**2*.3+.004*x[1]**2
    c+=max(0,abs(x[1])-14)**2
    return c
best=x0
for k in range(4):
    r=minimize(custo,best,method='Powell',options={'maxiter':12,'maxfev':6000}); best=r.x; print(k,r.fun,flush=True)
P=dec(best); J=json.load(open(os.path.join(AQUI,'pose.json'))); J['fechada']={k:(v if isinstance(v,list) else float(v)) for k,v in P.items()}
A=json.loads(json.dumps(J['fechada']))
for f in names: A[f]=[A[f][0]*.35,A[f][1]*.40,A[f][2]*.45,A[f][3]*1.5]
A['thumb'][1]-=12;A['thumb'][2]-=10;A['thumb'][3]+=16
J['aberta']=A; json.dump(J,open(os.path.join(AQUI,'pose.json'),'w'),indent=1); print(json.dumps(J['fechada']))
