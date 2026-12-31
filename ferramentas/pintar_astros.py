# Pinta o sol e a lua com rosto: volume calculado por distância, luz de lado, depois pixel e pontilhado. Desenho próprio.
import numpy as np, sys, warnings
from PIL import Image
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def ln(v): return np.sqrt((v**2).sum(-1))
def V(*a): return np.array(a,dtype=np.float32)
def elip(p,c,r): q=(p-V(*c))/V(*r); k=ln(q); return (k-1)*min(r)
def caps(p,a,b,ra,rb):
    a=V(*a);b=V(*b);ba=b-a;h=np.clip(((p-a)@ba)/(ba@ba),0,1); return ln(p-a-h[...,None]*ba)-(ra+(rb-ra)*h)
def ruido(p,s):
    # soma de senos baratos, suficiente para pedra
    r=np.random.RandomState(s); o=0
    for f,a in [(3,1.),(6.5,.5),(13,.27),(27,.14)]:
        for _ in range(3): d=r.normal(size=3); d/=np.linalg.norm(d); o=o+a/3*np.sin((p@d.astype(np.float32))*f*2+r.rand()*9)
    return o
def marcha(sdf,N,ext,passos=70):
    y,x=np.mgrid[0:N,0:N].astype(np.float32); x=(x+.5)/N*2-1; y=1-(y+.5)/N*2
    p=np.stack([x*ext,y*ext,np.full_like(x,2.2)],-1).reshape(-1,3); viva=np.arange(len(p)); hit=np.zeros(len(p),bool)
    for _ in range(passos):
        d=sdf(p[viva])[0]; p[viva,2]-=np.clip(d*.75,.0015,.4); ok=d<.004; hit[viva[ok]]=True
        viva=viva[(~ok)&(p[viva,2]>-1.6)]
        if len(viva)==0: break
    n=np.zeros_like(p); e=.006; q=p[hit]
    for i in range(3):
        o=np.zeros(3,np.float32); o[i]=e; n[hit,i]=sdf(q+o)[0]-sdf(q-o)[0]
    n[hit]/=np.maximum(ln(n[hit])[:,None],1e-6)
    d,m=sdf(q); mat=np.zeros(len(p),int); mat[hit]=m
    oc=np.ones(len(p)); s=0
    for h in (.05,.12,.25): s=s+np.clip(h-sdf(q+n[hit]*h)[0],0,h)/h
    oc[hit]=1-s/3*.95
    return p,n,mat,hit,oc
def junta(*l):
    d=l[0][0].copy(); m=np.full(len(d),l[0][1]);
    for a,k in l[1:]: q=a<d; d=np.where(q,a,d); m=np.where(q,k,m)
    return d,m
def boca(x,abre,larg,sobe): return sobe*(x/larg)**2      # curva do sorriso
# ---------- LUA: foice de pedra, nariz de gancho, pálpebra caída, dentes de ferradura
def lua(p):
    x,y,z=p[:,0],p[:,1],p[:,2]
    c=ln(p*V(1,1,1.25))-1.0
    furo=np.sqrt((x+.50)**2+(y-.20)**2+(z*.55)**2)-.86
    corpo=smax(c,-furo,.10)
    # rosto girado: eixo do rosto na barriga da foice
    a=-.32; X=(x-.42)*np.cos(a)-(y+.26)*np.sin(a); Y=(x-.42)*np.sin(a)+(y+.26)*np.cos(a); P=np.stack([X,Y,z],-1)
    zf=.60
    sob=np.minimum(caps(P,(-.25,.33,zf+.02),(-.09,.27,zf+.10),.045,.07),caps(P,(.40,.40,zf-.05),(.13,.27,zf+.10),.055,.075))
    corpo=smin(corpo,sob,.07)
    corpo=smin(corpo,smin(caps(P,(.02,.27,zf+.06),(.03,.06,zf+.22),.05,.085),elip(P,(.03,.03,zf+.18),(.115,.075,.10)),.05),.06)
    corpo=smin(corpo,np.minimum(elip(P,(-.32,.02,zf-.02),(.15,.12,.14)),elip(P,(.40,.03,zf-.08),(.15,.12,.14))),.09)
    corpo=smin(corpo,elip(P,(.08,-.47,zf-.20),(.20,.10,.16)),.16)
    for ex in(-.20,.26): corpo=smax(corpo,-elip(P,(ex,.19,zf+.11),(.125,.075,.10)),.04)
    olho=np.minimum(elip(P,(-.20,.18,zf+.03),(.10,.075,.09)),elip(P,(.26,.18,zf+.01),(.10,.075,.09)))
    palp=np.minimum(elip(P+V(0,0,0),(-.20,.225,zf+.035),(.112,.062,.10)),elip(P,(.26,.225,zf+.015),(.112,.062,.10)))
    curva=1.35*(X-.05)**2-.27; meia=.105*np.clip(1-((X-.05)/.47)**2,0,1)
    dentro=np.maximum(np.abs(Y-curva)-meia,np.abs(X-.05)-.44)
    cav=np.maximum(dentro,.42-z)
    corpo=smax(corpo,-cav,.025)
    beico=np.abs(np.maximum(np.abs(Y-curva)-meia,np.abs(X-.05)-.44))-.012
    # dentes: pontas largas que se encaixam
    fase=(X-.05)/.098; tri=np.abs((fase%1)*2-1); lim=curva+(tri*2-1)*meia*.86
    fr=np.minimum(np.abs(Y-lim)*.6,.05)
    den=np.maximum(dentro+.006,np.abs(z-(zf-.02-.22*(X-.05)**2))-.035); den=np.maximum(den,.011-fr)
    n=ruido(p,3)
    corpo=corpo+.010*n
    r=np.random.RandomState(8)
    for _ in range(16):
        t=r.uniform(-2.7,1.9); rr=r.uniform(.62,.95); q=V(np.cos(t)*rr,np.sin(t)*rr,0); 
        if q[0]>.0 and abs(q[1]+.2)<.55 and q[0]<.8: continue
        s=r.uniform(.04,.10); zz=np.sqrt(max(0,1-rr*rr))/1.25; corpo=smax(corpo,-(ln(p-V(q[0],q[1],zz+s*.45))-s),.02)
    return junta((corpo,1),(palp,1),(olho,2),(den,3),(np.maximum(dentro,np.abs(z-.36)-.03),4))
# ---------- SOL: máscara de latão com raios de lâmina, olho de quem acordou agora e sorriso de quem sabe de algo
RD=.47
def sol(p):
    x,y,z=p[:,0],p[:,1],p[:,2]; ang=np.arctan2(y,x); rr=np.sqrt(x*x+y*y)
    corpo=ln(p*V(1,1,1.15))-RD
    # aro batido em volta da cara, e dezesseis raios triangulares de aresta viva: longo, curto, longo
    aro=np.sqrt((rr-RD*1.02)**2+(z*.9)**2)-.045
    raios=np.full(len(p),9.,np.float32); r2=raios.copy()
    for k in range(16):
        a=k*2*np.pi/16+np.pi/16; longo=k%2==0; L=1.0 if longo else .76; b=.125 if longo else .088
        u=x*np.cos(a)+y*np.sin(a); w=np.abs(-x*np.sin(a)+y*np.cos(a)); t=np.clip((u-RD*.94)/(L-RD*.94),0,1); g=b*(1-t)
        d=np.maximum((w-g)*.92,(np.abs(z)-.10*(1-t)*(1-np.clip(w/np.maximum(g,1e-3),0,1))-.004)*.75); d=np.maximum(d,np.maximum(RD*.90-u,u-L))
        if longo: raios=np.minimum(raios,d)
        else: r2=np.minimum(r2,d)
    zf=RD*.80
    # sobrancelhas grossas, uma caída e outra erguida; pálpebra pesada; nariz de cunha; maçã do rosto
    corpo=smin(corpo,np.minimum(caps(p,(-.30,.205,zf-.10),(-.07,.150,zf+.05),.028,.050),caps(p,(.31,.270,zf-.12),(.07,.190,zf+.05),.028,.050)),.03)
    corpo=smin(corpo,smin(caps(p,(0,.15,zf+.03),(0,-.005,zf+.13),.030,.052),elip(p,(0,-.02,zf+.10),(.085,.050,.075)),.03),.035)
    corpo=smin(corpo,np.minimum(elip(p,(-.28,-.05,zf-.10),(.105,.080,.10)),elip(p,(.28,-.05,zf-.10),(.105,.080,.10))),.05)
    corpo=smin(corpo,elip(p,(0,-.40,zf-.24),(.13,.07,.12)),.08)
    for ex in(-.16,.16): corpo=smax(corpo,-elip(p,(ex,.085,zf+.035),(.095,.052,.085)),.02)
    olho=np.minimum(elip(p,(-.16,.080,zf-.02),(.085,.058,.075)),elip(p,(.16,.080,zf-.02),(.085,.058,.075)))
    palp=np.minimum(elip(p,(-.16,.108,zf-.012),(.094,.044,.084)),elip(p,(.16,.108,zf-.012),(.094,.044,.084)))
    # boca larga, mais alta de um lado
    X=x+.012; curva=1.55*X*X-.235+.10*X; meia=.078*np.clip(1-(X/.335)**2,0,1); dentro=np.maximum(np.abs(y-curva)-meia,np.abs(X)-.315)
    corpo=smax(corpo,-np.maximum(dentro,.10-z),.018)
    fx=np.abs((((X/.078)+.5)%1)-.5)*.078; plano=np.abs(z-(zf-.055-.55*X*X))-.030
    dente=np.maximum(np.maximum(dentro+.003,plano),-(.039-(.039-fx)-.0045)); dente=np.maximum(dente,.0040-np.abs(y-curva))
    fundo_b=np.maximum(dentro,np.abs(z-.12)-.03)
    # losango cravado na testa, a marca da forja
    los=np.maximum((np.abs(x)*1.25+np.abs(y-.315)-.062)*.7,np.abs(z-(zf-.045))-.05)
    corpo=corpo+.005*ruido(p*1.6,5)
    return junta((corpo,1),(aro,7),(raios,5),(r2,6),(palp,1),(olho,2),(dente,3),(fundo_b,4),(los,8))
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.-.47
def pinta(nome,sdf,N,F,luz,cores,ext):
    M=N*F; p,n,m,h,oc=marcha(sdf,M,ext)
    L=V(*luz); L/=np.linalg.norm(L); dif=np.clip(n@L,0,1); ceu=n[:,1]*.5+.5; beira=np.clip(1-np.abs(n[:,2]),0,1)
    c=np.zeros((len(p),3),np.float32); t=(dif*.80+ceu*.16+.12)*(.35+.65*oc)
    r=ruido(p*2.2,9)*.07
    for k,(esc,med,cla) in cores.items():
        q=m==k; u=np.clip(t+(r if k in(1,5,6) else 0),0,1)[q][:,None]; e,md,cl=[V(*bytes.fromhex(z))/255 for z in(esc,med,cla)]
        c[q]=np.where(u<.5,e+(md-e)*u*2,md+(cl-md)*(u*2-1))
    yield_=(p,m)
    # pupila
    if nome=='lua':
        a=-.32; X=(p[:,0]-.42)*np.cos(a)-(p[:,1]+.26)*np.sin(a); Y=(p[:,0]-.42)*np.sin(a)+(p[:,1]+.26)*np.cos(a)
        for ex in(-.20,.26):
            d=np.hypot(X-ex+.025,(Y-.155)); q=(m==2)&(d<.036); c[q]=V(.05,.02,.10); q=(m==2)&(np.hypot(X-ex+.036,Y-.166)<.010); c[q]=V(1,.95,1)
    else:
        for ex in(-.16,.16):
            d=np.hypot(p[:,0]-ex*.88,(p[:,1]-.070)); q=(m==2)&(d<.027); c[q]=V(.22,.06,.02)
    im=np.concatenate([c*h[:,None],h[:,None].astype(np.float32)],1).reshape(M,M,4)
    im=im.reshape(N,F,N,F,4).mean((1,3)); a=im[...,3:]; rgb=im[...,:3]/np.maximum(a,1e-3)
    yy,xx=np.mgrid[0:N,0:N]; b=BAY[yy%4,xx%4][...,None]; nv=22; rgb=np.clip(np.round(rgb*nv+b*.8)/nv,0,1)
    # sangra a cor para fora da borda: sem franja escura
    from PIL import ImageFilter
    al=(a>.5).astype(np.float32); bx=rgb*al; w=al.copy()
    for _ in range(6):
        s=sum(np.roll(np.roll(bx,i,0),j,1) for i in(-1,0,1) for j in(-1,0,1)); ws=sum(np.roll(np.roll(w,i,0),j,1) for i in(-1,0,1) for j in(-1,0,1))
        f=(w==0)&(ws>0); bx=np.where(f,s/np.maximum(ws,1),bx); w=np.where(f,1,w)
    o=np.concatenate([bx,a],-1); Image.fromarray((o*255+.5).astype(np.uint8),'RGBA').save(sys.argv[2])
N,F=int(sys.argv[3]),int(sys.argv[4])
if sys.argv[1]=='lua': pinta_=pinta('lua',lua,N,F,(.45,.75,.55),{1:('2a2148','8078a8','e6def6'),2:('9a80c8','e8dcff','ffffff'),3:('4a3f6e','b6aacb','f6f0ff'),4:('07030f','0d0618','140a22')},1.04)
else: pinta_=pinta('sol',sol,N,F,(-.40,.70,.62),{1:('9a4a12','f2b02c','fff0a0'),2:('e0c090','fff4d8','ffffff'),3:('c0a078','f8ecd0','fffdf4'),4:('2a0806','3c0d08','541208'),5:('b8480c','ff9a1c','ffd860'),6:('8e2c0a','e8641a','ffa23c'),7:('8a4a10','ffc53a','fff3b0'),8:('6a1030','d8305a','ff9ab0')},1.02)
