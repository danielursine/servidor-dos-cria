# Escreve as três poses da mão (fechada, meio, aberta) em mao.json, na moldura do relógio (x direita, y cima, z para quem olha).
import os; AQUI=os.path.dirname(os.path.abspath(__file__))
exec(open(AQUI+'/pose.py').read())
def mistura(a,b,k): return {q:([x+(y-x)*k for x,y in zip(a[q],b[q])] if isinstance(a[q],list) else a[q]+(b[q]-a[q])*k) for q in a}
PF['meio']=mistura(PF['fechada'],PF['aberta'],.5)
def normais(v,t):
    n=np.zeros_like(v); f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
    for i in range(3): np.add.at(n,t[:,i],f)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
usa=np.unique(T); novo=-np.ones(len(V),int); novo[usa]=np.arange(len(usa)); TT=novo[T]
sai={'papel':[],'tri':[],'poses':{}}
for nome in ['fechada','meio','aberta']:
    v,n,p=tudo(nome); q=quadro(PF[nome]); u=q(np.array([[1,0,0.],[0,0,0]])); partes=[(0,v[usa],TT),(1,n,NT)]+[({'pele':0,'couro':2,'fio':3}[a],b,c) for a,b,c in braco(p[0],p[1]-p[0],u[0]-u[1])]
    vs=[];ns=[];base=0;tr=[];pa=[]
    for r,a,t in partes:
        m=normais(a,t)
        if r>=2 or len(a)==66: # tubo: normal para fora do eixo
            d=(p[1]-p[0])/np.linalg.norm(p[1]-p[0]); e=a-p[0]; e=e-np.outer(e@d,d)
            if (m*e).sum()<0: m=-m; t=t[:,::-1]
        vs.append(a);ns.append(m);tr.append(t+base);pa+=[r]*len(a);base+=len(a)
    sai['poses'][nome]=[np.round(np.vstack(vs),5).ravel().tolist(),np.round(np.vstack(ns),3).ravel().tolist()]
    sai['papel']=pa; sai['tri']=np.vstack(tr)[:,::-1].ravel().tolist()
json.dump(sai,open(AQUI+'/mao.json','w'),separators=(',',':')); print(len(sai['papel']),'pontos',len(sai['tri'])//3,'triangulos')
