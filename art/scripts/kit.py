"""Gothic architecture kit, breakable props and dead trees. Every object becomes one named mesh in kit.glb / props.glb / trees.glb."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
W='root'
def lerp(a,b,t): return a+(b-a)*min(1,max(0,t))
def RZ(d): return Matrix.Rotation(math.radians(d),3,'Z')
def arch_pts(w,h0,n=10,k=1.0):
    """Pointed arch intrados from left springing to apex to right. k>=.5: radius/width (1 = equilateral)."""
    R=w*k; cx=-w/2+R; top=math.acos((R-w/2)/R); L=[(-w/2,0),(-w/2,h0*.5),(-w/2,h0)]
    for i in range(1,n+1): a=top*i/n; L.append((cx-R*math.cos(a),h0+R*math.sin(a)))
    L[-1]=(0,L[-1][1]); return L+[(-x,z) for x,z in reversed(L[:-1])]
def wall_open(P,wd,H,th,w,h0,k=1.0,z0=0,m='stone',cx=0):
    A=[(x+cx,z+z0) for x,z in arch_pts(w,h0,10,k)]; n=len(A); mid=n//2; hw=wd/2; vs=[];fs=[]
    for s,y in ((1,-th/2),(-1,th/2)):
        for side in (0,1):
            I=A[:mid+1] if side==0 else A[mid:][::-1]; X=-hw if side==0 else hw
            o=len(vs)
            for x,z in I: vs+=[(X,y,z),(x,y,z)]
            q=[(o+2*i,o+2*i+1,o+2*i+3,o+2*i+2) for i in range(len(I)-1)]
            fl=(s==1)==(side==0); fs+=[f if fl else f[::-1] for f in q]
        o=len(vs); az=A[mid][1]; vs+=[(-hw,y,az),(cx,y,az),(hw,y,az),(hw,y,H),(-hw,y,H)]; f=(o,o+1,o+2,o+3,o+4); fs.append(f if s==1 else f[::-1])
        if z0>0: o=len(vs); vs+=[(-hw,y,0),(hw,y,0),(hw,y,z0),(-hw,y,z0)]; f=(o,o+1,o+2,o+3); fs.append(f if s==1 else f[::-1])
    P.add(vs,fs,m,W,smooth=False)
    vs=[(x,y,z) for y in (-th/2,th/2) for x,z in A]; P.add(vs,[(i,i+n,i+n+1,i+1) for i in range(n-1)]+([(n-1,2*n-1,n,0)] if z0>0 else []),m,W,smooth=True)
    P.add([(-hw,-th/2,H),(hw,-th/2,H),(hw,th/2,H),(-hw,th/2,H)],[(0,1,2,3)],m,W,smooth=False)
    for X,o in ((-hw,1),(hw,-1)): P.add([(X,-th/2,0),(X,th/2,0),(X,th/2,H),(X,-th/2,H)],[(0,3,2,1) if o==1 else (0,1,2,3)],m,W,smooth=False)
def voussoirs(P,w,h0,k,y,depth,size,z0=0,m='stone_trim',cx=0,jit=.012,every=1):
    A=[V((x+cx,0,z+z0)) for x,z in arch_pts(w,h0,40,k)]; d=[0]
    for a,b in zip(A,A[1:]): d.append(d[-1]+(b-a).length)
    n=max(3,int(d[-1]/size[0]))
    for i in range(0,n,every):
        t=(i+.5)/n*d[-1]; j=next(q for q in range(1,len(d)) if d[q]>=t); u=(t-d[j-1])/(d[j]-d[j-1]); p=A[j-1].lerp(A[j],u); tg=(A[j]-A[j-1]).normalized(); out=V((-tg.z,0,tg.x)); M=Matrix((tg,V((0,1,0)),out)).transposed()
        if M.determinant()<0: M=Matrix((tg,V((0,1,0)),-out)).transposed()
        s=size[1]*(1.18 if i%2 else 1); q=p+out*(s/2-.03); box(P,(q.x,y,q.z),(d[-1]/n-.018,depth*random.uniform(.94,1.04),s),m,W,.03,M,jitter=jit)
def roll(P,w,h0,k,y,r,z0=0,off=0,m='stone_trim',cx=0):
    A=arch_pts(w+2*off,h0,12,k); tube(P,[(x+cx,y,z+z0) for x,z in A],r,m,W,8,wear=.35)
def course(P,wd,z,y,h,d,m='stone_trim',cx=0):
    s=1 if y>0 else -1; x0,x1=cx-wd/2,cx+wd/2; prof=[(0,0),(s*d*.55,0),(s*d,h*.45),(s*d,h*.7),(0,h*1.25)]
    vs=[(x,y+a,z+b) for x in (x0,x1) for a,b in prof]; n=len(prof); fs=[(i,i+n,i+n+1,i+1) for i in range(n-1)]; fs=[f if s<0 else f[::-1] for f in fs]; fs+=[tuple(range(n))[::-1 if s<0 else 1],tuple(range(n,2*n))[::1 if s<0 else -1]]; P.add(vs,fs,m,W,.3,smooth=False)
def buttress(P,x,y,H,w=1.1,d=1.3,m='stone'):
    s=1 if y>0 else -1
    for z0,z1,dd in ((0,H*.42,d),(H*.42,H*.72,d*.68),(H*.72,H*.88,d*.38)):
        box(P,(x,y+s*dd/2,(z0+z1)/2),(w,dd,z1-z0),m,W,.03); nd=d*.68 if z0==0 else d*.38 if z0<H*.5 else 0
        vs=[(x-w/2,y+s*(dd+.05),z1),(x+w/2,y+s*(dd+.05),z1),(x+w/2,y+s*nd,z1+.55),(x-w/2,y+s*nd,z1+.55),(x-w/2,y+s*nd,z1),(x+w/2,y+s*nd,z1)]; f=[(0,1,2,3),(0,3,4),(1,5,2),(0,4,5,1)]; P.add(vs,f if s<0 else [q[::-1] for q in f],'stone_trim',W,.3,smooth=False)
def blocks_wall(P,wd,H,th,top,bl=(.95,.52),m='stone',sel=lambda x,z:True,jit=.02,cx=0,y=0):
    z=0;r=0
    while z<H:
        x=-wd/2-(bl[0]/2 if r%2 else 0)
        while x<wd/2:
            L=bl[0]*random.uniform(.75,1.25); a,b=max(x,-wd/2),min(x+L,wd/2); c=(a+b)/2
            if b-a>.12 and z+bl[1]*.5<top(c) and sel(c,z+bl[1]/2): box(P,(c+cx,y,z+bl[1]/2),(b-a-.012,th*random.uniform(.95,1.05),bl[1]-.012),m,W,.035,jitter=jit)
            x+=L
        z+=bl[1]; r+=1
def pinnacle(P,x,y,z,s=1.0,m='stone_trim'):
    box(P,(x,y,z+.6*s),(.62*s,.62*s,1.2*s),m,W,.03); 
    for d in range(4):
        M=RZ(90*d); q=M@V((0,-.33*s,0)); vs=[M@V(v)+V((x,y,z+1.1*s)) for v in ((-.34*s,-.35*s,0),(.34*s,-.35*s,0),(0,-.35*s,.62*s),(0,0,.62*s))]; P.add(vs,[(0,1,2),(1,3,2),(0,2,3)],m,W,.4,smooth=False)
    loft(P,[ring((x,y,z+1.15*s+2.3*s*t),.30*s*(1-t)+.012,.30*s*(1-t)+.012,4,rot=math.pi/4) for t in np.linspace(0,1,5)],m,W,smooth=False,wear=.4)
    for i in range(4):
        t=.15+.2*i
        for d in range(4): q=RZ(45+90*d)@V((.31*s*(1-t)+.03,0,0)); dome(P,(x+q.x,y+q.y,z+1.15*s+2.3*s*t),.055*s*(1.2-t),(q.x,q.y,.05),m,W,.6,5,2)
    dome(P,(x,y,z+3.45*s),.10*s,(0,0,1),m,W,.6,6,3)

def k_wall_solid():
    P=Part(); box(P,(0,0,5),(8,1.2,10),'stone',W,0)
    for y in (-.6,.6): course(P,8,1.0,y,.22,.16); course(P,8,6.6,y,.24,.18); box(P,(0,y*1.12,.5),(8,.18,1.0),'stone',W,.03)
    for x in (-4,): buttress(P,x,-.6,9.4)
    course(P,8,9.6,-.6,.35,.30); course(P,8,9.6,.6,.35,.30); return P
def k_wall_window():
    P=Part(); wall_open(P,8,10,1.2,2.6,3.0,1.0,2.6)
    for y in (-.62,.62): voussoirs(P,2.6,3.0,1.0,y,.22,(.55,.42),2.6); course(P,8,1.0,y*.97,.22,.16); course(P,8,9.6,y*.97,.35,.30); box(P,(0,y*1.09,.5),(8,.18,1.0),'stone',W,.03); box(P,(0,y*1.05,2.52),(3.4,.35,.22),'stone_trim',W,.04)
    roll(P,2.6,3.0,1.0,-.42,.10,2.6,-.10); roll(P,2.6,3.0,1.0,.42,.10,2.6,-.10)
    # tracery: two lancets and an oculus, partly broken
    for cx in (-.62,.62): tube(P,[(x+cx,0,z+2.6) for x,z in arch_pts(1.12,2.55,7)],.075,'stone_trim',W,6,wear=.4)
    tube(P,[(0,0,2.6),(0,0,5.3)],.085,'stone_trim',W,6); tube(P,[(.52*math.cos(a),0,6.45+.52*math.sin(a)) for a in np.linspace(.6,math.tau-.3,16)],.07,'stone_trim',W,6,wear=.4)
    random.seed(8)
    for cx in (-.62,.62):
        for i in range(5):
            for j in range(9):
                x=cx-.46+.23*i; z=2.75+.33*j
                if random.random()<.42 and z<5.2: P.add([(x-.10,0.01,z-.14),(x+.10,-.01,z-.15),(x+.11,.0,z+.15),(x-.09*random.random(),0,z+.14)],[(0,1,2,3)],'glass',W,smooth=False)
        for j in range(8): tube(P,[(cx-.54,0,2.9+.33*j),(cx+.54,0,2.9+.33*j)],.012,'iron',W,4,wear=0)
    buttress(P,-4,-.6,9.4); return P
def k_wall_arch():
    P=Part(); wall_open(P,8,10,1.4,3.6,3.6,1.0)
    for y in (-.72,.72):
        voussoirs(P,3.6,3.6,1.0,y,.24,(.62,.52)); course(P,8,9.6,y*.97,.35,.30)
        for x in (-3.05,3.05): box(P,(x,y*1.07,.5),(1.9,.18,1.0),'stone',W,.03)
    for i,(y,o) in enumerate(((-.56,-.14),(-.38,-.24),(.56,-.14),(.38,-.24))): roll(P,3.6,3.6,1.0,y,.10,0,o)
    return P
def k_great_portal():
    """14 m front with a 5.6 m wide, 10 m tall doorway for the throne court."""
    P=Part(); wall_open(P,16,17,2.4,5.6,5.6,1.0); random.seed(2)
    for y in (-1.25,1.25):
        voussoirs(P,5.6,5.6,1.0,y,.34,(.8,.8)); voussoirs(P,7.6,5.6,.92,y*.99,.2,(.9,.38)); course(P,16,12.6,y*.96,.45,.42); course(P,16,16.5,y*.96,.5,.5)
    for y,o,r in ((-1.0,-.2,.15),(-.72,-.36,.13),(-.46,-.5,.12),(1.0,-.2,.15),(.72,-.36,.13)): roll(P,5.6,5.6,1.0,y,r,0,o)
    for i in range(9): # blind arcade above the door
        tube(P,[(x-6.4+1.6*i,-1.22,z+13.2) for x,z in arch_pts(1.2,1.4,6)],.08,'stone_trim',W,6)
    for x in (-8,8): buttress(P,x,-1.2,16,1.8,2.2); pinnacle(P,x,-1.4,16.2,1.5)
    for i in range(12): 
        if i in (4,5,8): continue
        box(P,(-7.4+i*1.35,0,17.6),(.85,1.6,1.3),'stone',W,.05,jitter=.02)
    return P
def k_wall_ruin(seed=1,H=9,cut=.55):
    random.seed(seed); P=Part(); ph=random.random()*6
    top=lambda x: H*(cut+.30*math.sin(x*.55+ph)+.12*math.sin(x*1.9+ph*2)+.08*math.sin(x*4.3)); solid=2.4
    box(P,(0,0,solid/2-.2),(8,1.12,solid),'stone',W,0); 
    for y in (-.58,.58): course(P,8,1.0,y,.22,.16); box(P,(0,y*1.1,.5),(8,.18,1.0),'stone',W,.03)
    z0=len(P.v); Q=Part(); blocks_wall(Q,8,H-solid+.2,1.1,lambda x:top(x)-solid+.2); Q.xform(Matrix.Translation((0,0,solid-.2))); P.join(Q)
    for i in range(16): s=random.uniform(.25,.7); box(P,(random.uniform(-4,4),random.choice((-1,1))*random.uniform(.8,2.6),s*.28),(s*1.3,s,s*.75),'stone',W,.05,Matrix.Rotation(random.random()*6,3,V((random.random(),random.random(),1)).normalized()),jitter=.04)
    return P
def k_wall_ruin_window():
    random.seed(12); P=Part(); A=arch_pts(2.4,3.2,16)
    def sel(x,z):
        if abs(x)>1.2 or z<2.2: return True
        z-=2.2; lim=max([q for (a,q) in A if abs(a)>=abs(x)-.05] or [0]); return z>lim and z>3.2 and False or z>lim
    blocks_wall(P,8,9,1.1,lambda x:9*(.92-.05*(x+4)*(1 if x>0 else .35)+.05*math.sin(x*3)),sel=lambda x,z:sel(x,z))
    for y in (-.58,.58): voussoirs(P,2.4,3.2,1.0,y,.2,(.5,.36),2.2); box(P,(0,y*1.1,.5),(8,.18,1.0),'stone',W,.03)
    return P
def column(H,broken=None,r=.62):
    P=Part(); random.seed(4); c=r*.62
    for z,rr,h in ((0,1.75,.42),(.42,1.5,.32),(.74,1.28,.16)): loft(P,[ring((0,0,z+q),r*rr*(1 if q<h*.75 else .93),r*rr*(1 if q<h*.75 else .93),8,rot=math.pi/8) for q in (0,h*.75,h)],'stone_trim',W,smooth=False,wear=.4)
    top=broken or H-1.5; n=14; zs=np.linspace(.9,top,n)
    def rg(z,k=1): 
        o=[]
        for i in range(48):
            a=i/48*math.tau; q=abs(math.cos(a*4)); rr=r*(.80+.26*q**.6)*k; o.append((rr*math.cos(a),rr*math.sin(a),z))
        return o
    R=[rg(z) for z in zs]
    if broken: R[-1]=[(x,y,z+.5*math.sin(x*4+1)+.35*math.cos(y*5)) for x,y,z in R[-1]]; R.append([(x*.5,y*.5,z-.15+.2*math.sin(x*9)) for x,y,z in R[-1]])
    loft(P,R,'stone_trim',W)
    for z in (top*.36,top*.70): loft(P,[rg(z-.10,1.10),rg(z-.05,1.18),rg(z+.05,1.18),rg(z+.10,1.10)],'stone_trim',W,cap=True,wear=.5)
    if not broken:
        z=H-1.5; loft(P,[rg(z,1.0),rg(z+.1,1.2),rg(z+.2,1.05),rg(z+.55,1.18),rg(z+.95,1.55)],'stone_trim',W,wear=.2)
        for i in range(16):   # capital leaves
            a=i/16*math.tau; d=V((math.cos(a),math.sin(a),0)); b=d*r*1.05+V((0,0,z+.25+.28*(i%2))); t=V((-d.y,d.x,0)); R=[[b+d*(.34*q**2)+V((0,0,.46*q-.16*q**4))+t*u*.13*math.sin(math.pi*min(1,q*.86+.14)) for u in (-1,0,1)] for q in np.linspace(0,1,6)]; sheet(P,R,.03,'stone_trim',W)
        box(P,(0,0,H-.4),(r*3.3,r*3.3,.32),'stone_trim',W,.05,RZ(0)); box(P,(0,0,H-.12),(r*3.7,r*3.7,.26),'stone_trim',W,.05)
    return P
def k_column(): return column(12)
def k_column_broken(): 
    P=column(12,5.2); random.seed(9)
    for i in range(9): s=random.uniform(.3,.8); a=random.random()*6; box(P,(math.cos(a)*random.uniform(1.2,2.8),math.sin(a)*random.uniform(1.2,2.8),s*.3),(s*1.2,s,s*.8),'stone_trim',W,.05,Matrix.Rotation(random.random()*6,3,'X'),jitter=.05)
    return P
def k_arch_rib():
    """Transverse nave arch, 10 m span, springs at 0."""
    P=Part(); voussoirs(P,9.0,.0,.72,0,1.0,(1.0,.75),jit=.02)
    for y in (-.32,.32): tube(P,[(x,y,z+.02) for x,z in arch_pts(8.8,0,16,.72)],.17,'stone_trim',W,7)
    return P
def k_arch_rib_broken():
    P=Part(); random.seed(3); A=arch_pts(9.0,0,40,.72)[:26]
    Q=Part(); voussoirs(Q,9.0,.0,.72,0,1.0,(1.0,.75),jit=.03)
    keep=Part()
    # keep blocks left of the break
    cnt=0
    comps=[]; per=24
    for f,m,sm in zip(Q.f,Q.fm,Q.sm):
        if max(Q.v[i].x for i in f)<.6: P.f.append(f); P.fm.append(m); P.sm.append(sm)
    P.v=Q.v; P.w=Q.w; P.wear=Q.wear; P.rnd=Q.rnd
    for y in (-.32,.32): tube(P,[(x,y,z+.02) for x,z in arch_pts(8.8,0,16,.72)][:15],.17,'stone_trim',W,7)
    return P
def k_fly_buttress():
    P=Part(); n=14
    for i in range(n):
        t=(i+.5)/n; a=t*math.radians(68); c=V((7.4*math.sin(a),0,-7.4*(1-math.cos(a)))); box(P,(c.x,0,c.z-.25),(.72,.9,.9),'stone_trim',W,.04,Matrix.Rotation(a,3,'Y'),jitter=.015)
    box(P,(3.6,0,-.5),(7.6,.72,.5),'stone',W,.05,Matrix.Rotation(math.radians(26),3,'Y'))
    box(P,(8.0,0,-7.5),(1.8,1.5,10),'stone',W,.05); course(P,1.9,-2.7,-.75,.2,.15,cx=8.0); course(P,1.9,-2.7,.75,.2,.15,cx=8.0); pinnacle(P,8.0,0,-2.4,1.35); return P
def k_battlement():
    P=Part(); box(P,(0,0,.25),(8,2.6,.5),'stone_trim',W,.03)
    for i in range(10): box(P,(-3.6+.8*i,-1.35,-.30),(.34,.55,.7),'stone_trim',W,.06); box(P,(-3.6+.8*i,-1.22,-.75),(.30,.34,.4),'stone_trim',W,.06)
    box(P,(0,-1.45,.80),(8,.55,1.1),'stone',W,.02)
    for i in range(5): box(P,(-3.2+1.6*i,-1.45,1.95),(.95,.55,1.2),'stone',W,.05,jitter=.015); box(P,(-3.2+1.6*i,-1.45,2.62),(1.1,.72,.18),'stone_trim',W,.05)
    return P
def tower(H=30,r=5.2,roof=True,ruin=False):
    P=Part(); n=24; random.seed(6)
    prof=[(0,1.14),(2.4,1.06),(2.7,1.0),(H*.5,.985),(H-3.2,.97)]; loft(P,[ring((0,0,z),r*k,r*k,n) for z,k in prof],'stone',W,cap=False)
    for z in (2.5,H*.36,H*.66): loft(P,[ring((0,0,z+d),r*k,r*k,n) for d,k in ((-.15,1.0),(0,1.055),(.18,1.055),(.35,.99))],'stone_trim',W,cap=False,wear=.4)
    if ruin:
        for i in range(n*2):
            a=i/(n*2)*math.tau; hh=2.6+2.2*math.sin(a*1.0+1)+.9*math.sin(a*3+2)
            for j in range(int(max(0,hh)/.55)): box(P,(math.cos(a)*r*.93,math.sin(a)*r*.93,H-3.2+j*.55+.27),(.62,r*math.tau/(n*2)-.02,.54),'stone',W,.04,RZ(math.degrees(a)),jitter=.03)
    else:
        for i in range(n): 
            a=(i+.5)/n*math.tau
            for d,s in ((.0,.55),(-.45,.40)): box(P,(math.cos(a)*(r*.97+.28+d*.3),math.sin(a)*(r*.97+.28+d*.3),H-3.3+d),(.75,.42,s),'stone_trim',W,.06,RZ(math.degrees(a)))
        loft(P,[ring((0,0,z),q,q,n) for z,q in ((H-3.0,r*1.16),(H-1.4,r*1.16))],'stone',W,cap=False); loft(P,[ring((0,0,z),q,q,n) for z,q in ((H-2.98,r*1.18),(H-2.7,r*1.18),(H-2.69,r*1.05),(H-2.69,.1))],'stone_trim',W,cap=False)
        for i in range(12): a=i/12*math.tau; box(P,(math.cos(a)*r*1.13,math.sin(a)*r*1.13,H-.8),(.6,1.55,1.3),'stone',W,.05,RZ(math.degrees(a)))
    for k in range(4):
        for z in (H*.24,H*.52,H*.78):
            a=k*math.pi/2+z*.3; d=V((math.cos(a),math.sin(a),0)); c=d*(r*.99); box(P,(c.x,c.y,z),(.24,.42,2.2),'dark',W,0,RZ(math.degrees(a))); 
            for s in (-1,1): q=c+V((-d.y,d.x,0))*s*.36; box(P,(q.x,q.y,z),(.34,.26,2.5),'stone_trim',W,.05,RZ(math.degrees(a)))
            box(P,(c.x,c.y,z+1.3),(.36,1.0,.3),'stone_trim',W,.05,RZ(math.degrees(a)))
    if roof and not ruin:
        loft(P,[ring((0,0,H-1.2+z),q,q,n) for z,q in ((0,r*.98),(1.2,r*.86),(6,r*.52),(13,r*.12),(15,.05))],'roof',W,cap=False); tube(P,[(0,0,H+13),(0,0,H+17)],.09,'iron',W,5)
        P.add([(.1,0,H+16.6),(2.0,.1,H+16.3),(1.7,.1,H+15.9),(2.2,.1,H+15.5),(.1,0,H+15.4)],[(0,1,2,3,4)],'cloth',W)
    return P
def k_tower(): return tower()
def k_tower_ruin(): return tower(20,4.6,False,True)
def k_spire():
    P=Part(); random.seed(2); box(P,(0,0,14),(7,7,28),'stone',W,0)
    for sx in (-1,1):
        for sy in (-1,1): box(P,(sx*3.5,sy*3.5,14.5),(1.5,1.5,29),'stone',W,.05); pinnacle(P,sx*3.5,sy*3.5,29,1.6)
    for z in (9,18,27.6):
        for y in (-3.5,3.5): course(P,8,z,y,.4,.35)
        for d in (0,1): Q=Part(); course(Q,8,z,-3.5,.4,.35); Q.xform(Matrix.Rotation(math.pi/2+d*math.pi,4,'Z')); P.join(Q)
    for d in range(4):
        Q=Part()
        for cx in (-1.2,1.2): voussoirs(Q,1.5,5.0,1.0,-3.56,.25,(.7,.35),19.5,cx=cx); 
        for cx in (-1.2,1.2): A=[(x+cx,-3.53,z+19.5) for x,z in arch_pts(1.5,5.0,8)]; Q.add(A,[tuple(range(len(A)))],'dark',W)
        Q.xform(Matrix.Rotation(math.pi/2*d,4,'Z')); P.join(Q)
    loft(P,[ring((0,0,28+z),q,q,8,rot=math.pi/8) for z,q in ((0,3.6),(1,3.3),(20,.35),(23,.06))],'roof',W,cap=False,smooth=False)
    for i in range(8):
        a=math.pi/8+i*math.pi/4; tube(P,[(math.cos(a)*lerp(3.4,.2,t),math.sin(a)*lerp(3.4,.2,t),29+21.5*t) for t in (0,.5,1)],.16,'stone_trim',W,5)
        for j in range(9): t=.08+j*.1; q=lerp(3.4,.2,t)+.15; dome(P,(math.cos(a)*q,math.sin(a)*q,29+21.5*t),.26*(1.1-t),(math.cos(a),math.sin(a),.4),'stone_trim',W,.6,5,2)
    return P
def k_stairs():
    P=Part(); n=12; random.seed(1)
    for i in range(n): 
        k=3; 
        for j in range(k): w=6/k; box(P,(-3+w*(j+.5),i*.42+.36,(i+1)*.25-.14),(w-.02,.74,.28),'stone_trim',W,.03,jitter=.012)
    vs=[(-3,.0,0),(3,.0,0),(3,5.04,3),(-3,5.04,3),(3,5.04,0),(-3,5.04,0)]; P.add(vs,[(0,1,2,3),(1,4,2),(0,3,5),(4,5,3,2)],'stone',W,smooth=False)
    for s in (-1,1):
        Q=[(s*3.3,-.1,.0),(s*3.3,5.1,3.0)]
        for i in range(6): t=(i+.5)/6; box(P,(s*3.3,5.04*t,3*t+.25),(.6,.9,1.35),'stone',W,.05,Matrix.Rotation(math.atan2(3,5.04)*0,3,'X'),jitter=.01)
    return P
def k_throne():
    """A throne for a five-metre king, back split and leaning."""
    random.seed(7); P=Part()
    for i,(w,d,h) in enumerate(((8.4,6.4,.45),(7,5.2,.45),(5.6,4.2,.45))): 
        n=6
        for j in range(n): box(P,(-w/2+w/n*(j+.5),0,.45*i+.22),(w/n-.02,d,h),'stone_trim',W,.05,jitter=.02)
    z=1.35; box(P,(0,.1,z+.75),(2.9,2.6,1.5),'stone_trim',W,.08); box(P,(0,-.1,z+1.58),(3.0,2.7,.2),'stone_trim',W,.05)
    for s in (-1,1):
        box(P,(s*1.75,.0,z+1.35),(.6,2.9,2.7),'stone_trim',W,.09); box(P,(s*1.75,-.15,z+2.75),(.78,3.1,.26),'stone_trim',W,.07); dome(P,(s*1.75,-1.62,z+2.62),.40,(0,-1,.1),'stone_trim',W,.5,10,4)
        box(P,(s*1.80,1.45,z+3.6),(.62,.75,7.2),'stone_trim',W,.07); pinnacle(P,s*1.80,1.45,z+(7.2 if s<0 else 5.6),1.15)
        for k in range(4): tube(P,[(s*(1.52-.02*k),1.05,z+1.8+k*.0),(s*(1.52),1.05,z+6.4)],.05,'gold',W,5) if k==0 else None
    A=arch_pts(3.0,4.6,12,.9); vs=[(x,1.35,z+1.6+q) for x,q in A]; 
    for i in range(6):
        for j in range(5):
            x=-1.25+.5*j+.25*0; q=z+2.0+.85*i
            if (i,j) in ((5,0),(5,1),(5,4),(4,0)): continue
            box(P,(x+.0,1.45,q),(.49,.5,.84),'stone_trim',W,.04,jitter=.02)
    tube(P,[(x*.93,1.12,z+1.5+q*.95) for x,q in A][:19],.13,'gold',W,7,wear=.4)
    for i in range(14): s=random.uniform(.3,.9); a=random.uniform(.2,2.9); r=random.uniform(3.2,5.5); box(P,(math.cos(a)*r,1.0+math.sin(a)*r*.7,s*.3),(s*1.3,s,s*.8),'stone_trim',W,.05,Matrix.Rotation(random.random()*6,3,'Y'),jitter=.05)
    return P
def k_pedestal():
    P=Part()
    for z,w,h in ((0,3.2,.5),(.5,2.7,.35),(.85,2.2,2.2),(3.05,2.5,.25),(3.3,2.8,.35)): box(P,(0,0,z+h/2),(w,w,h),'stone_trim',W,.06,jitter=.01)
    for d in range(4): Q=Part(); tube(Q,[(x,-1.12,z+1.15) for x,z in arch_pts(1.3,.7,7)],.06,'stone_trim',W,6); Q.xform(Matrix.Rotation(math.pi/2*d,4,'Z')); P.join(Q)
    return P
def k_brazier():
    P=Part(); prof=[(.10,.86),(.30,.90),(.46,1.04),(.54,1.22),(.56,1.30),(.52,1.30),(.44,1.10),(.02,1.05)]; loft(P,[ring((0,0,z),r,r,18) for r,z in prof],'iron',W,cap=False)
    for z in (1.12,1.29): tube(P,ring((0,0,z),.55 if z>1.2 else .50,.55 if z>1.2 else .50,20),.022,'iron',W,5,closed=True)
    for i in range(3):
        a=i*math.tau/3; d=V((math.cos(a),math.sin(a),0)); tube(P,[d*.46+V((0,0,1.10)),d*.30+V((0,0,.72)),d*.26+V((0,0,.42)),d*.52+V((0,0,.08)),d*.62+V((0,0,.03))],.026,'iron',W,6)
        for j in range(3): b=a+j*math.tau/9; e=V((math.cos(b),math.sin(b),0)); loft(P,[ring(e*.56+V((0,0,1.28+.18*q)),.03*(1-q)+.002,.03*(1-q)+.002,4) for q in (0,.5,1)],'iron',W,smooth=False)
    tube(P,ring((0,0,.45),.27,.27,14),.018,'iron',W,5,closed=True); random.seed(1)
    for i in range(34): a=random.random()*6.28; r=.42*math.sqrt(random.random()); s=random.uniform(.05,.12); box(P,(math.cos(a)*r,math.sin(a)*r,1.17+random.random()*.09),(s*1.4,s,s),'ember' if i%2 else 'dark',W,.015,Matrix.Rotation(random.random()*6,3,'X'))
    return P
def k_sarcophagus():
    P=Part(); box(P,(0,0,.12),(1.35,2.7,.24),'stone_trim',W,.03); box(P,(0,0,.55),(1.05,2.35,.7),'stone_trim',W,.02); 
    for s in (-1,1):
        for i in range(4): tube(P,[(s*.535,x-.84+.56*i,z+.27) for x,z in arch_pts(.4,.24,5)],.025,'stone_trim',W,5)
    return P
def k_sarc_lid():
    P=Part(); box(P,(0,0,.08),(1.22,2.55,.16),'stone_trim',W,.03); loft(P,[ring((0,y,.18),w,h,12) for y,w,h in ((-1.0,.10,.08),(-.8,.17,.13),(-.3,.26,.17),(.1,.28,.18),(.5,.27,.17),(.62,.12,.10),(.68,.12,.13),(.85,.13,.15),(.96,.06,.07))],'stone_trim',W,wear=.3)
    tube(P,[(0,-.85,.36),(0,.35,.36)],.03,'stone_trim',W,5); tube(P,[(-.16,.15,.36),(.16,.15,.36)],.025,'stone_trim',W,5); return P
def grave(i):
    P=Part(); random.seed(i); 
    if i==0: A=arch_pts(.72,.75,6,.8); loft(P,[[(x,y,z) for x,z in A] for y in (-.08,.08)],'stone_trim',W,smooth=False,wear=.3)
    elif i==1: box(P,(0,0,.62),(.20,.17,1.25),'stone_trim',W,.03); box(P,(0,0,.86),(.72,.16,.20),'stone_trim',W,.03); tube(P,[(.27*math.cos(a),0,.86+.27*math.sin(a)) for a in np.linspace(0,math.tau,17)[:-1]],.045,'stone_trim',W,6,closed=True)
    elif i==2: box(P,(0,0,.42),(.62,.15,.84),'stone_trim',W,.05,jitter=.02)
    else: box(P,(0,0,.18),(.8,.8,.36),'stone_trim',W,.04); loft(P,[ring((0,0,.36+1.5*t),.25-.10*t,.25-.10*t,4,rot=math.pi/4) for t in (0,.5,1)],'stone_trim',W,smooth=False); dome(P,(0,0,1.84),.16,(0,0,1),'stone_trim',W)
    if i!=3: box(P,(0,0,.04),(.95,.42,.14),'stone_trim',W,.04)
    noise_disp(P,.02,3,i); return P
def house(ruin,seed):
    """Timber-framed cottage, 7 x 5.5 m. Stone footing, plaster panels, sagging roof."""
    random.seed(seed); P=Part(); w,d,h=7.0,5.4,2.9
    def beam(a,b,s=.2): a,b=V(a),V(b); c=(a+b)/2; q=(b-a); M=q.to_track_quat('Z','Y').to_matrix(); box(P,c,(s,s,q.length+s*.6),'wood',W,.02,M,jitter=.008)
    door=(-.6,.6)
    for y in (-d/2,d/2):
        for x0,x1 in (((-w/2,-2.2),(-1.1,w/2)) if y<0 else ((-w/2,w/2),)): box(P,((x0+x1)/2,y,.45),(x1-x0,.5,.95),'stone',W,.04)
    for x in (-w/2,w/2): box(P,(x,0,.45),(.5,d,.95),'stone',W,.04)
    def panel(p0,p1,z0,z1,skip=0):
        p0,p1=V(p0),V(p1); 
        if random.random()<skip: return
        c=(p0+p1)/2; L=(p1-p0).length; a=math.degrees(math.atan2((p1-p0).y,(p1-p0).x)); box(P,(c.x,c.y,(z0+z1)/2),(L,.13,z1-z0),'plaster',W,.01,RZ(a))
    sk=.45 if ruin else .06
    fr=[]; xs=np.linspace(-w/2,w/2,6)
    for y in (-d/2,d/2):
        for i,x in enumerate(xs):
            beam((x,y,.9),(x,y,h if not(ruin and random.random()<.2) else random.uniform(1.6,2.6)),.2)
            if i<5:
                if y<0 and i==1: continue
                if y<0 and i==3 or y>0 and i==1: beam((x,y,1.7),(xs[i+1],y,1.7),.13); panel((x,y),(xs[i+1],y),.9,1.7,sk); panel((x,y),(xs[i+1],y),2.6,h,sk); box(P,((x+xs[i+1])/2,y,2.15),(w/5-.2,.05,.9),'dark',W,0); continue
                panel((x,y),(xs[i+1],y),.9,h,sk)
                if random.random()<.6: beam((x,y*1.012,1.0),(xs[i+1],y*1.012,h-.1),.13)
        beam((-w/2,y,h),(w/2,y,h),.22)
    for x in (-w/2,w/2):
        ys=np.linspace(-d/2,d/2,4)
        for i,y in enumerate(ys):
            beam((x,y,.9),(x,y,h),.2)
            if i<3: panel((x,y),(x,ys[i+1]),.9,h,sk); 
        beam((x,-d/2,h),(x,d/2,h),.22); rh=2.9
        if not ruin or x<0:
            beam((x,-d/2-.4,h-.1),(x,0,h+rh),.2); beam((x,d/2+.4,h-.1),(x,0,h+rh),.2); beam((x,0,h),(x,0,h+rh),.18)
            vs=[(x,-d/2,h),(x,d/2,h),(x,0,h+rh-.15)]; P.add(vs,[(0,1,2)],'plaster',W,smooth=False)
    rh=2.9
    for i in range(9):
        x=lerp(-w/2-.4,w/2+.4,i/8); 
        if ruin and i>4 and random.random()<.75: continue
        for s in (-1,1): beam((x,s*(d/2+.5),h-.2),(x,0,h+rh),.13)
    n=10
    for s in (-1,1):
        for i in range(n):
            if ruin and (i>n*.45 and random.random()<.85 or random.random()<.12): continue
            x0,x1=lerp(-w/2-.5,w/2+.5,i/n),lerp(-w/2-.5,w/2+.5,(i+1)/n); R=[]
            for t in np.linspace(0,1,5): sag=-.16*math.sin((x0+x1)/2/w*3+1.5)*math.sin(t*math.pi); zz=lerp(h-.32,h+rh+.08,t)+sag; yy=s*lerp(d/2+.62,0,t); R.append([(x0,yy,zz),(x1+.02,yy,zz)] if s>0 else [(x1+.02,yy,zz),(x0,yy,zz)])
            sheet(P,np.asarray(R)[:, ::-1] if True else R,.10,'roof',W)
    if not ruin: beam((-w/2-.5,0,h+rh+.1),(w/2+.5,0,h+rh+.1),.2)
    box(P,(w/2-.2,1.2,2.9),(1.1,1.2,5.8 if not ruin else 4.4),'stone',W,.05); box(P,(w/2-.2,1.2,5.9 if not ruin else 5.2),(1.3,1.4,.25),'stone_trim',W,.05) if not ruin else None
    if ruin:
        for i in range(12): beam((random.uniform(-2,3.4),random.uniform(-2,2),.12+random.random()*.3),(random.uniform(-2,3.4),random.uniform(-2,2),.12+random.random()*1.1),.13)
    box(P,(0,0,.03),(w,d,.1),'wood',W,0); return P
def k_house_a(): return house(False,3)
def k_house_ruin(): return house(True,5)
def k_bridge():
    """10 m bridge bay, deck at z=0, 6 m wide."""
    random.seed(4); P=Part(); A=[(x,z-10.2) for x,z in arch_pts(7.4,2.6,12,.72)]; n=len(A); mid=n//2
    for s,y in ((1,-3),(-1,3)):
        for side in (0,1):
            I=A[:mid+1] if side==0 else A[mid:][::-1]; X=-5 if side==0 else 5; vs=[];
            for x,z in I: vs+=[(X,y,z),(x,y,z)]
            q=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(I)-1)]; P.add(vs,[f if (s==1)==(side==0) else f[::-1] for f in q],'stone',W,smooth=False)
        az=A[mid][1]; f=[(0,1,2,3)] if s==1 else [(3,2,1,0)]; P.add([(-5,y,az),(5,y,az),(5,y,-.2),(-5,y,-.2)],f,'stone',W,smooth=False)
        Q=Part(); voussoirs(Q,7.4,2.6,.72,y*1.02,.3,(.7,.7),-10.2); P.join(Q)
    P.add([(x,y,z) for y in (-3,3) for x,z in A],[(i,i+n,i+n+1,i+1) for i in range(n-1)],'stone',W)
    for x in (-4.35,4.35):
        for y in (-3,3): s=1 if y>0 else -1; loft(P,[[(x-.65,y,z),(x+.65,y,z),(x+.65*k,y+s*1.3*k,z),(x,y+s*2.0*k,z),(x-.65*k,y+s*1.3*k,z)][::s] for z,k in ((-16,1),(-3.2,1),(-2.2,.05))],'stone',W,smooth=False)
        box(P,(x,0,-13),(1.3,6,6),'stone',W,.03)
    box(P,(0,0,-.13),(10,6.4,.26),'stone_trim',W,.0)
    for y in (-3.05,3.05):
        for i in range(8):
            if random.random()<.10: continue
            box(P,(-4.4+1.25*i,y,.52),(1.2,.5,1.05),'stone',W,.05,jitter=.02); box(P,(-4.4+1.25*i,y,1.1),(1.24,.64,.18),'stone_trim',W,.05,jitter=.01)
    return P
def k_great_door():
    """One leaf, hinged at x=0, 2.8 wide, arched to the centre; opens the throne court."""
    P=Part(); A=arch_pts(5.6,5.6,14); half=[(x+2.8,z) for x,z in A[:len(A)//2+1]]; n=7; random.seed(3)
    lim=lambda x: np.interp(x,[p[0] for p in half[2:]],[p[1] for p in half[2:]])
    for i in range(n):
        x0,x1=2.8*i/n,2.8*(i+1)/n; z1=min(lim(x0+.02),lim(x1)); z1b=lim(x1); vs=[]
        for y in (-.11,.11): vs+=[(x0+.012,y,.03),(x1-.012,y,.03),(x1-.012,y,z1b-.04),(x0+.012,y,lim(x0+.012)-.04)]
        P.add(vs,[(0,1,2,3),(7,6,5,4),(0,3,7,4),(1,5,6,2),(3,2,6,7),(0,4,5,1)],'wood',W,.3,smooth=False)
    for z in (.9,3.0,5.1):
        for y in (-.14,.14):
            box(P,(1.35,y,z),(2.7,.05,.34),'iron',W,.012)
            for i in range(9): dome(P,(.15+.30*i,y*1.15,z),.055,(0,1 if y>0 else -1,0),'iron',W,.7,6,2)
    for z in (1.95,4.05): 
        for i in range(4):
            for y in (-.12,.12): loft(P,[[V((.5+.6*i,y,z))+V((a*q,(.10*(1-q))*(1 if y>0 else -1),b*q)) for a,b in (((.09,0),(0,.09),(-.09,0),(0,-.09)) if y<0 else ((.09,0),(0,-.09),(-.09,0),(0,.09)))] for q in (1,.5,.02)],'iron',W,smooth=False,wear=.6)
    for y in (-.2,.2): tube(P,[(2.35+.20*math.sin(a),y,2.35-.20*math.cos(a)) for a in np.linspace(0,math.tau,17)[:-1]],.032,'iron',W,6,closed=True); dome(P,(2.35,y*.75,2.58),.08,(0,y,0),'iron',W)
    tube(P,[(x-.02,-.13,z) for x,z in half],.05,'iron',W,5); tube(P,[(x-.02,.13,z) for x,z in half],.05,'iron',W,5); return P
def k_portcullis():
    P=Part()
    for i in range(8): x=-1.75+.5*i; tube(P,[(x,0,.18),(x,0,6.6)],.045,'iron',W,6); loft(P,[ring((x,0,.2-.26*q),.06*(1-q)+.003,.06*(1-q)+.003,4) for q in (0,.5,1)],'iron',W,smooth=False)
    for i in range(12): tube(P,[(-1.85,0,.5+.52*i),(1.85,0,.5+.52*i)],.036,'iron',W,5)
    return P
def k_lever():
    P=Part(); box(P,(0,0,.22),(.5,.7,.44),'stone_trim',W,.05); box(P,(0,0,.46),(.12,.5,.05),'iron',W,.01); return P
def k_lever_arm():
    P=Part(); tube(P,[(0,0,0),(0,0,.95)],.028,'iron',W,6); dome(P,(0,0,.97),.06,(0,0,1),'iron',W); return P
def k_shrine():
    """Sanctuary: cracked dais, ring of standing stones, ember bowl; a statue is placed on it in the engine."""
    random.seed(11); P=Part()
    for i in range(16): a=i/16*math.tau; box(P,(math.cos(a)*1.75,math.sin(a)*1.75,.09),(.9,.66,.2),'stone_trim',W,.03,RZ(math.degrees(a)),jitter=.015)
    for i in range(9): a=i/9*math.tau+.2; box(P,(math.cos(a)*1.0,math.sin(a)*1.0,.16),(.75,.66,.24),'stone_trim',W,.03,RZ(math.degrees(a)),jitter=.012)
    loft(P,[ring((0,0,z),r,r,14) for r,z in ((.5,.05),(.42,.30),(.20,.42),(.17,.72),(.30,.84),(.52,.98),(.55,1.06),(.47,1.06),(.30,.94),(.02,.90))],'stone_trim',W,wear=.3)
    for i in range(22): a=random.random()*6.28; r=.36*math.sqrt(random.random()); s=random.uniform(.05,.10); box(P,(math.cos(a)*r,math.sin(a)*r,.99+random.random()*.05),(s*1.4,s,s),'ember' if i%2 else 'dark',W,.012,Matrix.Rotation(random.random()*6,3,'X'))
    return P
def k_rubble(seed=0,n=26,R=2.6):
    random.seed(20+seed); P=Part()
    for i in range(n): r=R*random.random()**.7; a=random.random()*6.28; s=random.uniform(.25,1.0)*(1.15-r/R*.7); box(P,(math.cos(a)*r,math.sin(a)*r,s*.28+max(0,(1-r/R))*.65*random.random()),(s*1.35,s,s*.75),'stone' if i%3 else 'stone_trim',W,.05,Matrix.Rotation(random.random()*6,3,V((random.random(),random.random(),.6)).normalized()),jitter=.05)
    return P
def k_gargoyle_head(): return None
def k_banner_pole():
    P=Part(); tube(P,[(-.95,0,0),(.95,0,0)],.035,'iron',W,6); 
    for s in (-1,1): dome(P,(s*.95,0,0),.065,(s,0,0),'gold',W)
    for x in (-.6,.6): tube(P,[(x,0,.0),(x*.4,.0,.45)],.012,'iron',W,4)
    return P
def k_fence():
    P=Part(); random.seed(3)
    for i in range(3): box(P,(-2+2*i,0,.6),(.15,.15,1.3),'wood',W,.02,Matrix.Rotation(random.uniform(-.12,.12),3,'X'),jitter=.015)
    for z in (.5,.95): box(P,(0,.08,z),(4.2,.05,.15),'wood',W,.015,Matrix.Rotation(random.uniform(-.05,.05),3,'Y'),jitter=.015)
    return P
def k_cart():
    P=Part(); 
    for i in range(7): box(P,(-.66+.22*i,0,.85),(.21,2.6,.05),'wood',W,.01,jitter=.006)
    for s in (-1,1):
        for z in (1.0,1.22): box(P,(s*.78,0,z),(.05,2.6,.18),'wood',W,.01,jitter=.006)
        c=V((s*.98,.3,.62)); tube(P,[c+V((0,.62*math.cos(a),.62*math.sin(a))) for a in np.linspace(0,math.tau,23)[:-1]],.055,'wood',W,5,closed=True); dome(P,c,.12,(s,0,0),'iron',W)
        for i in range(8): a=i*math.pi/4; tube(P,[c,c+V((0,.6*math.cos(a),.6*math.sin(a)))],.028,'wood',W,4)
        tube(P,[(s*.5,-1.2,.85),(s*.42,-3.2,.45)],.05,'wood',W,5)
    tube(P,[(-1,.3,.62),(1,.3,.62)],.05,'iron',W,5); return P
def k_well():
    P=Part(); random.seed(2)
    for j in range(3):
        for i in range(12): a=(i+.5*(j%2))/12*math.tau; box(P,(math.cos(a)*.95,math.sin(a)*.95,.16+.3*j),(.34,.50,.29),'stone',W,.04,RZ(math.degrees(a)),jitter=.015)
    for s in (-1,1): box(P,(s*1.0,0,1.5),(.16,.16,2.4),'wood',W,.02)
    tube(P,[(-1.1,0,2.2),(1.1,0,2.2)],.07,'wood',W,7); tube(P,[(0,0,2.2),(0,0,.9)],.015,'leather',W,4)
    for s in (-1,1): sheet(P,[[(-1.4,s*.95,2.45),(1.4,s*.95,2.45)][::-s],[(-1.4,0,3.1),(1.4,0,3.1)][::-s]],.07,'roof',W)
    P.add(ring((0,0,.1),.8,.8,14),[tuple(range(14))],'dark',W); return P

# ------------------------------------------------------------------ breakables: intact mesh plus physical pieces
def staves():
    out=[]; n=14; prof=lambda z:.30+.085*(1-(z/.45)**2)
    for i in range(n):
        P=Part(); a0,a1=i/n*math.tau,(i+1)/n*math.tau-.01; R=[]
        for z in np.linspace(-.46,.46,6):
            r=prof(z); R.append([(math.cos(a0)*r,math.sin(a0)*r,z),(math.cos(a1)*r,math.sin(a1)*r,z),(math.cos(a1)*(r-.028),math.sin(a1)*(r-.028),z),(math.cos(a0)*(r-.028),math.sin(a0)*(r-.028),z)])
        loft(P,R,'wood',W,smooth=False,wear=.3); out.append(P)
    for z in (-.33,-.12,.12,.33): P=Part(); r=prof(z)+.004; loft(P,[ring((0,0,z+d),r,r,20) for d in (-.025,.025)],'iron',W,cap=False,wear=.6); out.append(P)
    for z in (-.42,.42): P=Part(); loft(P,[ring((0,0,z+d),prof(z)-.03,prof(z)-.03,16) for d in (-.012,.012)],'wood',W,smooth=False); out.append(P)
    return out
def crate():
    out=[]; s=.45
    for ax in range(3):
        for sd in (-1,1):
            for i in range(4):
                P=Part(); c=[0,0,0]; d=[0,0,0]; c[ax]=sd*(s-.015*(1 if ax else 1)); d[ax]=.03; u,v=(ax+1)%3,(ax+2)%3; d[u]=s*2-.02; d[v]=s*.5-.012; c[v]=-s+s*.5*(i+.5); box(P,c,d,'wood',W,.006,jitter=.004); out.append(P)
    for sx in (-1,1):
        for sy in (-1,1): P=Part(); box(P,(sx*(s-.0),sy*(s-.0),0),(.09,.09,s*2+.03),'wood',W,.01); out.append(P)
    return out
def pot():
    prof=[(.09,0),(.16,.05),(.205,.16),(.20,.28),(.13,.40),(.09,.45),(.12,.50)]; n=16; out=[]; random.seed(4)
    seeds=[(random.random()*math.tau,random.random()*.5) for _ in range(9)]; cells={i:[] for i in range(9)}
    zr=[(np.interp(t,np.linspace(0,1,7),[p[0] for p in prof]),np.interp(t,np.linspace(0,1,7),[p[1] for p in prof])) for t in np.linspace(0,1,12)]
    for r in range(11):
        for c in range(n):
            a=(c+.5)/n*math.tau; z=(zr[r][1]+zr[r+1][1])/2; k=min(range(9),key=lambda i:min(abs(a-seeds[i][0]),math.tau-abs(a-seeds[i][0]))**2*.03+(z-seeds[i][1])**2); cells[k].append((r,c))
    for k,L in cells.items():
        if not L: continue
        P=Part()
        for r,c in L:
            q=[]
            for rr,cc in ((r,c),(r,c+1),(r+1,c+1),(r+1,c)): a=cc/n*math.tau; q.append((math.cos(a),math.sin(a),zr[rr]))
            vs=[(x*z[0],y*z[0],z[1]) for x,y,z in q]+[(x*(z[0]-.012),y*(z[0]-.012),z[1]) for x,y,z in q]; P.add(vs,[(0,1,2,3),(7,6,5,4),(0,4,5,1),(2,6,7,3),(1,5,6,2),(3,7,4,0)],'clay',W,.2,smooth=True)
        out.append(P)
    return out
def pillar_whole(): return column(9,None,.78)
def fracture(ob,seeds,jit,name):
    """Voronoi fracture by repeated bisection; returns closed pieces."""
    out=[]
    for i,s in enumerate(seeds):
        bm=bmesh.new(); bm.from_mesh(ob.data)
        for j,t in enumerate(seeds):
            if i==j or (V(t)-V(s)).length>4.0: continue
            m=(V(s)+V(t))/2; n=(V(t)-V(s)).normalized(); g=bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=m,plane_no=n,clear_outer=True)
            e=[x for x in g['geom_cut'] if isinstance(x,bmesh.types.BMEdge)]
            if e: bmesh.ops.holes_fill(bm,edges=e,sides=0)
            if not bm.faces: break
        if len(bm.faces)>5: out.append(bm)
        else: bm.free()
    return out
def crate_door():
    """Breakable plank door 1.5 x 2.6, hinge at x=0."""
    out=[]
    for i in range(6): P=Part(); box(P,(.125+.25*i,0,1.3),(.243,.07,2.6),'wood',W,.012,jitter=.006); out.append(P)
    for z in (.45,1.35,2.2): P=Part(); box(P,(.75,-.055,z),(1.5,.045,.16),'wood',W,.01); box(P,(.62,.05,z),(1.2,.02,.07),'iron',W,.004); out.append(P)
    P=Part(); tube(P,[(1.3+.07*math.sin(a),-.10,1.18-.07*math.cos(a)) for a in np.linspace(0,math.tau,13)[:-1]],.012,'iron',W,5,closed=True); out.append(P); return out
def scaffold():
    out=[]
    for x in (-1.5,1.5):
        for y in (-1,1): P=Part(); box(P,(x,y,1.6),(.16,.16,3.2),'wood',W,.02,jitter=.01); out.append(P)
    for i in range(7): P=Part(); box(P,(-1.62+.54*i,0,3.24),(.5,2.4,.07),'wood',W,.012,jitter=.008); out.append(P)
    for y in (-1,1): P=Part(); box(P,(0,y*1.09,1.6),(3.9,.05,.16),'wood',W,.01,Matrix.Rotation(y*.75,3,'Y')); out.append(P); P=Part(); box(P,(0,y*1.09,3.08),(3.4,.1,.18),'wood',W,.01); out.append(P)
    return out

# ------------------------------------------------------------------ dead trees
def tree(seed,H=11,r0=.34,fir=False,lean=.12):
    rnd=random.Random(seed); P=Part()
    def branch(p,d,L,r,depth,seg):
        pts=[p]; rad=[r]; q=V(p); dd=V(d)
        for i in range(seg):
            dd=(dd+V((rnd.uniform(-1,1),rnd.uniform(-1,1),rnd.uniform(-.55,.75)))*(.16 if depth==0 else .34)).normalized(); q=q+dd*(L/seg); pts.append(V(q)); rad.append(r*(1-.80*(i+1)/seg)+.004)
        k={0:9,1:5,2:4,3:3}[depth]; R=[]; prev=None
        for i,pt in enumerate(pts):
            t=(pts[min(i+1,seg)]-pts[max(i-1,0)]).normalized(); u=(prev-t*prev.dot(t)) if prev else t.orthogonal(); u=u.normalized(); prev=u; w=t.cross(u); rr=rad[i]
            R.append([pt+(u*math.cos(a)+w*math.sin(a))*rr*((1+.22*math.sin(a*3+seed)+(.9*max(0,1-i/1.5)*abs(math.sin(a*2.5+seed)))) if depth==0 else 1) for a in [j/k*math.tau for j in range(k)]])
        loft(P,R,'bark',W,cap=False)
        if depth<3:
            n={0:11,1:5,2:3}[depth]
            for i in range(n):
                t=rnd.uniform(.32 if depth==0 else .25,.98); j=min(seg-1,int(t*seg)); b=pts[j].lerp(pts[j+1],t*seg-j); ax=(pts[j+1]-pts[j]).normalized(); o=ax.orthogonal().normalized(); o=Matrix.Rotation(rnd.random()*math.tau,3,ax)@o
                nd=(ax*rnd.uniform(.25,.7)+o*1.0+V((0,0,.12))).normalized(); branch(b,nd,L*rnd.uniform(.28,.48)*(1.15-t*.5),rad[j]*rnd.uniform(.38,.55),depth+1,{0:6,1:4,2:3}[depth])
    if not fir: branch(V((0,0,-.3)),V((lean*rnd.uniform(-1,1),lean*rnd.uniform(-1,1),1)).normalized(),H,r0,0,11)
    return P
def fir(seed,H=14,r0=.24,dead=.0):
    rnd=random.Random(seed); P=Part(); loft(P,[ring((.12*math.sin(z*.4+seed),.1*math.cos(z*.5),z),max(.012,r0*(1-z/H)**.9),max(.012,r0*(1-z/H)**.9),8) for z in np.linspace(-.3,H,12)],'bark',W,cap=False)
    z=H*.20; uvs=[]
    while z<H*.97:
        t=z/H; L=(1-t)**.8*H*.235*rnd.uniform(.75,1.15)+.35; n=int(6-2.5*t)+1; a0=rnd.random()*6.28
        for i in range(n):
            if rnd.random()<.14+dead: continue
            a=a0+i/n*math.tau+rnd.uniform(-.25,.25); d=V((math.cos(a),math.sin(a),0)); s=V((-d.y,d.x,0)); w=L*.40; droop=rnd.uniform(.20,.42); o=len(P.v); vs=[];
            for q in (0,.5,1): 
                c=d*(L*q)+V((0,0,z+L*(.10*q-droop*q*q))); vs+=[c-s*w*(1 if q else .8)-V((0,0,w*.22)),c,c+s*w*(1 if q else .8)-V((0,0,w*.22))]
            fs=[(0,1,4,3),(1,2,5,4),(3,4,7,6),(4,5,8,7)]; P.add(vs,fs,'needles',W,[0,0,0,.4,.4,.4,1,1,1]); uvs.append((o,rnd.random()<.5))
        z+=H*.040*(1.15-t*.35)
    P.fir=uvs; return P
def fir_build(P,name):
    ob=build(P,name,ao=False); me=ob.data; ul=me.uv_layers.active.data; m={}
    prune_ok=True
    for o,fl in P.fir:
        for i in range(9): m[o+i]=((i%3)/2 if not fl else 1-(i%3)/2,(i//3)/2)
    nm=[i for i,x in enumerate(me.materials) if x.name=='needles'][0]
    for poly in me.polygons:
        if poly.material_index==nm:
            for li in poly.loop_indices: ul[li].uv=m[me.loops[li].vertex_index]
    # shade foliage as a volume
    ca=me.color_attributes.active_color
    H=max(v.co.z for v in me.vertices)
    for i,v in enumerate(me.vertices): d=math.hypot(v.co.x,v.co.y)/(H*.24*(1-v.co.z/H)+.3); ca.data[i].color_srgb=(min(1,.30+.7*d),P.wear[i],P.rnd[i],1)
    return ob

PREVIEW['clay']=((.30,.15,.09),0,.7)
KIT='wall_solid wall_window wall_arch great_portal wall_ruin_window column column_broken arch_rib arch_rib_broken fly_buttress battlement tower tower_ruin spire stairs throne pedestal brazier sarcophagus sarc_lid house_a house_ruin bridge great_door portcullis lever lever_arm shrine banner_pole fence cart well'.split()
def do_kit(pv):
    reset(); objs=[]
    for n in KIT:
        big=n in ('tower','tower_ruin','spire','great_portal','house_a','house_ruin','bridge'); objs.append(build(globals()['k_'+n](),n,ao_dist=1.6,rays=10 if big else 14,sharp=35))
    objs.append(build(k_wall_ruin(1,9,.60),'wall_ruin_a',ao_dist=1.2,rays=10)); objs.append(build(k_wall_ruin(5,8,.42),'wall_ruin_b',ao_dist=1.2,rays=10))
    for i in range(3): objs.append(build(k_rubble(i),f'rubble_{i}',ao_dist=1,rays=12))
    for i in range(4): objs.append(build(grave(i),f'grave_{i}',ao_dist=.4,rays=12))
    print('KIT',{o.name:len(o.data.polygons) for o in objs}); export(ROOT+'/assets/char/../models/kit.glb',objs); bpy.ops.wm.save_as_mainfile(filepath=ROOT+'/art/blend/kit.blend',compress=True)
    if pv:
        x=0;y=0;rowh=0
        for o in objs:
            w=o.dimensions.x+2
            if x+w>110: x=0; y+=34
            mn=min(v.co.x for v in o.data.vertices); o.location=(x-mn,y,-min(v.co.z for v in o.data.vertices)); x+=w
        bpy.context.scene.render.resolution_x=1
        preview(pv+'/kit',((12,32),),(54,48,8),118,1500,samples=8)
def do_props(pv):
    reset(); objs=[]
    for n,f,d in (('barrel',staves,.2),('crate',crate,.2),('pot',pot,.1),('door',crate_door,.2),('scaffold',scaffold,.3)):
        ps=f(); whole=Part()
        for p in ps: whole.join(p)
        ps=f(); objs.append(build(whole,n,ao_dist=d,rays=12)); objs+=[build(p,f'{n}_p{i:02d}',ao=False) for i,p in enumerate(ps)]
    w=build(pillar_whole(),'pillar',ao_dist=1.2,rays=12); objs.append(w); random.seed(5)
    solid=Part(); loft(solid,[ring((0,0,z),r,r,14) for r,z in ((1.3,0),(1.3,.7),(.86,.9),(.80,2),(.82,3),(.80,4.5),(.82,6),(.80,7.4),(1.1,8.2),(1.35,8.5),(1.35,9.0))],'stone_trim',W,smooth=False); so=build(solid,'tmp',ao=False); me=so.data; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.001); bm.to_mesh(me); bm.free()
    seeds=[(random.uniform(-.6,.6),random.uniform(-.6,.6),.35+z*.62+random.uniform(-.2,.2)) for z in range(14)]
    for i,bm in enumerate(fracture(so,seeds,0,'pillar')):
        P=Part(); bm.verts.index_update(); P.add([v.co.copy() for v in bm.verts],[tuple(v.index for v in f.verts) for f in bm.faces],'stone_trim',W,.3,smooth=False); objs.append(build(P,f'pillar_p{i:02d}',ao=False)); bm.free()
    bpy.data.objects.remove(so); print('PROPS',{o.name:len(o.data.polygons) for o in objs if '_p' not in o.name},sum(o.name.startswith('pillar_p') for o in objs)); export(ROOT+'/assets/models/props.glb',objs); bpy.ops.wm.save_as_mainfile(filepath=ROOT+'/art/blend/props.blend',compress=True)
    if pv:
        x=0
        for o in objs:
            if '_p' in o.name and not o.name.startswith('pillar_p'): o.location=(-50,0,0); continue
            if o.name.startswith('pillar_p'): i=int(o.name[-2:]); o.location=(13+(i%4)*2.4,0,-seeds[0][2]+(i//4)*.4); continue
            o.location=(x,0,.46 if o.name in('barrel','crate') else 0); x+=2.4
        preview(pv+'/props',((15,8),),(8,0,4),20,900,samples=8)
def do_trees(pv):
    reset(); objs=[build(tree(s,h,r),f'dead_{i}',ao=False) for i,(s,h,r) in enumerate(((1,11,.36),(2,14,.46),(5,8,.26),(9,12,.55)))]+[fir_build(fir(s,h,r,d),f'fir_{i}') for i,(s,h,r,d) in enumerate(((1,15,.26,0),(2,19,.34,.05),(3,11,.20,.0),(4,16,.27,.45)))]
    print('TREES',{o.name:len(o.data.polygons) for o in objs}); export(ROOT+'/assets/models/trees.glb',objs); bpy.ops.wm.save_as_mainfile(filepath=ROOT+'/art/blend/trees.blend',compress=True)
    if pv:
        for i,o in enumerate(objs): o.location=(i*8,0,0)
        preview(pv+'/trees',((10,4),),(28,0,9),64,700,samples=8)
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:]; pv=a[a.index('--preview')+1] if '--preview' in a else None
    {'kit':do_kit,'props':do_props,'trees':do_trees}[a[0]](pv)
