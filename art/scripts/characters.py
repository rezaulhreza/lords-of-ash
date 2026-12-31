"""Builds every armoured character on the shared humanoid skeleton.  blender -b -P characters.py -- [name ...] [--preview dir]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *

def load_body():
    reset(); bpy.ops.import_scene.gltf(filepath=ROOT+'/assets/char/mannyquin.glb')
    arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
    if arm.animation_data: arm.animation_data_clear()
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    for pb in arm.pose.bones: pb.matrix_basis.identity()
    keep={}
    for o in list(bpy.data.objects):
        if o.type=='MESH':
            if o.name.startswith('MannyQuinn'): keep['body']=o
            elif o.name.startswith('Hair'): keep['hair']=o
            else: bpy.data.objects.remove(o)
    return arm,keep

def region_bvh(body, pre):
    me=body.data; names={g.index:g.name for g in body.vertex_groups}; dom=[]
    for v in me.vertices:
        g=max(v.groups,key=lambda g:g.weight,default=None); dom.append(names[g.group] if g else '')
    vs=[body.matrix_world@v.co for v in me.vertices]; fs=[tuple(p.vertices) for p in me.polygons if all(any(dom[i].startswith(q) for q in pre) for i in p.vertices)]
    return BVHTree.FromPolygons(vs,fs)

UP=(0,0,1); FR=(0,-1,0)
H,S1,S2,S3,NK,HD='DEF-hips','DEF-spine.001','DEF-spine.002','DEF-spine.003','DEF-neck','DEF-head'
def lerp(a,b,t): return a+(b-a)*min(1,max(0,t))
def bell(x,w): return math.exp(-(x/w)**2)
def torso_w(p):
    z=p.z
    for lo,hi,a,b in ((.96,1.06,H,S1),(1.13,1.21,S1,S2),(1.27,1.36,S2,S3)):
        if z<lo: return {a:1.0}
        if z<hi: k=(z-lo)/(hi-lo); return {a:1-k,b:k}
    return {S3:1.0}
def w180(a): return (a+180)%360-180

def cuirass(P,B,o):
    k=o.get('bulk',0); T=B['torso']; m=o.get('plate','plate')
    top=lambda a: lerp(.86,.985,abs(abs(w180(a))-90)/62) if abs(abs(w180(a))-90)<62 else .985
    def off(t,a):
        a=w180(a); f=bell(a,30); return .022+k+f*(.016+.030*bell(t-.42,.33))*(1+o.get('ridge',0))+.010*bell(t-.05,.06)-.008*bell(t-.16,.10)+(.012*bell(abs(a)-180,50)*bell(t-.7,.3))
    G=fit(T,(0,.0,1.035),(0,.0,1.47),FR,22,56,-180,180,off,0.0,top,minr=.085,sm=4); sheet(P,G,.006,m,torso_w,.0062,o.get('rim','trim'),closed=True)
    # layered plackart over the belly
    def pt(a): return .30+.24*max(0,1-abs(w180(a))/58)**1.3
    G=fit(T,(0,0,1.035),(0,0,1.47),FR,10,34,-84,84,lambda t,a: off(t,a)+.008,-.005,pt,minr=.085,sm=4); sheet(P,G,.005,m,torso_w,.004,o.get('rim','trim'),rims='t')
    for s in (-1,1):
        for z in (1.12,1.20):
            r=B['torso'].ray_cast(V((s*.6,.0,z)),V((-s,0,0)))[0]
            if r: box(P,(r.x+s*(.026+k),0,z),(.012,.055,.022),'leather',torso_w,.004); box(P,(r.x+s*(.030+k),-.012,z),(.010,.018,.028),'trim',torso_w,.003)

def fauld(P,B,o):
    k=o.get('bulk',0); T=B['hip']; n=o.get('lames',4)
    for i in range(n):
        z=1.055-i*.040; fl=.020+k+.011*i
        G=fit(T,(0,.01,z-.052),(0,.01,z),FR,5,48,-180,180,lambda t,a:fl+.012*(1-t)+.004*bell(w180(a),25),0,1,minr=.10,sm=4)
        sheet(P,G,.005,o.get('plate','plate'),{H:.8,S1:.2} if i==0 else H,.0042,o.get('rim','trim') if i==n-1 else None,closed=True,rims='b')
    for s in (1,-1):
        for ang,wd,ln in ((26,19,.24),(68,17,.20)):
            th='DEF-thigh.L' if s>0 else 'DEF-thigh.R'; z1=1.055-n*.040+.012; z0=z1-ln*o.get('tasset',1)
            G=fit(T,(0,.01,z0),(0,.01,z1),FR,9,9,s*(ang-wd) if s>0 else -(ang+wd),s*(ang+wd) if s>0 else -(ang-wd),lambda t,a:.032+k+.030*(1-t)+.012*bell(abs(a)-ang,10)-.02*(1-t)**3*(abs(abs(a)-ang)/wd)**2,lambda a:.10*(abs(abs(a)-ang)/wd)**2.2,1,minr=.12,sm=3)
            sheet(P,G,.005,o.get('plate','plate'),lambda p,th=th:{H:lerp(.35,1,(p.z-z0)/(z1-z0)),th:1-lerp(.35,1,(p.z-z0)/(z1-z0))},.0045,o.get('rim','trim'))
            r=G[-2,4]; box(P,r,(.022,.012,.05),'leather',H,.003)

def belt(P,B,o):
    k=o.get('bulk',0)
    G=fit(B['hip'],(0,.01,1.030),(0,.01,1.072),FR,3,48,-180,180,.030+k,minr=.1,sm=4); sheet(P,G,.008,'leather',{H:.6,S1:.4},closed=True)
    f=G[1,24]; box(P,(f[0],f[1]-.004,f[2]),(.052,.012,.052),o.get('rim','trim'),H,.005); 
    if o.get('pouch',1):
        for c in (13,36): q=G[0,c]; d=V((q[0],q[1],0)).normalized(); box(P,V(q)+d*.022-V((0,0,.035)),(.075,.05,.085),'leather',H,.014,Matrix.Rotation(math.atan2(d.x,-d.y),3,'Z'),seg=2); 

def gorget(P,B,o):
    k=o.get('bulk',0)*.7
    for i,(z0,z1,r0,r1) in enumerate(((1.425,1.475,.142,.098),(1.465,1.520,.100,.088),(1.510,1.555,.092,.090))):
        R=[]
        for t in np.linspace(0,1,5):
            r=lerp(r0,r1,t**.7)+k; R.append([(math.sin(a)*r*1.06,.008-.006*t-math.cos(a)*r*(1.0+.10*bell(math.degrees(w180r(a)),35)),lerp(z0,z1,t)+.018*(1-t)*-bell(math.degrees(w180r(a)),40)) for a in np.linspace(-math.pi,math.pi,33)[:-1]])
        sheet(P,R,.005,o.get('plate','plate'),{S3:1.0} if i==0 else {S3:.5,NK:.5} if i==1 else {NK:.8,HD:.2},.0045,o.get('rim','trim') if i!=1 else None,closed=True,rims='t' if i else 'b')
def w180r(a): return (a+math.pi)%math.tau-math.pi

def pauldron(P,o):
    """Left shoulder: dome cap plus overlapping lames down the arm."""
    s=o.get('pauldron',1.0); c=V((.196,.045,1.452)); SW=lambda p:{'DEF-shoulder.L':.55,'DEF-upper_arm.L':.45} if p.x<c.x+.05*s else {'DEF-shoulder.L':.2,'DEF-upper_arm.L':.8}
    m=o.get('plate','plate'); rim=o.get('rim','trim')
    rows,cols=10,25; G=np.zeros((rows,cols,3)); span=132
    for r in range(rows):
        ph=lerp(-62,34,r/(rows-1)); x=math.sin(math.radians(ph)); q=math.cos(math.radians(ph))
        for k in range(cols):
            a=math.radians(-span+2*span*k/(cols-1)); fl=1+.05*bell(ph-10,14)
            G[r,k]=(c.x+x*.105*s+.012*s, c.y-.004-math.sin(a)*.112*s*q*fl, c.z-.012+math.cos(a)*(.098*s*q*fl)+.012*s*bell(math.degrees(a),20)*q)
    sheet(P,G,.006,m,SW,.0062,rim)
    for i in range(o.get('p_lames',4)):
        x0=c.x+.060*s+i*.030*s; R=[]
        for t in np.linspace(0,1,4):
            r=(.100-.0085*i+.010*t)*s; sp=math.radians(120-7*i); R.append([(x0+t*.046*s,c.y+.002-math.sin(a)*r*1.02,c.z-.016+math.cos(a)*r*.94) for a in np.linspace(-sp,sp,21)])
        sheet(P,R,.005,m,{'DEF-upper_arm.L':1.0},.0040,rim if i==o.get('p_lames',4)-1 else None,rims='t')
    if o.get('haute'):   # raised guard plate that protects the neck
        R=[[ (c.x-.045*s+t*.03*s+.02*math.cos(a*1.3)*s,c.y-math.sin(a)*.115*s,c.z+.062*s+t*.085*s*math.cos(a*.9)*o['haute']) for a in np.linspace(-1.25,1.25,17)] for t in np.linspace(0,1,6)]
        sheet(P,R,.006,m,{'DEF-shoulder.L':.8,S3:.2},.006,rim)
    for k in range(o.get('spikes',0)):
        a=math.radians(-55+110*k/max(1,o['spikes']-1)); b=V((c.x+.035*s,c.y-math.sin(a)*.112*s,c.z-.012+math.cos(a)*.104*s)); d=V((.55,-math.sin(a),math.cos(a))).normalized(); L=o.get('spike_len',.12)
        pts=[b+d*L*t+V((0,0,1))*L*.35*t*t for t in np.linspace(0,1,6)]; tube(P,pts,.020*s,'iron',SW,8,wear=.5,taper=lambda t:(1-t)**.8+.02)
    dome(P,(c.x+.012*s,c.y,c.z+.100*s),.013*s,(0,0,1),rim,SW)

def arm(P,B,o):
    m=o.get('plate','plate'); rim=o.get('rim','trim'); k=o.get('bulk',0)*.55; A=B['arm']; sh,el,wr=(.192,.065,1.441),(.466,.070,1.441),(.739,.065,1.441)
    UA,FA,HN={'DEF-upper_arm.L':1.0},{'DEF-forearm.L':1.0},{'DEF-hand.L':1.0}
    if o.get('rerebrace',1): sheet(P,fit(A,sh,el,UP,9,24,-180,180,lambda t,a:.012+k+.006*bell(t-.86,.05),.40,.86,minr=.045),.005,m,UA,.004,rim,closed=True,rims='t')
    if o.get('couter',1):
        c=V((.468,.070,1.441)); s=o.get('couter_s',1)+k*6
        rows,cols=9,19; G=np.zeros((rows,cols,3))
        for r in range(rows):
            u=lerp(-1,1,r/(rows-1))
            for q in range(cols):
                a=math.radians(lerp(-128,128,q/(cols-1)))+math.pi*.0; rad=(.062+.012*bell(u,.35))*s; back=math.cos(a)
                G[r,q]=(c.x+u*.056*s*(1-.25*(1-back)*.5),c.y+math.cos(a)*rad*.98+ .004,c.z+math.sin(a)*rad)
        W=lambda p:{'DEF-upper_arm.L':.5,'DEF-forearm.L':.5}
        sheet(P,G[:, ::-1],.005,m,W,.0045,rim)
        # wing on the outer side of the elbow
        R=[[(c.x+math.cos(b)*rr*1.0,c.y+.012-.018*(rr/.075)**2,c.z+.066*s+math.sin(b)*rr*.35+.006) for b in np.linspace(0,math.tau,19)[:-1]] for rr in np.linspace(.012,.075*s,5)]
        dome(P,(c.x,c.y+.078*s,c.z),.018*s,(0,1,0),rim,W)
    if o.get('vambrace',1):
        sheet(P,fit(A,el,wr,UP,12,26,-180,180,lambda t,a:.011+k+.014*bell(t-.12,.07)+.004*bell(w180(a),16),.17,.90,minr=.036),.005,m,FA,.0042,rim,closed=True)
        for t in (.42,.70): sheet(P,fit(A,el,wr,UP,3,22,-180,180,.018+k,t-.03,t+.03,minr=.036),.005,'leather',FA,closed=True)
    if o.get('gauntlet',1):
        g=o.get('gaunt_s',1); R=[[(lerp(.655,.755,t),.065-math.sin(a)*lerp(.064,.042,t**.7)*g*(1+k*4),1.441+math.cos(a)*lerp(.060,.036,t**.7)*g*(1+k*4)) for a in np.linspace(-math.pi,math.pi,25)[:-1]] for t in np.linspace(0,1,7)]
        sheet(P,R,.004,m,lambda p:FA if p.x<.70 else HN,.0045,rim,closed=True,rims='b')
        for i in range(4):  # lames across the back of the hand
            x=.752+i*.022; sheet(P,[[(x+t*.028,.060-u*(.050-.002*i)*g,1.441+(.026+k*.3)*g-.016*g*abs(u)**2.2+.003*(1-t)) for u in np.linspace(-1,1,9)] for t in (0,.5,1)],.003,m,HN,.0022)
        for fn,y in (('index',.028),('middle',.052),('ring',.076),('pinky',.098)):
            for j in range(1,4):
                b=B['bones'].get(f'DEF-f_{fn}.0{j}.L'); 
                if not b: continue
                h,t=b; d=(t-h); L=d.length; d.normalize(); c=h+d*L*.5+V((0,0,.0065)); r=.0118*g*(1-.08*j)
                R=[[c+d*(L*.52*(2*q-1))+V((0,-math.sin(a)*r*1.05,math.cos(a)*r*.95)) for a in np.linspace(-1.9,1.9,9)] for q in (0,.33,.66,1)]
                sheet(P,R,.0025,m,{f'DEF-f_{fn}.0{j}.L':1.0},.0013)

def leg(P,B,o):
    m=o.get('plate','plate'); rim=o.get('rim','trim'); k=o.get('bulk',0)*.6; Lg=B['leg']; hp,kn,an=(.089,-.001,.932),(.089,.001,.532),(.089,.036,.104)
    TH,SH,FT,TO={'DEF-thigh.L':1.0},{'DEF-shin.L':1.0},{'DEF-foot.L':1.0},{'DEF-toe.L':1.0}
    if o.get('cuisse',1): sheet(P,fit(Lg,hp,kn,FR,12,26,-150,150,lambda t,a:.013+k+.008*bell(w180(a),22)+.007*bell(t-.88,.05),.27,.90,minr=.055,sm=4),.005,m,TH,.0048,rim)
    if o.get('poleyn',1):
        for i,(z,r,h) in enumerate(((.532,.074,.052),(.592,.070,.030),(.474,.068,.030))):
            r=r+k; rows,cols=8,21; G=np.zeros((rows,cols,3)); sp=118 if i==0 else 100
            for a_ in range(rows):
                u=lerp(-1,1,a_/(rows-1))
                for c in range(cols):
                    a=math.radians(lerp(sp,-sp,c/(cols-1))); f=math.cos(a); rr=r*(1-.10*u*u)+(.020*bell(u,.55)*bell(math.degrees(a),38) if i==0 else 0)
                    G[a_,c]=(.089-math.sin(a)*rr*.98,.010-f*rr*1.02,z+u*h)
            sheet(P,G,.005,m,{'DEF-thigh.L':.5,'DEF-shin.L':.5} if i==0 else TH if i==1 else SH,.0045,rim if i==0 else None)
        # side wing: heart-shaped fan
        ce=V((.089+.075+k,.028,.532)); R=[]
        for t in np.linspace(0,1,5): R.append([(ce.x+.012*t-.010*t*t,ce.y+math.cos(a)*.050*t*(1+.25*math.cos(a)),ce.z+math.sin(a)*.058*t*(1+.12*abs(math.sin(a)))) for a in np.linspace(0,math.tau,21)[:-1]])
        R[0]=[(p[0],ce.y+(p[1]-ce.y)+math.cos(a)*.001,ce.z+math.sin(a)*.001) for p,a in zip(R[0],np.linspace(0,math.tau,21)[:-1])]
        sheet(P,np.asarray(R),.004,m,{'DEF-thigh.L':.5,'DEF-shin.L':.5},.004,rim,closed=True,rims='t'); dome(P,ce+V((.006,0,0)),.012,(1,0,0),rim,{'DEF-thigh.L':.5,'DEF-shin.L':.5})
    if o.get('greave',1):
        sheet(P,fit(Lg,kn,an,FR,14,28,-180,180,lambda t,a:.011+k+.011*bell(w180(a),14)+.008*bell(t-.95,.04),.19,.97,minr=.040,sm=3),.005,m,SH,.0046,rim,closed=True)
        for t in (.45,.75): sheet(P,fit(Lg,kn,an,FR,3,24,28,332,.019+k,t-.02,t+.02,minr=.04),.005,'leather',SH)
    if o.get('sabaton',1):
        n=8
        for i in range(n):
            y0=.028-i*.034; y1=y0-.046; toe=i>=5; R=[]
            for t in (0,.5,1):
                y=lerp(y0,y1,t); q=(.03-y)/.30; hw=(.046+.010*math.sin(min(1,q*1.2)*math.pi))*(1-.55*max(0,q-.72)/.28)+k*.5; ht=lerp(.105,.034,q**.75)+k*.4+.004*(1-t)
                R.append([(.089-math.sin(a)*hw,y,.006+max(0,math.cos(a))**.8*ht) for a in np.linspace(math.pi/2,-math.pi/2,15)])
            sheet(P,R,.004,m,TO if toe else FT,.0028)
        R=[]   # toe cap
        for t in np.linspace(0,1,5): c=math.cos(t*math.pi/2); R.append([(.089-math.sin(a)*(.030*c+k*.5*c+.001),-.250-.040*math.sin(t*math.pi/2),.006+max(0,math.cos(a))**.8*(.040+k*.4)*c) for a in np.linspace(math.pi/2,-math.pi/2,15)])
        sheet(P,R,.003,m,TO)
        R=[[(.089-math.sin(a)*(.046+k*.4),.045+math.cos(a)*(.052+k*.4),.004+t*.115) for a in np.linspace(-1.7,1.7,15)] for t in np.linspace(0,1,5)]; sheet(P,np.asarray(R)[:, ::-1],.004,m,FT,.003)

def mail(P,B,o):
    """Mail shirt: skirt, sleeves and collar."""
    k=o.get('bulk',0); m=o.get('mail_m','mail')
    W=lambda p:(lambda q,s:{H:q,('DEF-thigh.L' if p.x>0 else 'DEF-thigh.R'):(1-q)*s,('DEF-thigh.R' if p.x>0 else 'DEF-thigh.L'):(1-q)*(1-s)})(lerp(.12,1,(p.z-o.get('skirt',.70))/.32),lerp(.5,1,abs(p.x)/.07))
    lo=o.get('skirt',.70); G=fit(B['hip'],(0,.01,lo),(0,.01,1.06),FR,14,56,-180,180,lambda t,a:.016+k+.022*(1-t)+.006*(1-t)*math.sin(math.radians(a)*9),0,1,minr=.115,sm=5)
    for c in range(56): G[0,c,2]+=.012*math.sin(c*1.9)+(.02*math.sin(c*.7) if o.get('ragged') else 0)
    sheet(P,G,.006,m,W,closed=True,wear_edge=.2)
def mail_sleeve(P,B,o):
    k=o.get('bulk',0)*.5; sheet(P,fit(B['arm'],(.192,.065,1.441),(.466,.07,1.441),UP,10,24,-180,180,lambda t,a:.007+k+.005*t,.02,o.get('sleeve',.98),minr=.05,sm=3),.004,o.get('mail_m','mail'),{'DEF-upper_arm.L':1.0},closed=True,wear_edge=.2)
    if o.get('sleeve',.98)>.9: sheet(P,fit(B['arm'],(.40,.065,1.441),(.56,.07,1.441),UP,8,20,-180,180,.006+k,0,1,minr=.045,sm=3),.003,o.get('mail_m','mail'),lambda p:{'DEF-upper_arm.L':1-lerp(0,1,(p.x-.435)/.06),'DEF-forearm.L':lerp(0,1,(p.x-.435)/.06)},closed=True,wear_edge=0)

HC=V((0,-.012,1.665))
def helm_grid(prof,rows,cols,a0=-180,a1=180,closed=True,extra=lambda z,a:0):
    """prof: list of (z, rx, ry_front, ry_back)"""
    z=[p[0] for p in prof]; G=np.zeros((rows,cols,3))
    for r in range(rows):
        zz=lerp(z[0],z[-1],r/(rows-1)); rx,rf,rb=[np.interp(zz,z,[p[i] for p in prof]) for i in (1,2,3)]
        for c in range(cols):
            a=math.radians(a0+(a1-a0)*c/(cols if closed else cols-1)); e=extra(zz,math.degrees(w180r(a))); f=math.cos(a); G[r,c]=(HC.x+math.sin(a)*(rx+e*.6),HC.y-f*((rf if f>0 else rb)+e),zz)
    return G
HW={HD:1.0}
def helm_knight(P,o):
    m=o.get('plate','plate'); rim=o.get('rim','trim')
    comb=lambda z,a:(.016*bell(a,9)+.016*bell(abs(a)-180,9))*lerp(0,1,(z-1.66)/.07)
    prof=[(1.690,.104,.128,.122),(1.72,.102,.122,.121),(1.75,.094,.110,.112),(1.78,.078,.088,.094),(1.80,.060,.066,.072),(1.818,.036,.038,.044),(1.828,.004,.004,.004)]
    sheet(P,helm_grid(prof,14,48,extra=comb),.005,m,HW,.0055,rim,closed=True,rims='b')
    back=[(1.525,.112,.13,.142),(1.555,.100,.12,.122),(1.60,.100,.12,.114),(1.70,.104,.126,.121)]
    sheet(P,helm_grid(back,9,34,72,288,False),.005,m,HW,.005,rim,rims='blr')
    snout=lambda z,a:.034*bell(a,30)*bell(z-1.612,.052)+.010*bell(a,7)*bell(z-1.62,.07)
    vis=[(1.520,.098,.112,.12),(1.55,.103,.122,.12),(1.60,.108,.130,.12),(1.64,.109,.133,.12),(1.665,.109,.132,.12)]
    G=helm_grid(vis,13,41,-88,88,False,snout); sheet(P,G,.005,m,HW,.005,rim)
    br=helm_grid([(1.683,.110,.137,.12),(1.708,.108,.133,.12)],3,41,-88,88,False,lambda z,a:.008*bell(a,8)); sheet(P,br,.006,m,HW,.004,rim)
    for s in (-1,1):
        dome(P,(s*.112,HC.y+.004,1.672),.017,(s,0,0),rim,HW)
        for i in range(3):
            for j in range(4):   # breath holes
                c=int(20+s*(5+j*2.2)); r=3+i*2; q=V(G[r,c]); n=(V(G[r,c+1])-V(G[r,c])).cross(V(G[r+1,c])-V(G[r,c])).normalized(); ring_=[q+n*.0012+x for x in ring((0,0,0),.0042,.0042,7,n.orthogonal(),n.cross(n.orthogonal()))]
                P.add(ring_,[tuple(range(7))],'dark',HW)
    loft(P,[ring((0,-.012,z),rx,ry,20) for z,rx,ry in ((1.50,.070,.080),(1.56,.088,.106),(1.62,.092,.112),(1.70,.092,.114),(1.74,.082,.1))],'dark',HW)
    if o.get('eyes'): 
        for s in (-1,1): dome(P,(s*.036,-.122,1.674),.0085,(0,-1,0),'glow',HW)
    if o.get('plume'):
        random.seed(5)
        for i in range(70):
            t=random.random(); b=V((random.uniform(-.006,.006),lerp(-.09,.10,t),1.80+.022*math.sin(t*math.pi))); L=random.uniform(.16,.34); pts=[b+V((random.uniform(-.02,.02)*q,.75*L*q**1.3,.10*math.sin(q*2.2)-.17*q**2.2)) for q in np.linspace(0,1,7)]; tube(P,pts,.0065,'cloth',lambda p:HW,4,wear=.0,taper=lambda t:1-.8*t)

def helm_kettle(P,o):
    m=o.get('plate','plate')
    prof=[(1.700,.106,.128,.120),(1.74,.103,.121,.114),(1.77,.088,.102,.098),(1.80,.055,.064,.062),(1.815,.02,.024,.022),(1.819,.003,.003,.003)]
    sheet(P,helm_grid(prof,11,40,extra=lambda z,a:.006*bell(a,9)),.004,m,HW,closed=True)
    R=[]
    for t in np.linspace(0,1,5): R.append([(HC.x+math.sin(a)*lerp(.104,.180,t),HC.y-math.cos(a)*lerp(.124,.205,t),1.708-.040*t**1.4+.006*math.sin(a*5+1)*t) for a in np.linspace(-math.pi,math.pi,41)[:-1]])
    sheet(P,np.asarray(R)[::-1],.004,m,HW,.004,None,closed=True,rims='b')
    for s in (-1,1): tube(P,[(s*.103,-.01,1.70),(s*.100,-.03,1.64),(s*.075,-.06,1.575),(0,-.075,1.545)],.006,'leather',HW,5,wear=0)
def coif(P,B,o):
    """Mail hood framing the face."""
    prof=[(1.50,.120,.120,.13),(1.545,.088,.100,.098),(1.60,.092,.112,.108),(1.66,.097,.118,.114),(1.72,.096,.112,.110),(1.76,.080,.090,.092),(1.79,.045,.05,.05),(1.80,.004,.004,.004)]
    G=helm_grid(prof,16,40,42,318,False); sheet(P,G,.004,'mail',lambda p:HW if p.z>1.56 else {NK:.6,S3:.4},.004,'mail',rims='lr')
    G=helm_grid([(1.50,.120,.125,.13),(1.545,.090,.108,.098),(1.585,.090,.124,.1)],6,22,-50,50,False); sheet(P,G,.004,'mail',lambda p:HW if p.z>1.56 else {NK:.6,S3:.4})
    G=helm_grid([(1.735,.098,.116,.11),(1.79,.05,.055,.05)],4,22,-50,50,False); sheet(P,G,.004,'mail',HW)
def hood(P,o):
    prof=[(1.42,.20,.165,.19),(1.48,.150,.135,.15),(1.54,.118,.120,.125),(1.60,.115,.135,.128),(1.68,.118,.150,.140),(1.74,.108,.142,.140),(1.79,.075,.10,.11),(1.825,.03,.03,.05),(1.83,.004,.004,.02)]
    G=helm_grid(prof,18,44,34,326,False,lambda z,a:.006*math.sin(a*.21+z*60)); sheet(P,G,.006,'cloth',lambda p:HW if p.z>1.58 else {S3:lerp(1,0,(p.z-1.45)/.13),HD:lerp(0,1,(p.z-1.45)/.13)},.005,'cloth',rims='lr')
    G=helm_grid([(1.40,.19,.17,.1),(1.46,.16,.15,.1),(1.53,.12,.122,.1)],6,26,-60,60,False,lambda z,a:.006*math.sin(a*.3)); sheet(P,G,.006,'cloth',{S3:1.0})
def helm_exec(P,o):
    """Tall flat-topped great helm with a cross-shaped sight."""
    m=o.get('plate','plate'); rim=o.get('rim','iron')
    keel=lambda z,a:.020*bell(a,16)
    prof=[(1.505,.112,.130,.128),(1.56,.112,.135,.124),(1.655,.116,.140,.126)]; sheet(P,helm_grid(prof,8,44,extra=keel),.006,m,HW,.006,rim,closed=True)
    prof=[(1.678,.117,.142,.127),(1.76,.112,.134,.122),(1.835,.094,.112,.104)]; G=helm_grid(prof,7,44,extra=keel); sheet(P,G,.006,m,HW,.006,rim,closed=True)
    loft(P,[ring((0,-.012,1.834),.093,.108,24),ring((0,-.012,1.848),.07,.08,24),ring((0,-.012,1.852),.01,.01,24)],m,HW,cap=False)
    loft(P,[ring((0,-.012,z),.095,.112,20) for z in (1.51,1.62,1.72,1.80)],'dark',HW)
    box(P,(0,-.167,1.60),(.022,.012,.19),rim,HW,.004); box(P,(0,-.170,1.70),(.022,.012,.20),rim,HW,.004)
    if o.get('eyes'):
        for s in (-1,1): dome(P,(s*.04,-.128,1.667),.0085,(0,-1,0),'glow',HW)
def helm_tyrant(P,o):
    """Vorgan: a crown hammered into a sealed war-helm."""
    m=o['plate']; rim=o['rim']
    comb=lambda z,a:.020*bell(a,10)+.018*bell(abs(a)-180,10)
    prof=[(1.690,.112,.140,.130),(1.73,.108,.132,.126),(1.77,.090,.108,.104),(1.80,.055,.064,.06),(1.815,.004,.004,.004)]; sheet(P,helm_grid(prof,12,44,extra=comb),.007,m,HW,.006,rim,closed=True,rims='b')
    back=[(1.50,.145,.15,.17),(1.55,.118,.14,.135),(1.62,.112,.14,.126),(1.70,.113,.14,.130)]; sheet(P,helm_grid(back,9,34,66,294,False),.007,m,HW,.006,rim)
    # jaw plates split by a vertical slot
    for s in (-1,1):
        G=helm_grid([(1.49,.112,.120,.1),(1.54,.116,.142,.1),(1.60,.120,.155,.1),(1.655,.120,.150,.1)],10,20,6 if s>0 else -88,88 if s>0 else -6,False,lambda z,a:.030*bell(a,26)*bell(z-1.585,.06)); sheet(P,G,.007,m,HW,.0055,rim)
        for j in range(4):
            q=V(G[2+j*2,9 if s>0 else 10]); box(P,q,(.055,.012,.0065),'dark',HW,.001,Matrix.Rotation(s*math.radians(40),3,'Z'),wear=0)
        dome(P,(s*.042,-.128,1.674),.012,(0,-1,0),'glow',HW)
        G=[[(s*(.02+.10*t),-.150+.06*t*t-.012*(1-u),1.688+.026*u+.028*t) for t in (np.linspace(0,1,8) if s>0 else np.linspace(1,0,8))] for u in np.linspace(0,1,4)]; sheet(P,G,.012,m,HW,.004,rim)
    loft(P,[ring((0,-.012,z),rx,ry,20) for z,rx,ry in ((1.48,.09,.10),(1.58,.098,.118),(1.68,.098,.12),(1.74,.08,.1))],'dark',HW)
    R=[[(HC.x+math.sin(a)*(.120+.006*t),HC.y-math.cos(a)*(.147+.006*t),1.715+.034*t) for a in np.linspace(-math.pi,math.pi,45)[:-1]] for t in (0,.5,1)]; sheet(P,R,.010,'gold',HW,.005,'gold',closed=True)
    for i in range(11):
        a=i/11*math.tau; big=i%2==0; h=.17 if i==0 else (.13 if big else .075); b=V((math.sin(a)*.126,HC.y-math.cos(a)*.153,1.742)); out=V((math.sin(a),-math.cos(a),0)); tn=V((math.cos(a),math.sin(a),0)); w=.026 if big else .018
        R=[]
        for t in np.linspace(0,1,6): q=b+out*(.030*t*t)+V((0,0,h*t)); ww=w*(1-t)**.75*(1+.35*math.sin(t*math.pi))+.0008; R.append([q+tn*ww,q+out*.007*(1-t*.8),q-tn*ww,q-out*.007*(1-t*.8)])
        loft(P,R,'gold',HW,smooth=False,wear=.6)

def rags(P,B,o):
    """Torn tunic hanging from the waist, ragged at the hem."""
    lo=o.get('rag_z',.62); W=lambda p:(lambda q,s:{H:q,('DEF-thigh.L' if p.x>0 else 'DEF-thigh.R'):(1-q)*s,('DEF-thigh.R' if p.x>0 else 'DEF-thigh.L'):(1-q)*(1-s)})(lerp(.1,1,(p.z-lo)/.36),lerp(.5,1,abs(p.x)/.08))
    random.seed(o.get('seed',1)); jag=[random.random()**2*(.03 if o.get('smooth_hem') else .20) for _ in range(60)]
    G=fit(B['hip'],(0,.01,lo),(0,.01,1.08),FR,14,60,-180,180,lambda t,a:.014+.05*(1-t)+.012*(1-t)*math.sin(math.radians(a)*7+1),lambda a:jag[int((a+180)/6)%60]*1.6,1,minr=.115,sm=2); sheet(P,G,.003,'cloth',W,closed=True,wear_edge=1)
    G=fit(B['torso'],(0,0,1.03),(0,0,1.47),FR,14,44,-180,180,lambda t,a:.010+.004*math.sin(a*.12+t*9),0,lambda a:lerp(.80,.97,abs(abs(w180(a))-90)/50),minr=.08,sm=3); sheet(P,G,.003,'cloth',torso_w,closed=True)
def tabard(P,B,o):
    """Surcoat panel on the chest; the hanging part is simulated in-game."""
    k=o.get('bulk',0); G=fit(B['torso'],(0,0,1.04),(0,0,1.47),FR,14,15,-34,34,lambda t,a:.052+k+(.016+.030*bell(t-.42,.33))*(1+o.get('ridge',0))*bell(w180(a),30),0,lambda a:.93+.05*abs(a)/34,minr=.09,sm=4); sheet(P,G,.003,o.get('tab_m','cloth'),torso_w)

def body_part(keep,o,arm):
    b=keep['body']; me=b.data
    names={g.index:g.name for g in b.vertex_groups}; bm=bmesh.new(); bm.from_mesh(me); dl=bm.verts.layers.deform.active; kill=[]
    hide=o.get('hide',())
    for v in bm.verts:
        g=max(v[dl].items(),key=lambda x:x[1],default=(None,0))[0]; n=names.get(g,'')
        if any(n.startswith(h) for h in hide): kill.append(v)
    bmesh.ops.delete(bm,geom=kill,context='VERTS')
    if o.get('gaunt'):   # starve the body: pull skin toward the bones
        bm.normal_update()
        for v in bm.verts:
            z=v.co.z; amt=.011*(1 if abs(v.co.x)>.2 or z<.9 else .7)+(.010*bell(z-1.62,.05)*bell(abs(v.co.x)-.055,.03) if abs(v.co.x)<.1 else 0); v.co-=v.normal*amt*o['gaunt']
    bm.to_mesh(me); bm.free()
    for i,s in enumerate(b.material_slots):
        s.material=mat(o.get('body_skin','skin') if s.material and s.material.name.startswith('Skin') else o.get('body_cloth','leather'))
    for ca in list(me.color_attributes): me.color_attributes.remove(ca)
    ca=me.color_attributes.new('Color','BYTE_COLOR','POINT')
    for i in range(len(me.vertices)): ca.data[i].color_srgb=(.85,.0,.5,1)
    me.color_attributes.active_color=ca; b.name='Body'; return b

SPEC={
 'knight':dict(parts='mail sleeve cuirass fauld belt gorget pauldron arm leg helm_knight',eyes=0,plume=1,haute=0,hide=('DEF-head','DEF-neck'),body_skin='leather',body_cloth='mail',skirt=.70),
 'soldier':dict(parts='mail sleeve cuirass belt gorget arm leg helm_kettle coif rags',rim='plate',gaunt=1,couter=0,rerebrace=0,poleyn=1,cuisse=0,sabaton=0,gauntlet=0,sleeve=.95,rag_z=.60,skirt=.74,ragged=1,body_cloth='cloth',seed=3),
 'thrall':dict(parts='rags hood belt',gaunt=1.5,rag_z=.50,body_cloth='cloth',seed=9,pouch=0),
 'maren':dict(parts='rags hood sleeve belt',gaunt=.35,rag_z=.13,smooth_hem=1,sleeve=.97,mail_m='cloth',body_cloth='cloth',seed=4,pouch=1),
 'crossbow':dict(parts='mail sleeve belt gorget arm leg helm_kettle rags coif',rim='plate',gaunt=1,couter=1,rerebrace=0,poleyn=0,cuisse=0,sabaton=0,gauntlet=0,sleeve=.7,rag_z=.55,body_cloth='cloth',seed=5,ragged=1),
 'executioner':dict(parts='mail sleeve cuirass fauld belt gorget pauldron arm leg helm_exec tabard',bulk=.020,rim='iron',plate='iron',pauldron=1.22,p_lames=5,spikes=0,eyes=1,hide=('DEF-head','DEF-neck'),body_skin='leather',body_cloth='mail',skirt=.60,tasset=1.2),
 'castellan':dict(parts='mail sleeve cuirass fauld belt gorget pauldron arm leg tabard',bulk=.028,rim='gold',plate='plate',pauldron=1.32,p_lames=5,haute=.7,hide=('DEF-head','DEF-neck','DEF-jaw','DEF-eye'),body_skin='leather',body_cloth='mail',skirt=.58,tasset=1.35,ridge=.6),
 'vorgan':dict(parts='mail sleeve cuirass fauld belt gorget pauldron arm leg helm_tyrant',bulk=.062,rim='gold',plate='iron',pauldron=1.72,p_lames=6,haute=1.15,spikes=5,spike_len=.17,couter_s=1.35,gaunt_s=1.35,hide=('DEF-head','DEF-neck','DEF-jaw','DEF-eye'),body_skin='leather',body_cloth='mail',skirt=.55,tasset=1.55,lames=5,ridge=.9,pouch=0),
}
def make(name,prev=None):
    random.seed(7); o=SPEC[name]; arm_o,keep=load_body(); body=keep['body']
    B=dict(torso=region_bvh(body,('DEF-spine','DEF-hips','DEF-breast','DEF-shoulder')),hip=region_bvh(body,('DEF-hips','DEF-spine.001','DEF-thigh')),arm=region_bvh(body,('DEF-upper_arm.L','DEF-forearm.L','DEF-hand.L')),leg=region_bvh(body,('DEF-thigh.L','DEF-shin.L')),
      bones={b.name:(b.head_local.copy(),b.tail_local.copy()) for b in arm_o.data.bones})
    P=Part(); L=Part(); parts=o['parts'].split(); shed=Part()
    for p in parts:
        if p in ('cuirass','fauld','belt','gorget','mail','rags','tabard','coif'): globals()[p](P,B,o)
        elif p in ('hood',) or p.startswith('helm_'): globals()[p](P,o)
        elif p=='sleeve': mail_sleeve(L,B,o)
        elif p=='pauldron':
            if name=='vorgan': pauldron(shed,o)
            else: pauldron(L,o)
        elif p in ('arm','leg'): globals()[p](L,B,o)
    R=L.mirrored(); P.join(L); P.join(R)
    if name in ('soldier','crossbow','thrall','vorgan','executioner','castellan'): noise_disp(P,.004 if name!='vorgan' else .005,9,3)
    out=[arm_o]
    if 'hair' in keep: bpy.data.objects.remove(keep['hair'])
    out.append(body_part(keep,o,arm_o)); out.append(build(P,'Armour',arm_o))
    if shed.v:
        noise_disp(shed,.005,9,3); out.append(build(shed,'PauldronL',arm_o)); out.append(build(shed.mirrored(),'PauldronR',arm_o))
    print('BUILT',name,{x.name:(len(x.data.vertices),len(x.data.polygons)) for x in out if x.type=='MESH'})
    if prev: preview(f'{prev}/{name}',((0,3),(38,8),(180,5)))
    export(f'{ROOT}/assets/char/built/{name}.glb',out); bpy.ops.wm.save_as_mainfile(filepath=f'{ROOT}/art/blend/{name}.blend',compress=True)

if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []; pv=None
    if '--preview' in a: i=a.index('--preview'); pv=a[i+1]; a=a[:i]+a[i+2:]
    for n in (a or SPEC): make(n,pv)
