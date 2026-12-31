"""Synthesises the big sounds (thunder, stomps, roars, bells, doors, weather) and renders the score.
Run inside Blender for its OGG encoder: blender -b --factory-startup -P make_audio.py -- vsco_dir out_sfx out_music [names]
Instruments: VSCO-2 CE (CC0)."""
import sys,os,wave,re,numpy as np
A=sys.argv[sys.argv.index('--')+1:]; V,OS,OM=A[:3]; only=set(A[3:]); SR=44100; R=np.random.default_rng(7); TAU=2*np.pi
def rd(f):
    w=wave.open(f'{V}/{f}','rb'); n=w.getnframes(); c=w.getnchannels(); b=w.getsampwidth(); d=w.readframes(n); sr=w.getframerate()
    if b==3: a=np.frombuffer(d,'u1').reshape(-1,3); a=((a[:,0].astype('i4')<<8)|(a[:,1].astype('i4')<<16)|(a[:,2].astype('i4')<<24))/2**31
    elif b==2: a=np.frombuffer(d,'<i2')/32768
    else: a=np.frombuffer(d,'<i4')/2**31
    a=a.reshape(-1,c).astype('f4'); a=a if c==2 else np.repeat(a[:,:1],2,1)
    if sr!=SR: a=rs(a,sr/SR)
    return a
def rs(a,r):
    n=int(len(a)/r); x=np.arange(n)*r; i=np.minimum(x.astype(int),len(a)-2); f=(x-i)[:,None].astype('f4'); return a[i]*(1-f)+a[i+1]*f
def filt(a,lo=0,hi=1e9,sl=2.0):
    n=len(a); m=1<<int(np.ceil(np.log2(n+1))); F=np.fft.rfft(a,m,axis=0); q=np.fft.rfftfreq(m,1/SR); g=1/(1+(q/hi)**(2*sl)); 
    if lo>0: g=g*(1-1/(1+(q/lo)**(2*sl)))
    return np.fft.irfft(F*(g[:,None] if a.ndim>1 else g),m,axis=0)[:n].astype('f4')
def conv(a,ir):
    n=len(a)+len(ir)-1; m=1<<int(np.ceil(np.log2(n))); return np.fft.irfft(np.fft.rfft(a,m,axis=0)*np.fft.rfft(ir,m,axis=0),m,axis=0)[:n].astype('f4')
def verb(t=3.5,damp=3200,pre=.03,seed=1):
    q=np.random.default_rng(seed); n=int(t*SR); x=np.arange(n)/SR; a=q.standard_normal((n,2)).astype('f4'); lo=filt(a,120,damp*.45); hi=filt(a,120,damp*2)
    e=lo*np.exp(-x*6.0/t)[:,None]+hi*np.exp(-x*13/t)[:,None]*.7; e=np.concatenate([np.zeros((int(pre*SR),2),'f4'),e]); return (e/np.sqrt((e**2).sum(0))).astype('f4')
HALL=verb(); CAVE=verb(5.0,2200,.05,2)
def noise(t,ch=2): return R.standard_normal((int(t*SR),ch)).astype('f4')
def tl(t): return (np.arange(int(t*SR))/SR).astype('f4')
def norm(a,p=.9): return a*(p/max(1e-6,np.abs(a).max()))
def fade(a,i=.003,o=.05):
    n=int(i*SR); m=int(o*SR); a=a.copy(); a[:n]*=np.linspace(0,1,n)[:,None]; a[-m:]*=np.linspace(1,0,m)[:,None]; return a
def loopify(a,x=2.0):   # crossfade the tail into the head
    n=int(x*SR); h=a[:-n].copy(); k=np.sqrt(np.linspace(0,1,n))[:,None]; h[:n]=h[:n]*k+a[-n:]*np.sqrt(1-np.linspace(0,1,n))[:,None]; return h
import aud
def save(d,n,a,br=128000,p=.9):
    a=np.ascontiguousarray(norm(a,p).astype('f4')); f=f'{d}/{n}.ogg'
    if os.path.exists(f): os.remove(f)
    aud.Sound.buffer(a,SR).write(f,SR,2,aud.FORMAT_S16,aud.CONTAINER_OGG,aud.CODEC_VORBIS,br); print('wrote',n,round(len(a)/SR,1),flush=True)
def st(x): return np.repeat(x[:,None],2,1).astype('f4')
FILES=sorted(os.listdir(V))
def fnd(p): 
    r=[f for f in FILES if re.search(p,f)]; assert r,p; return r
# ------------------------------------------------------------------ sfx
def boom(t=1.4,f0=95,f1=34,d=5.0,dirt=.5):
    x=tl(t); ph=np.cumsum(f1+(f0-f1)*np.exp(-x*18))/SR*TAU; b=np.tanh(np.sin(ph)*2.2)*np.exp(-x*d); n=filt(noise(t),60,900)*np.exp(-x*9)[:,None]; c=filt(noise(t),900,6000)*np.exp(-x*32)[:,None]; return st(b)+n/np.abs(n).max()*dirt+c/np.abs(c).max()*dirt*.6
def sfx():
    J={}
    def slam(): a=boom(1.6,110,38,4.5,.8); r=filt(noise(1.6),300,3500)*(np.exp(-tl(1.6)*5)*(R.random(int(1.6*SR))>.9992).cumsum()%2)[:,None]*0; return a+conv(a,HALL)[:len(a)]*.35
    J['slam']=slam
    J['stomp']=lambda: (lambda a:a+conv(a,HALL)[:len(a)]*.3)(boom(1.1,80,30,6,.45))
    def collapse():
        t=3.6; x=tl(t); a=boom(t,70,28,2.0,.4); r=np.zeros_like(a)
        for i in range(60): s=int((R.random()**1.7)*2.6*SR); L=int(R.uniform(.05,.25)*SR); g=filt(noise(L/SR+.001),R.uniform(150,500),R.uniform(900,3500))[:L]*np.exp(-np.arange(L)/L*6)[:,None]; r[s:s+L]+=g*R.uniform(.3,1)*np.exp(-s/SR*.8)
        return a+r*.9+filt(noise(t),80,700)*(np.exp(-x*1.4)*.35)[:,None]
    J['collapse']=collapse
    def smash():
        t=1.3; a=np.zeros((int(t*SR),2),'f4')
        for i in range(26): s=int((R.random()**2.4)*.7*SR); f=R.uniform(180,1100); L=int(R.uniform(.04,.16)*SR); y=np.arange(L)/SR; g=(np.sin(TAU*f*y)+.5*np.sin(TAU*f*2.7*y))*np.exp(-y*R.uniform(30,70)); p=R.random(); a[s:s+L]+=np.stack([g*p,g*(1-p)],1)*(1-s/SR)
        return a+filt(noise(t),400,5000)*np.exp(-tl(t)*16)[:,None]*.5
    J['smash']=smash
    def stone(): a=boom(.35,240,120,16,.9); return filt(a,100,3000)
    J['stone_drop']=stone
    def ring(fs,t,d,at=.001): x=tl(t); a=sum(np.sin(TAU*f*x+R.random()*6)*g*np.exp(-x*d*(1+i*.5)) for i,(f,g) in enumerate(fs)); return st(a*np.minimum(1,x/at))
    def parry(): a=ring([(1870,1),(2790,.8),(4310,.7),(5630,.5),(7420,.35),(1240,.5)],1.6,3.4); b=filt(noise(1.6),2500,12000)*np.exp(-tl(1.6)*45)[:,None]*.8; c=boom(1.6,160,70,14,.2)*.5; a=a*.7+b+c; return a+conv(a,HALL)[:len(a)]*.5
    J['parry']=parry
    J['ting']=lambda: ring([(2640,1),(3960,.5),(6600,.3)],.9,6)
    J['pickup']=lambda: (lambda a:a+conv(a,HALL)[:len(a)]*.7)(np.concatenate([ring([(587,1),(880,.7),(1174,.4)],1.8,2.6,.01)]))
    def ignite(): x=tl(1.1); e=np.minimum(1,x/.07)*np.exp(-x*3.6); return filt(noise(1.1),90,1800)*e[:,None]+filt(noise(1.1),2000,9000)*(e**2*(R.random(len(x))>.985))[:,None]*2.2
    J['ignite']=ignite
    def charge(): x=tl(1.0); a=np.sin(TAU*np.cumsum(70+160*x**2)/SR)*x; n=filt(noise(1),200,1800)*(x**2)[:,None]; return fade(st(a)*.6+n*.7,.01,.12)
    J['charge']=charge
    def heart(): a=np.zeros((int(.8*SR),2),'f4'); b=boom(.3,70,42,16,.05); a[:len(b)]+=b; s=int(.24*SR); a[s:s+len(b)]+=b*.7; return filt(a,20,160)
    J['heart']=heart
    def growl(t=.9,f=62,seed=0):
        x=tl(t); j=np.interp(x,np.linspace(0,t,40),R.uniform(.8,1.25,40)); ph=np.cumsum(f*j*(1+.25*np.sin(x*7)))/SR; saw=2*(ph%1)-1; sub=2*((ph*.5)%1)-1; a=st(np.tanh((saw+sub*.8)*2)); n=noise(t)*.5*(.5+.5*np.sin(TAU*ph*1.0))[:,None]; a=a+n
        o=sum(filt(a,c*.75,c*1.3)*g for c,g in [(260,1),(620,.8),(1150,.5),(2500,.2)]); e=np.sin(np.pi*np.minimum(1,x/t))**.6; o=o*e[:,None]; return norm(o)
    J['growl_1']=lambda: growl(.8,68); J['growl_2']=lambda: growl(1.05,57); J['growl_3']=lambda: growl(.6,80)
    def roar(): a=rs(growl(2.6,58),.82); b=rs(growl(2.6,41),.7)[:len(a)]; b=np.pad(b,((0,max(0,len(a)-len(b))),(0,0)))[:len(a)]; a=np.tanh((a+b)*2.0); return a*.8+conv(a,CAVE)[:len(a)]*.7
    J['roar']=roar
    def thunder():
        t=8.0; x=tl(t); a=filt(noise(t),25,260)*np.interp(x,[0,.1,.5,1.2,1.8,3,5,8],[0,1,.5,.9,.45,.5,.2,0])[:,None]; c=filt(noise(t),300,5000)*np.exp(-x*5)[:,None]*.35; return norm(a)*1.0+norm(c)*.4
    J['thunder_1']=thunder; J['thunder_2']=lambda: filt(thunder(),20,420)
    def wind(): t=26; x=tl(t); a=np.zeros((len(x),2),'f4'); 
    def wind_(lo,hi,seed):
        t=26; x=tl(t); a=filt(noise(t),lo,hi); m=np.interp(x,np.linspace(0,t,18),R.uniform(.35,1,18)); b=filt(noise(t),hi*.8,hi*1.25,4)*np.interp(x,np.linspace(0,t,22),R.uniform(0,1,22)**3)[:,None]; return loopify(norm(a)*m[:,None]+norm(b)*.35,4)
    J['wind']=lambda: wind_(120,480,1); J['wind_hall']=lambda: wind_(60,260,2)
    def rain(): t=22; a=filt(noise(t),900,9000)*.5+filt(noise(t),150,700)*.35; d=np.zeros((int(t*SR),2),'f4'); s=(R.random((int(t*SR),2))>.99955)*R.uniform(.3,1,(int(t*SR),2)); k=np.exp(-np.arange(500)/70)*np.sin(np.arange(500)*.35); d=conv(s.astype('f4'),st(k))[:len(d)]; return loopify(norm(a)*.7+norm(d)*.5,3)
    J['rain']=rain
    def drip(): t=20; a=np.zeros((int(t*SR),2),'f4')
    def drips():
        t=24; a=np.zeros((int(t*SR),2),'f4')
        for i in range(20): s=int(R.random()*(t-.4)*SR); f=R.uniform(700,1900); L=int(.12*SR); y=np.arange(L)/SR; g=np.sin(TAU*np.cumsum(f*(1+y*5))/SR)*np.exp(-y*38)*R.uniform(.2,1); p=R.random(); a[s:s+L]+=np.stack([g*p,g*(1-p)],1)
        a=conv(a,CAVE)[:len(a)]*1.6+a*.3; return loopify(norm(a)+wind_(50,160,3)[:1].mean()*0,2)
    J['drips']=drips
    def insects(): t=20; x=tl(t); a=noise(t)*0; return a
    def fire(): t=9; a=filt(noise(t),60,900)*(.7+.3*np.interp(tl(t),np.linspace(0,t,60),R.random(60)))[:,None]; s=(R.random((int(t*SR),1))>.9997)*R.uniform(.3,1,(int(t*SR),1)); k=np.exp(-np.arange(400)/60)*R.standard_normal(400); c=conv(np.repeat(s,2,1).astype('f4'),st(k)); return loopify(norm(a)*.55+norm(c[:len(a)])*.7,1)
    J['fire']=fire
    def grind(t,lo,hi,rough): x=tl(t); m=np.interp(x,np.linspace(0,t,int(t*rough)),R.uniform(.2,1,int(t*rough))); a=filt(noise(t),lo,hi)*m[:,None]; return fade(norm(a),.15,.5)
    def door(): a=grind(5.5,40,320,26); c=grind(5.5,300,1400,60)*.35; cr=np.zeros_like(a); x=tl(5.5); f=95+30*np.sin(x*1.3)+18*np.sin(x*3.7); ph=np.cumsum(f)/SR; cr=st(np.tanh((2*(ph%1)-1)*3)); cr=filt(cr,350,1700)*np.interp(x,np.linspace(0,5.5,50),R.random(50)**2)[:,None]; a=a+c+norm(cr)*.45; e=boom(5.5,60,30,3,.4); a+=np.roll(e,int(4.7*SR),0)*(x>4.7)[:,None]; return a+conv(a,CAVE)[:len(a)]*.7
    J['door_great']=door
    J['gate']=lambda: grind(3.2,120,900,40)+norm(sum(np.roll(np.pad(ring([(420,1),(910,.7),(1630,.4)],.25,18),((0,int(3.2*SR)-int(.25*SR)),(0,0))),int(k*.21*SR),0) for k in range(14)))*.8
    def drag(): t=4.0; a=grind(t,900,6000,70)*.6+grind(t,120,700,50); r=ring([(630,1),(1410,.6),(2350,.5)],t,.0); m=np.interp(tl(t),np.linspace(0,t,120),R.random(120)**2)[:,None]; return loopify(a+norm(r*m)*.18,.6)
    J['drag']=drag
    def bell(): 
        t=9; x=tl(t); f=108; P=[(.5,.7,.35),(1,1,.45),(1.19,.8,.6),(1.5,.5,.8),(2,.9,.7),(2.52,.35,1.2),(3.01,.4,1.6),(4.1,.25,2.4),(5.4,.15,3.5)]; a=sum(np.sin(TAU*f*r*x*(1+0*x)+i)*g*np.exp(-x*d) for i,(r,g,d) in enumerate(P)); b=np.stack([a,a*(1+.0*x)],1).astype('f4'); b+=filt(noise(t),800,4000)*np.exp(-x*40)[:,None]*.3; return norm(b)+norm(conv(norm(b),CAVE)[:len(b)])*.5
    J['bell']=bell
    J['chain']=lambda: sum(np.roll(np.pad(ring([(R.uniform(1400,2600),1),(R.uniform(3000,5000),.6)],.12,30),((0,int(1.0*SR)-int(.12*SR)),(0,0))),int(R.random()*.8*SR),0)*R.uniform(.3,1) for k in range(16))
    def molten(): a=boom(3,50,26,1.4,.4); n=filt(noise(3),80,1600)*(np.minimum(1,tl(3)/.2)*np.exp(-tl(3)*1.2))[:,None]; return norm(a)+norm(n)*.8
    J['molten']=molten
    J['shock']=lambda: (lambda a:a+conv(a,CAVE)[:len(a)]*.8)(boom(2.4,130,26,2.4,.7))
    for n,f in J.items():
        if only and n not in only: continue
        a=f(); a=fade(a) if n not in('wind','wind_hall','rain','drips','fire','drag') else a; save(OS,n,a,112000)
if 'music' not in only: sfx()
# ------------------------------------------------------------------ score
NN={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def midi(s): m=re.match(r'([A-G])(#|b)?(-?\d)',s); return NN[m[1]]+{'#':1,'b':-1,None:0}[m[2]]+12*(int(m[3])+1)
INST={'vla':'Viola_Section__susvib','vlc':'Cello_Section__susvib','vlcs':'Cello_Section__spic','vlct':'Cello_Section__trem','vlas':'Viola_Section__spic','vln':'Violin_Section__susVib','vlns':'Violin_Section__Spic','vlnt':'Violin_Section__Trem','tbn':'Tenor_Trombone__sus','hn':'F_Horn__sus','cbs':'Solo_Contrabass__Spic','cb':'Solo_Contrabass__SusVib','tuba':'Tuba__sus'}
PAN={'vln':-.35,'vlns':-.4,'vlnt':-.35,'vla':.1,'vlas':.15,'vlc':.35,'vlcs':.35,'vlct':.35,'cb':.45,'cbs':.45,'hn':-.25,'tbn':.3,'tuba':.2}
TBL={};CACHE={}
def table(i):
    if i not in TBL:
        T=[]
        for f in FILES:
            if INST[i] in f:
                m=re.search(r'_([A-G]#?-?\d)(?:_|\.)(.*)',f.split('__')[-1])
                if m: v=re.search(r'v(\d)',m[2]); T.append((midi(m[1])+12,int(v[1]) if v else 1,f))
        TBL[i]=T
    return TBL[i]
def note(i,n,dur,vel=.7,rel=.35,att=0.0):
    T=table(i); vs=sorted({v for _,v,_ in T}); want=vs[min(len(vs)-1,int(vel*len(vs)))]; k,_,f=min(T,key=lambda t:(abs(t[0]-n)+ (0 if t[1]==want else 2.5)))
    key=(f,n)
    if key not in CACHE:
        a=rd(f); e=np.abs(a).max(1); s=int(np.argmax(e>e.max()*.03)); a=a[max(0,s-200):]; a=a/np.sqrt((a[int(.05*SR):int(1.2*SR)]**2).mean()+1e-9)*.12 if not i.endswith('s') else a/e.max()*.7
        CACHE[key]=rs(a,2**((n-k)/12))
    a=CACHE[key]; L=int((dur+rel)*SR)
    if len(a)<L and not i.endswith('s'):   # extend the sustain with a crossfaded loop
        lo=int(.8*SR); hi=min(len(a)-int(.5*SR),int(3.2*SR)); hi=max(hi,lo+int(.6*SR)); hi=min(hi,len(a)-1); seg=a[lo:hi]; x=min(int(.35*SR),len(seg)//3); out=a[:hi].copy()
        while len(out)<L+x: k2=np.linspace(0,1,x)[:,None]; out[-x:]=out[-x:]*np.sqrt(1-k2)+seg[:x]*np.sqrt(k2); out=np.concatenate([out,seg[x:]])
        a=out
    a=a[:L].copy(); r=min(int(rel*SR),len(a)); a[-r:]*=(np.linspace(1,0,r)**1.6)[:,None]
    if att>0: q=min(int(att*SR),len(a)); a[:q]*=(np.linspace(0,1,q)**1.3)[:,None]
    p=PAN[i]; a=a*np.array([np.sqrt((1-p)/2),np.sqrt((1+p)/2)],'f4')*1.41; return a*(.25+.75*vel)
def hit(p,g=1.0,r=1.0):
    k=('h',p,r)
    if k not in CACHE: a=rd(fnd(p)[0]); a=a/np.abs(a).max(); CACHE[k]=rs(a,r) if r!=1 else a
    return CACHE[k]*g
GD='EthnicLargeMallet_hit_'
class Piece:
    def __init__(s,bpm,beats): s.b=60/bpm; s.n=int(beats*s.b*SR); s.a=np.zeros((s.n+int(9*SR),2),'f4'); s.beats=beats
    def add(s,x,a,g=1.0): i=max(0,int(x*s.b*SR)); a=a[:len(s.a)-i]; s.a[i:i+len(a)]+=a*g
    def n_(s,i,x,p,d,v=.7,g=1.0,**k): s.add(x+R.normal(0,.006),note(i,midi(p) if isinstance(p,str) else p,d*s.b,v,**k),g)
    def ch(s,i,x,ps,d,v=.7,g=1.0,**k):
        for p in ps.split(): s.n_(i,x,p,d,v,g,**k)
    def voice(s,x,ps,d,g=.2,vow='a'):   # synthetic choir: detuned saws through vowel formants
        t=tl(d*s.b+1.2); env=np.minimum(1,t/1.3)*np.minimum(1,(t[-1]-t)/1.1); o=np.zeros((len(t),2),'f4')
        for p in ps.split():
            f=440*2**((midi(p)-69)/12)
            for c in range(6): v=1+.004*np.sin(TAU*(4.6+c*.17)*t+c)+R.normal(0,.003); ph=np.cumsum(f*v)/SR+R.random(); w=(2*(ph%1)-1).astype('f4'); q=.5+.4*np.sin(c*2.1); o+=np.stack([w*q,w*(1-q)],1)
        F={'a':[(730,1),(1090,.6),(2440,.22)],'o':[(480,1),(820,.55),(2400,.08)],'u':[(320,1),(700,.3),(2300,.05)]}[vow]; y=sum(filt(o,c*.82,c*1.2,1.6)*h for c,h in F); s.add(x,y/np.abs(y).max()*env[:,None],g)
    def organ(s,x,ps,d,g=.12):
        t=tl(d*s.b+.5); e=np.minimum(1,t/.12)*np.minimum(1,(t[-1]-t)/.4); o=0
        for p in ps.split():
            f=440*2**((midi(p)-69)/12)
            for r,h in [(.5,.7),(1,1),(2,.6),(3,.3),(4,.35),(6,.12),(8,.12)]: o=o+np.sin(TAU*f*r*t*(1+R.normal(0,.0006))+R.random()*6)*h
        s.add(x,st(o/np.abs(o).max()*e),g)
    def done(s,name,wet=.38,ir=None,loop=True,p=.82,br=136000):
        a=s.a; w=conv(a,HALL if ir is None else ir)[:len(a)]; a=a+w*wet
        if loop: h=a[:s.n].copy(); tail=a[s.n:]; h[:len(tail)]+=tail[:s.n]; a=h
        a=filt(a,28,15000); r=np.sqrt((a**2).mean()); a=np.tanh(a/r*.17*1.15); save(OM,name,a,br,p)
def low(P,x,p,d,v=.6,g=1): n=midi(p); P.n_('cb',x,n,d,v,g,att=.3,rel=.9); P.n_('vlc',x,n+12,d,v*.9,g*.7,att=.3,rel=.9)
def title():
    P=Piece(56,64); B=[('D2','D3 A3 F4'),('Bb1','D3 F3 Bb3'),('G1','D3 G3 Bb3'),('A1','C#3 E3 A3')]*2
    for i,(b,c) in enumerate(B): low(P,i*8,b,8,.45,.9); P.ch('vla',i*8,c,8,.4,.55,att=.8,rel=1.4); 
    M=[(4,'A4',3),(7,'G4',1),(8,'F4',4),(12,'E4',2),(14,'D4',2),(16,'G4',3),(19,'A4',1),(20,'Bb4',4),(24,'A4',6),(36,'D5',3),(39,'C5',1),(40,'Bb4',4),(44,'A4',2),(46,'G4',2),(48,'Bb4',2),(50,'A4',2),(52,'G4',2),(54,'F4',2),(56,'E4',6)]
    for x,n,d in M: P.n_('vlc' if x<32 else 'vln',x,midi(n)-(12 if x<32 else 0),d,.55,.85,att=.12,rel=.7)
    for i in range(4): P.voice(32+i*8,['D3 A3 D4','D3 F3 Bb3','D3 G3 Bb3','C#3 E3 A3'][i],8,.13,'o')
    for x in (0,32): P.add(x,hit('bdrum_mp_1',.7)); P.add(x+30,hit('bdrum_mp_1',.45))
    P.done('title',.55)
def sanctuary():
    P=Piece(50,32)
    for i,(b,c) in enumerate([('D2','F3 A3 D4'),('C2','E3 G3 C4'),('Bb1','D3 F3 Bb3'),('A1','E3 A3 C#4')]): low(P,i*8,b,8,.3,.7); P.ch('vla',i*8,c,8,.3,.6,att=1.2,rel=1.5); P.voice(i*8,c,8,.07,'u')
    for x,n,d in [(2,'A4',4),(6,'F4',2),(8,'G4',5),(16,'F4',3),(19,'D4',3),(24,'E4',7)]: P.n_('vln',x,n,d,.3,.5,att=.4,rel=1)
    P.done('sanctuary',.7)
def crypt():
    P=Piece(48,48)
    for i,b in enumerate(['D1','D1','Eb1','D1','C1','D1']): low(P,i*8,b[0]+(b[1] if len(b)>2 else '')+str(int(b[-1])+1),8,.35,1)
    for x,n,d in [(3,'A5',6),(12,'Bb5',5),(20,'Ab5',6),(30,'A5',7),(40,'F5',6)]: P.n_('vlnt',x,midi(n)-12,d,.2,.32,att=1.5,rel=1.5)
    for x,n,d in [(6,'D3',4),(10,'Eb3',4),(26,'F3',3),(29,'Eb3',3),(32,'D3',6)]: P.n_('vlc',x,n,d,.4,.6,att=.5,rel=1)
    for x in (0,17,33): P.add(x,hit('gong_scrape_%d'%(1+x%3),.22,.7))
    for x in (14,38): P.add(x,hit('bdrum_mp_1',.5,.8))
    P.voice(16,'D3 Eb3',8,.05,'u'); P.voice(40,'D3 A3',7,.05,'u'); P.done('crypt',.75,CAVE)
def explore():
    P=Piece(58,64); C=[('D2','A3 D4 F4'),('F2','A3 C4 F4'),('C2','G3 C4 E4'),('G1','Bb3 D4 G4'),('D2','A3 D4 F4'),('Bb1','Bb3 D4 F4'),('G1','G3 Bb3 D4'),('A1','A3 D4 E4')]
    for i,(b,c) in enumerate(C): low(P,i*8,b,8,.35,.75); P.ch('vla',i*8+.1,c,7.6,.28,.42,att=1.5,rel=1.8)
    for x,n,d in [(9,'C4',2),(11,'D4',1),(12,'F4',4),(17,'E4',3),(20,'D4',1),(21,'C4',3),(25,'Bb3',2),(27,'D4',5)]: P.n_('hn',x,n,d,.4,.5,att=.15,rel=.9)
    for x,n,d in [(34,'A4',3),(37,'F4',1),(38,'G4',2),(40,'F4',2),(42,'D4',5),(49,'G4',2),(51,'F4',1),(52,'D4',4),(57,'E4',5)]: P.n_('vln',x,n,d,.38,.5,att=.3,rel=.9)
    P.done('explore',.6)
def village():
    P=Piece(54,48)
    for i,(b,c) in enumerate([('D2','A3 D4'),('D2','Bb3 D4'),('C2','G3 C4'),('A1','G3 C#4'),('Bb1','F3 D4'),('A1','E3 C#4')]): low(P,i*8,b,8,.25,.55); P.ch('vla',i*8,c,8,.22,.4,att=1.5,rel=1.5)
    for x,n,d in [(1,'D4',2),(3,'F4',1),(4,'A4',3),(7,'G4',1),(8,'F4',1.5),(9.5,'E4',.5),(10,'D4',5),(16,'E4',2),(18,'G4',2),(20,'C5',3),(23,'Bb4',1),(24,'A4',6),(32,'F4',2),(34,'D4',2),(36,'Bb3',3),(40,'C#4',2),(42,'E4',2),(44,'D4',3.6)]: P.n_('vlc',x,midi(n)-12,d,.5,.95,att=.1,rel=.5)
    P.done('village',.6)
def castle():
    P=Piece(60,64)
    for i,(b,c) in enumerate([('D1','D3 A3'),('D1','D3 Bb3'),('F1','C3 A3'),('E1','B2 G3'),('Bb0','D3 F3'),('G1','D3 G3'),('A1','C#3 E3'),('A1','C#3 A3')]): P.organ(i*8,b[0]+(b[1] if len(b)>2 else '')+str(int(b[-1])+1)+' '+c,8,.11); low(P,i*8,b[0]+(b[1] if len(b)>2 else '')+str(int(b[-1])+1),8,.4,.7)
    for i in range(8): P.add(i*8,hit(GD+'mf_1',.42,.85)); P.add(i*8+5,hit(GD+'pp_1',.35,.9))
    for i in range(32,64): 
        for k in range(2): P.n_('vlcs',i+k*.5,['D3','D3','Bb2','G2'][(i-32)//8]if k==0 else 'A2',.4,.3,.22)
    for x,n,d in [(18,'A3',2),(20,'F3',4),(26,'G3',2),(28,'E3',4),(50,'Bb3',2),(52,'A3',2),(54,'G3',2),(56,'A3',7)]: P.n_('hn',x,n,d,.5,.55,att=.1,rel=.8)
    P.voice(32,'D3 F3 Bb3',8,.09,'o'); P.voice(40,'D3 G3 Bb3',8,.09,'o'); P.voice(48,'C#3 E3 A3',14,.09,'o'); P.done('castle',.7,CAVE)
def drums(P,pat,sm,g,reps,ln,r=1.0,x0=0):
    for k in range(reps):
        for i,c in enumerate(pat): 
            if c!='.': P.add(x0+k*ln+i*ln/len(pat),hit(sm,g*(1.0 if c=='X' else .55)*R.uniform(.9,1.05),r))
def ost(P,i,bars,ln,step,seq,v,g,x0=0):
    for b,root in enumerate(bars):
        r=midi(root)
        for k in range(int(ln/step)): 
            q=seq[k%len(seq)]
            if q is not None: P.n_(i,x0+b*ln+k*step,r+q,.22,v*(1.0 if k%4==0 else .72),g,rel=.2)
def combat():
    P=Piece(112,64); bars=['D2','D2','Bb1','C2','D2','F2','G2','A2']*2
    ost(P,'vlcs',[b[:-1]+str(int(b[-1])+1) for b in bars],4,.5,[0,0,7,0,8,7,0,3],.7,.75); ost(P,'cbs',bars,4,1,[0,0],.8,.8); ost(P,'vlas',[b[:-1]+str(int(b[-1])+2) for b in bars[8:]],4,.5,[0,None,0,7,None,3,0,None],.6,.5,32)
    drums(P,'X...x.x.X..x.x..',GD+'f_1',.75,16,4); drums(P,'....x.......x..x','bdrum3_mp_1',.5,16,4,1.2)
    for i in range(4): P.ch('hn',32+i*8,['D3 A3','D3 Bb3','F3 C4','E3 A3'][i],6,.7,.6,rel=.6); P.ch('tbn',32+i*8,['D3','Bb2','F2','A2'][i],6,.6,.6,rel=.5)
    P.done('combat',.34)
def castellan():
    P=Piece(96,72); bars=['D2','D2','Eb2','D2','C2','Bb1']*2
    for b,n in enumerate(bars):
        r=midi(n)
        for k,q in enumerate([0,0,0,7,0,8,0,0,3,2,3,0]): P.n_('vlcs',b*6+k*.5,r+12+q,.22,.78 if k%3==0 else .5,.8,rel=.2)
        for k in (0,1.5,3,4.5): P.n_('cbs',b*6+k,r,.3,.8,.8)
        P.ch('tbn',b*6,{'D2':'D3 A3','Eb2':'Eb3 Bb3','C2':'C3 G3','Bb1':'Bb2 F3'}[n],5,.75 if b>5 else .5,.55,rel=.6)
    for x,n,d in [(36,'D4',3),(39,'F4',3),(42,'Eb4',3),(45,'D4',1.5),(46.5,'C4',1.5),(48,'Eb4',4.5),(52.5,'G4',1.5),(54,'F4',6),(60,'Eb4',3),(63,'C4',3),(66,'D4',5.5)]: P.n_('hn',x,n,d,.85,.75,rel=.5); P.n_('vln',x,midi(n)+12,d,.6,.45,rel=.5)
    drums(P,'X..x..x.x.xx',GD+'ff_1',.8,12,6); drums(P,'X...........','gong_hit_mf',.3,2,36,.9); P.voice(36,'D3 A3 D4',6,.11); P.voice(48,'Eb3 G3 Bb3',12,.11); P.voice(60,'C3 G3 C4',6,.11); P.voice(66,'D3 A3 D4',5.5,.11); P.done('castellan',.4)
def vorgan1():
    P=Piece(69,64); B=[('D1','D3 A3 D4','D2 A2'),('D1','D3 Bb3 D4','D2 Bb2'),('Eb1','Eb3 Bb3 Eb4','Eb2 Bb2'),('C1','C3 G3 Eb4','C2 G2')]*2; up=lambda n,k:(n[:-1]+str(int(n[-1])+k))
    for i,(b,c,t) in enumerate(B):
        x=i*8; low(P,x,up(b,1),8,.8,1); P.n_('tuba',x,up(b,1),3.6,.9,.9,rel=.5); P.n_('tuba',x+4,up(b,1),1.8,.8,.8); P.n_('tuba',x+6,midi(up(b,1))+1,1.8,.85,.8); P.ch('tbn',x,t.replace('2','3') if i>3 else t,3.4,.85,.7,rel=.5); P.ch('tbn',x+4,t,3.6,.8,.6,rel=.5)
        P.voice(x,c,7.6,.17 if i>3 else .10,'a' if i>3 else 'o'); P.organ(x,up(b,1)+' '+c,7.8,.07)
        for k in range(16): P.n_('vlct' if False else 'vlcs',x+k*.5,midi(up(b,2))+[0,0,1,0,0,7,0,1,0,0,1,0,8,7,1,0][k],.3,.6,.42)
        P.add(x,hit(GD+'ff_1',1.1,.72)); P.add(x+2.5,hit(GD+'f_1',.6,.8)); P.add(x+4,hit(GD+'ff_2',1.0,.72)); P.add(x+6,hit(GD+'f_1',.7,.8)); P.add(x+7,hit(GD+'f_1',.8,.85)); P.add(x+7.5,hit(GD+'f_1',.7,.85)); P.add(x,hit('bdrum_fff_1',.8,.8))
    for x,n,d in [(32,'D4',3),(35,'F4',1),(36,'Eb4',4),(40,'D4',2),(42,'Bb3',2),(44,'A3',4),(48,'Bb3',3),(51,'Eb4',1),(52,'G4',4),(56,'F4',2),(58,'Eb4',2),(60,'C#4',3.8)]: P.n_('hn',x,n,d,.95,.95,rel=.5); P.n_('hn',x,midi(n)-12,d,.9,.7,rel=.5)
    P.add(0,hit('gong_hit_ff_hard',.4,.7)); P.add(60,hit('susp_hit_woodmall_roll_cresc',.4)); P.done('vorgan1',.5,CAVE,br=150000)
def vorgan2():
    P=Piece(138,128); bars=['D2','D2','F2','Eb2','D2','D2','Bb1','C#2']*4; up=lambda n,k:(n[:-1]+str(int(n[-1])+k))
    ost(P,'vlcs',[up(b,1) for b in bars],4,.5,[0,0,12,0,0,1,0,7],.85,.8); ost(P,'cbs',bars,4,.5,[0,None,0,0],.85,.75); ost(P,'vlas',[up(b,2) for b in bars[8:]],4,.5,[0,1,0,7,8,7,1,0],.75,.5,32); ost(P,'vlns',[up(b,3) for b in bars[16:]],4,.5,[0,0,1,0,3,1,0,-1],.8,.42,64)
    drums(P,'X..x..x.X.x.x.xx',GD+'ff_1',.85,32,4,.85); drums(P,'....X.......X...','bdrum3_fff_1',.6,32,4,1.1); drums(P,'x.xxx.xx',GD+'f_1',.35,24,4,1.25,32)
    CH={'D2':'D3 A3 D4','F2':'F3 C4 F4','Eb2':'Eb3 Bb3 Eb4','Bb1':'D3 F3 Bb3','C#2':'C#3 E3 A3'}
    for b,n in enumerate(bars):
        P.ch('tbn',b*4,{'D2':'D3 A3','F2':'F3 C4','Eb2':'Eb3 Bb3','Bb1':'Bb2 F3','C#2':'A2 E3'}[n],1.3,.95,.65,rel=.25); P.ch('tbn',b*4+2.5,{'D2':'D3 Eb4','F2':'F3 C4','Eb2':'Eb3 A3','Bb1':'Bb2 F3','C#2':'A2 Bb3'}[n],1.2,.95,.55,rel=.25); P.n_('tuba',b*4,up(n,0),3.4,.95,.8,rel=.3)
        if b>=8: P.voice(b*4,CH[n],3.8,.15 if b<16 else .21)
    M=[(0,'D4',2),(2,'F4',2),(4,'A4',6),(10,'G4',2),(12,'F4',2),(14,'Eb4',2),(16,'D4',6),(22,'C#4',2),(24,'D4',2),(26,'F4',2),(28,'E4',4)]
    for o in (64,96):
        for x,n,d in M: P.n_('hn',o+x,n,d,1.0,1.0,rel=.3); P.n_('vln',o+x,midi(n)+12,d,.9,.6,rel=.3); P.n_('hn',o+x,midi(n)-12 if o==64 else midi(n)-5,d,.9,.5,rel=.3)
    for x in (0,64): P.add(x,hit('gong_hit_fff',.35,.85))
    for x in (28,60,92,124): P.add(x,hit('susp_hit_softmall_roll2_cresc',.35))
    P.done('vorgan2',.36,br=150000)
def victory():
    P=Piece(54,40)
    for i,(b,c) in enumerate([('Bb1','D3 F3 Bb3 D4'),('F2','C3 F3 A3 C4'),('G1','Bb2 D3 G3 Bb3'),('D2','D3 A3 D4 F#4')]): x=i*8; d=8 if i<3 else 13; low(P,x,b,d,.6,.9); P.ch('vla',x,c,d,.5,.5,att=.8,rel=2.5); P.voice(x,c,d,.13,'a'); P.ch('hn',x,c.split()[1]+' '+c.split()[2],d-1,.5,.5,att=.3,rel=1.5)
    for x,n,d in [(1,'F4',3),(4,'D5',4),(9,'C5',3),(12,'A4',4),(17,'Bb4',3),(20,'G4',2),(22,'F4',2),(24,'F#4',12)]: P.n_('vln',x,n,d,.55,.7,att=.3,rel=1.5)
    P.add(0,hit('gong_hit_mf',.3,.7)); P.add(24,hit('bdrum_mp_1',.6)); P.done('victory',.6,loop=False)
SC=dict(title=title,sanctuary=sanctuary,crypt=crypt,explore=explore,village=village,castle=castle,combat=combat,castellan=castellan,vorgan1=vorgan1,vorgan2=vorgan2,victory=victory)
for k,f in SC.items():
    if not only or k in only: f()
