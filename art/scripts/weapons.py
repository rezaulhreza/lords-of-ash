"""Weapons. Grip centre at the origin, business end along +Z, edge along X."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
W='root'
def blade(P,z0,L,w,t,tip=.12,m='plate',fuller=.62,nick=0,prof=None,n=26,seed=1):
    random.seed(seed); R=[]
    for i in range(n):
        u=i/(n-1); z=z0+L*u; ww=w*(prof(u) if prof else (1-.32*u)); 
        if u>1-tip: ww*=max(.02,math.sqrt(max(0,1-((u-1+tip)/tip)**1.7)))
        tt=t*(1-.55*u); f=.35 if u<fuller else lerp(.35,1,(u-fuller)/.06); j=(random.uniform(-1,0)*nick if 0<i<n-2 else 0); k=(random.uniform(-1,0)*nick if 0<i<n-2 else 0)
        R.append([(ww+j,0,z),(ww*.62,tt*.62,z),(ww*.24,tt,z),(0,tt*f,z),(-ww*.24,tt,z),(-ww*.62,tt*.62,z),(-ww-k,0,z),(-ww*.62,-tt*.62,z),(-ww*.24,-tt,z),(0,-tt*f,z),(ww*.24,-tt,z),(ww*.62,-tt*.62,z)])
    o=len(P.v); loft(P,R,m,W,smooth=True)
    for i in range(n): P.wear[o+i*12]=P.wear[o+i*12+6]=1.0
def lerp(a,b,t): return a+(b-a)*min(1,max(0,t))
def grip(P,z0,z1,r,m='leather',swell=.12,wrap=.013):
    n=max(6,int((z1-z0)/wrap)); R=[]
    for i in range(n*2+1):
        u=i/(n*2); rr=r*(1+swell*math.sin(u*math.pi))*(1.05 if i%2 else .95); R.append(ring((0,0,lerp(z0,z1,u)),rr*1.12,rr*.9,10))
    loft(P,R,m,W)
def guard(P,z,half,r,m='trim',curve=.03,flare=1.6,sq=False):
    pts=[(half*u,0,z+curve*u*u) for u in np.linspace(-1,1,15)]; R=[]
    for (x,y,zz) in pts: u=abs(x)/half; k=r*(1.0+(flare-1)*u**4)*(1.35 if u<.15 else 1); R.append(ring((x,0,zz),k,k*.85,8,(0,0,1),(0,1,0),3))
    loft(P,R,m,W,wear=.45); box(P,(0,0,z),(r*3.4,r*2.6,r*2.6),m,W,r*.5)
def pommel(P,z,r,m='trim',kind='wheel'):
    if kind=='wheel':
        R=[ring((0,y,z),rr,rr,18,(1,0,0),(0,0,1)) for y,rr in ((-.40*r,.45*r),(-.36*r,.62*r),(-.20*r,.98*r),(.20*r,.98*r),(.36*r,.62*r),(.40*r,.45*r))]; loft(P,R,m,W,wear=.5)
        dome(P,(0,-.40*r,z),.34*r,(0,-1,0),'gold',W); dome(P,(0,.40*r,z),.34*r,(0,1,0),'gold',W)
    else: loft(P,[ring((0,0,z+q*r),max(.002,math.sqrt(max(0,1-q*q)))*r*(1+.15*(i%2)),max(.002,math.sqrt(max(0,1-q*q)))*r,8) for i,q in enumerate(np.linspace(-1,1,7))],m,W,wear=.6,smooth=False)
def longsword():
    P=Part(); blade(P,.115,.90,.0265,.0056); grip(P,-.12,.095,.0135); guard(P,.105,.105,.0085,'trim',.022); pommel(P,-.145,.027); box(P,(0,0,.121),(.036,.014,.03),'trim',W,.003); return P
def ruinsword():
    P=Part(); blade(P,.10,.70,.029,.0050,.16,'iron',.5,.006,n=34,seed=5); grip(P,-.09,.085,.014); guard(P,.092,.082,.010,'iron',0,1.1); pommel(P,-.115,.021,'iron','x'); return P
def greatsword():
    P=Part(); blade(P,.24,1.42,.046,.0085,.10,'plate',.70,.002,lambda u:1.12-.30*u+.10*bellz(u-.03,.03),40); grip(P,-.27,.20,.0165); guard(P,.215,.185,.0125,'gold',-.045,1.9); pommel(P,-.305,.036,'gold')
    for s in (-1,1): loft(P,[ring((s*(.045+.055*u),0,.27+.035*u),.012*(1-u)+.001,.006*(1-u)+.001,6,(0,0,1),(0,1,0)) for u in (0,.4,.8,1)],'plate',W,wear=.6)
    for z in (.33,.42,.51,.60): box(P,(0,0,z),(.012,.0185,.05),'glow',W,.002,wear=0)
    return P
def bellz(x,w): return math.exp(-(x/w)**2)
def headsman():
    P=Part(); L=1.05
    loft(P,[ring((0,0,z),.0185*(1+.05*math.sin(z*30)),.022,8) for z in np.linspace(-.42,L,22)],'wood',W); grip(P,-.34,-.02,.022); grip(P,.30,.55,.022)
    for z in (-.42,.24,.60,L-.33): loft(P,[ring((0,0,z+d),.026,.029,10) for d in (-.018,.018)],'iron',W,wear=.7)
    for s,h,w in ((1,.27,.235),(-1,.12,.12)):   # crescent blade and rear beak
        R=[]
        for u in np.linspace(0,1,12): hh=lerp(.075,h,u**1.7); th=.021*(1-u)**.8+.0008; x=s*(.018+w*u); R.append([(x-s*.09*u*(abs(q)**2)*(1 if s>0 else 2.2)*u,th*(1 if abs(q)<.99 else .4)*e,L-.17+q*hh-(.05*u*u if s<0 else 0)) for e in (1,-1) for q in (np.linspace(-1,1,11) if e>0 else np.linspace(1,-1,11))])
        o=len(P.v); loft(P,R,'iron',W,wear=.12)
        for i in range(44): P.wear[len(P.v)-1-i]=1
    box(P,(0,0,L-.17),(.062,.060,.20),'iron',W,.010); blade(P,L-.03,.25,.020,.012,.5,'iron',.0,n=10); dome(P,(0,0,-.43),.03,(0,0,-1),'iron',W); return P
def tyrant_hammer():
    """The execution hammer. Modelled at human scale, 1.9 m; Vorgan carries it at his own scale."""
    random.seed(3); P=Part(); L=1.28
    loft(P,[ring((0,0,z),.027+.003*math.sin(z*22),.027,10) for z in np.linspace(-.55,L,40)],'iron',W); grip(P,-.46,-.05,.031,wrap=.020); grip(P,.18,.52,.031,wrap=.020)
    for z in (-.50,.02,.13,.58,.70,.86): loft(P,[ring((0,0,z+d),r,r,12) for d,r in ((-.022,.034),(-.012,.043),(.012,.043),(.022,.034))],'gold' if z in(.13,.70) else 'iron',W,wear=.7)
    loft(P,[ring((0,0,-.56-q*.13),.040*(1-q)**.8+.001,.040*(1-q)**.8+.001,6) for q in np.linspace(0,1,5)],'iron',W,smooth=False,wear=.6)
    z=L-.02; hx,hy,hz=.30,.135,.165
    for s in (-1,1):   # two flared striking faces around a banded core
        secs=[(.05,.80),(.13,.84),(.15,.98),(.19,.98),(.21,.86),(.255,.95),(.285,1.16),(.335,1.18),(.355,1.05),(.357,.7)]
        loft(P,[ring((s*x,0,z),hy*k,hz*k,24,(0,s,0),(0,0,1),5.5) for x,k in secs],'iron',W,smooth=False,wear=.35)
        for a in range(3):
            for b in range(3): 
                c=V((s*.352,(a-1)*hy*.62,z+(b-1)*hz*.62)); d=V((s,0,0)); R=[[c+d*(.055*u)+x for x in ring((0,0,0),.026*(1-u)+.001,.032*(1-u)+.001,4,(0,1,0),(0,0,1),rot=math.pi/4)] for u in (0,.5,1)]; loft(P,R,'iron',W,smooth=False,wear=.6)
        for y in (-1,1): box(P,(s*.10,y*hy*.86,z),(.055,.014,hz*1.15),'glow',W,.004,wear=0)
    box(P,(0,0,z),(.12,hy*1.92,hz*2.05),'gold',W,.02,seg=2); box(P,(0,0,z),(.17,hy*1.70,hz*1.80),'iron',W,.02)
    for y in (-1,1): dome(P,(0,y*hy*.96,z),.055,(0,y,0),'gold',W); dome(P,(0,y*hy*1.18,z),.022,(0,y,0),'glow',W)
    loft(P,[ring((0,0,z+hz*.95+q*.24),.042*(1-q)**.9+.001,.030*(1-q)**.9+.001,6) for q in np.linspace(0,1,6)],'iron',W,smooth=False,wear=.7)
    return P
def crossbow():
    P=Part(); loft(P,[ring((0,y,z),w,h,10,(1,0,0),(0,0,1),3) for y,z,w,h in ((-.62,0,.018,.020),(-.40,.0,.021,.024),(-.05,.0,.024,.028),(.06,-.008,.022,.030),(.24,-.03,.019,.040),(.30,-.04,.016,.045))],'wood',W)
    pts=[(.40*u,-.56+.17*abs(u)**1.8,.012) for u in np.linspace(-1,1,17)]; R=[ring(p,.011*(1-.45*abs(u)),.020*(1-.35*abs(u)),6,(0,1,0),(0,0,1)) for p,u in zip(pts,np.linspace(-1,1,17))]; loft(P,R,'iron',W,wear=.5)
    tube(P,[(-.40,-.39,.012),(0,-.13,.034),(.40,-.39,.012)],.0026,'leather',W,4); box(P,(0,-.12,.032),(.022,.03,.02),'iron',W,.004); tube(P,[(0,-.03,-.03),(0,.0,-.085),(0,.05,-.09)],.006,'iron',W,5)
    R=[(.055*math.sin(a),-.65+.05*math.cos(a)*-1,0) for a in np.linspace(0,math.tau,15)[:-1]]; tube(P,R,.006,'iron',W,5,closed=True); return P
def bolt():
    P=Part(); tube(P,[(0,0,-.18),(0,0,.17)],.0048,'wood',W,6,wear=0); loft(P,[ring((0,0,.16+q*.055),.010*(1-q)+.0005,.010*(1-q)+.0005,4) for q in (0,.5,1)],'iron',W,smooth=False)
    for a in range(3): d=V((math.cos(a*2.094),math.sin(a*2.094),0)); P.add([d*.004+V((0,0,-.17)),d*.022+V((0,0,-.175)),d*.016+V((0,0,-.10)),d*.004+V((0,0,-.085))],[(0,1,2,3)],'cloth',W)
    return P
def flask():
    P=Part(); prof=[(.0,.0),(.030,.003),(.040,.02),(.042,.045),(.036,.07),(.018,.088),(.012,.10),(.012,.118),(.017,.120),(.017,.128),(.0,.13)]; loft(P,[ring((0,0,z),max(r,.0005),max(r,.0005),14) for r,z in prof],'glass',W,cap=False)
    loft(P,[ring((0,0,z),r,r,8) for r,z in ((.011,.112),(.012,.14),(.010,.145))],'wood',W)
    for z in (.022,.068): tube(P,ring((0,0,z),.0425 if z<.05 else .0385,.0425 if z<.05 else .0385,14),.0025,'gold',W,4,closed=True)
    return P
if __name__=='__main__':
    reset(); objs=[]
    for i,f in enumerate((longsword,ruinsword,greatsword,headsman,tyrant_hammer,crossbow,bolt,flask)): objs.append(build(f(),f.__name__,ao_dist=.12))
    print('BUILT',{o.name:len(o.data.polygons) for o in objs}); export(ROOT+'/assets/char/built/weapons.glb',objs)
    bpy.ops.wm.save_as_mainfile(filepath=ROOT+'/art/blend/weapons.blend',compress=True)
    if '--preview' in sys.argv:
        for i,o in enumerate(objs): o.location=(i*.62-2.1,0,.55); 
        objs[5].rotation_euler=(math.pi/2,0,0); objs[7].scale=(3,3,3)
        preview(sys.argv[sys.argv.index('--preview')+1]+'/weapons',((0,0),),(0,0,.95),5.6,900)
