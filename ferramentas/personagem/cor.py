"""Diz o material de cada parte numerada e pinta. Outra escultura = outros números em p(...)."""
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates
z=np.load('mesh.npz');V,N,F,E,c=[z[k] for k in('V','N','F','E','c')]; l=np.load('seg.npy')
H=lambda h:np.array([int(h[i:i+2],16) for i in(1,3,5)],float)
R=['pele','cabelo','faixa','regata','jardineira','barra','couro','couro_esc','bota','sola','ferro','madeira','latao','corrente','mostrador','sola2']
COR=dict(pele='#e2a074',cabelo='#2a2430',faixa='#2c4486',regata='#e9dfca',jardineira='#4b423e',barra='#77706a',couro='#7a4a2c',couro_esc='#5c3622',bota='#74452a',sola='#94683f',ferro='#5d616c',madeira='#95602f',latao='#d8a23c',corrente='#a9adb6',mostrador='#fff0cc',sola2='#000000')
ix={k:i for i,k in enumerate(R)}
g=np.full(l.max()+1,ix['cabelo'])
def p(k,*a): g[list(a)]=ix[k]
p('jardineira',14,0,1,36,49,70); p('barra',12,13); p('regata',7,28,30); p('pele',114,44,15,17,4,5,20,24,101,9)
p('couro',106,94,29,93,35,92,39,22,23,85); p('couro_esc',16,10,26,27,31,108,91,100,110,116,79,109,102,111)
p('bota',2,3,33,34,57,59); p('couro_esc',52,61); p('sola',6,8); p('latao',21,25); p('corrente',19,104); p('ferro',11,107,53); p('madeira',18); p('faixa',48,42,112)
r=g[l].copy(); x,y,zz=V.T
f=np.interp(zz,[-.15,-.07,.013,.09],[.714,.738,.763,.780])
f=f-.013*np.clip(x/.08,0,1)*(zz>.03)
q=l==9
r[q&(y>f)]=ix['faixa']
r[q&(y<=f)&(zz<-.062)]=ix['cabelo']; r[q&(y<=f+.01)&(x>.098)&(zz<.02)&(y>.69)]=ix['cabelo']
s0=l==0
r[s0&(y>.17)]=ix['couro']
r[(l==1)&(y<.2)&(x>.05)&((x-.15)**2/.085**2+(y-.13)**2/.085**2>.62)&(x+y*.6>.225)]=ix['couro']
d=np.hypot(x-.172,y+.075)
r[(d<.040)&(zz>.05)&np.isin(l,[25,0])]=ix['latao']
r[(d<.029)&(zz>.05)&np.isin(l,[25,0])]=ix['mostrador']
r[s0&(y<.11)&(y>-.045)&(x>.115)&(x<.20)&(c>40)&(zz>.02)]=ix['corrente']
r[(l==21)&(y<.055)]=ix['corrente']
T=cKDTree(V); rng=np.random.default_rng(5); K=cKDTree(rng.uniform(-1,1,(9000,3))); tomc=rng.normal(0,1,9000)
base=np.array([H(COR[k]) for k in R])
sm=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
def so_de_fora(vis):
    """pinta usando só a casca visível, senão o avesso da malha mancha as dobras"""
    global T,N,c,r
    T=cKDTree(V[vis]);N=N[vis];c=c[vis];r=r[vis]
def pinta(P,neutro=False,Nf=None):
    """cor pintada em cada ponto; devolve (cor, regiao)"""
    d,i=T.query(P,k=3 if Nf is None else 14)
    if Nf is not None:   # ignora a casca de trás: normal contrária à da face
        d=d+.05*((N[i]*Nf[:,None]).sum(2)<.25); o=np.argsort(d,1)[:,:3]; d=np.take_along_axis(d,o,1); i=np.take_along_axis(i,o,1)
    w=1/(d+1e-5); w/=w.sum(1,keepdims=True)
    n=(N[i]*w[...,None]).sum(1); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; cu=(c[i]*w).sum(1); re=r[i[:,0]]
    # frente do rosto: pele lisa, sem as dobras fundas da escultura
    q=(P[:,1]>.612)&(P[:,1]<.70)&(P[:,2]>.045)&(np.abs(P[:,0]-.008)<.065); re=np.where(q,ix['pele'],re); cu=np.where(q,0,cu)
    B=base[re].copy()
    if neutro:
        for k in('pele','cabelo','faixa','jardineira'): B[re==ix[k]]=[150,150,150]
        B[re==ix['barra']]=[196,194,190]
    X,Y,Z=P.T
    a=tomc[K.query(P*[1,.6,1])[1]]*.045           # facetas pintadas
    a+=.16*n[:,1]+.05*n[:,2]                        # luz de cima
    a+=np.clip(cu/500,0,.22)*np.where(re==ix['pele'],.4,1)-np.clip(-cu/260,0,.6)*np.where(re==ix['pele'],.6,1)
    a+=np.where(re==ix['pele'],-.10*sm(.62,.56,Y)*sm(.64,.60,Y),0)
    q=re==ix['madeira']; a=a+q*.1*np.sin(P[:,0]*330+np.sin(Y*20)*2)
    q=np.isin(re,[ix['bota'],ix['couro'],ix['couro_esc']]); a=a+q*.05*np.sin(Y*90+X*60+tomc[K.query(P*.5)[1]])
    q=re==ix['cabelo']; a=a+q*(.16*sm(.86,.93,Y))
    a=a[:,None]; luz=np.array([255,236,205.]) if not neutro else np.array([255,250,240.]); som=np.array([34,16,38.])
    C=np.where(a>0,B+(luz-B)*np.clip(a,0,.7),B+(som-B)*np.clip(-a*1.25,0,.8))
    # manchas de fuligem e calor da pele
    pe=re==ix['pele']; rg=re==ix['regata']
    def mancha(cx,cy,rx,ry,cor,f,cond):
        k=(np.clip(1-((X-cx)/rx)**2-((Y-cy)/ry)**2,0,1)**.7*f*cond)[:,None]; C[:]=C+(np.array(cor,float)-C)*k
    fr=n[:,2]>.15
    mancha(.07,.42,.03,.045,(96,84,84),.4,rg&fr); mancha(.11,.36,.02,.03,(96,84,84),.35,rg&fr); mancha(-.02,.5,.03,.02,(120,104,96),.25,rg&fr); mancha(-.1,.25,.04,.03,(110,96,90),.3,rg); mancha(.02,.3,.07,.05,(110,96,90),.25,rg&~fr)
    if True:
        rub=(214,104,78) if not neutro else (190,120,112)
        for sx in(-1,1): mancha(.004+sx*.05,.69,.022,.014,rub,.38,pe&fr&(Y>.6)); mancha(sx*.31,.21,.05,.04,rub,.22,pe)
        mancha(.008,.69,.016,.012,rub,.3,pe&fr); mancha(-.16,-.4,.05,.03,rub,.25,pe); mancha(.17,-.4,.05,.03,rub,.25,pe)
        # rosto
        F_=pe&(n[:,2]>.05)&(Y>.6)&(Z>.02)
        def risco(pts,larg,cor,f=.95):
            pts=np.array(pts,float); m=np.full(len(P),9.)
            idx=np.nonzero(F_)[0]; 
            for (x0,y0,w0),(x1,y1,w1) in zip(pts[:-1],pts[1:]):
                dx,dy=x1-x0,y1-y0; t=np.clip(((X[idx]-x0)*dx+(Y[idx]-y0)*dy)/(dx*dx+dy*dy),0,1)
                m[idx]=np.minimum(m[idx],np.hypot(X[idx]-x0-t*dx,Y[idx]-y0-t*dy)/(larg*(w0+(w1-w0)*t)))
            k=(sm(1.15,.75,m)*f)[:,None]; C[:]=C+(np.array(cor,float)-C)*k
        for s in(-1,1):
            q=lambda u,v:(CX+s*u,v)
            ell=lambda u,v,a_,b_:F_&(((X-CX-s*u)/a_)**2+((Y-v)/b_)**2<1)
            C[ell(.0385,EY-.004,.0215,.0105)&(Y<EY+.004)]=[250,244,232]
            k=ell(.0375,EY-.004,.0105,.0115)&(Y<EY+.0045); C[k]=[74,42,28]
            C[ell(.0375,EY-.003,.0055,.006)]=[22,14,18]; C[ell(.0345*1,EY+.0005,.0028,.003)]=[255,255,255]
            risco([(*q(.0165,EY-.001),.6),(*q(.028,EY+.006),1),(*q(.045,EY+.0065),1.1),(*q(.060,EY+.001),.8)],.0036,(40,22,24))
            risco([(*q(.024,EY-.014),.4),(*q(.04,EY-.0165),.7),(*q(.055,EY-.012),.3)],.0016,(150,84,64),.7)
            risco([(*q(.014,EY+.019),.9),(*q(.035,EY+.0255),1.2),(*q(.062,EY+.019),.5)],.0042,(40,28,32))
        risco([(CX-.027,MY+.001,.4),(CX-.01,MY-.001,1),(CX+.012,MY-.001,1),(CX+.030,MY+.003,.5)],.0024,(120,52,44))
        risco([(CX-.014,MY-.0085,.6),(CX+.014,MY-.0085,.6)],.0034,(206,112,92),.45)
    # mostrador do relogio com ponteiros
    k=re==ix['mostrador']; u,v=X-.172,Y+.075
    C[k&(np.abs(u)<.0022)&(v>0)&(v<.02)]=[50,30,24]; C[k&(np.abs(v)<.0022)&(u>0)&(u<.014)]=[50,30,24]; C[k&(np.hypot(u,v)>.024)]=[150,96,40]
    return np.clip(C,0,255),re
CX,EY,MY=.008,.722,.662
if __name__=='__main__':
    from partes import vista; from PIL import Image
    C,_=pinta(V)
    a=[vista('x.png',*q,.58,.96,-.2,.2,2400,C,False) for q in((0,1,2,1),(2,1,0,-1))]; w,h=a[0].size
    b=[vista('x.png',*q,-.96,.96,-.4,.4,480,C,False).resize((384,h)) for q in((0,1,2,1),(0,-1,2,-1),(2,-1,0,1))]
    o=Image.new('RGB',(2*w+3*384,h)); xx=0
    for i in a+b: o.paste(i,(xx,0)); xx+=i.width
    o.save('pint.png')
