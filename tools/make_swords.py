"""Builds every sword sound: air, steel on steel, steel on armour, shield and flesh.
Real recordings give the grain; synthesis gives the weight and the ring that small speakers can still play.
python3 tools/make_swords.py   (needs numpy and ffmpeg; reads art/audio, writes assets/sfx)"""
import glob,subprocess,wave,numpy as np
SR=48000; R=np.random.default_rng(11); TAU=2*np.pi
def rd(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,'f4').astype('f8')
def band(a,lo,hi,s=2):
    m=1<<int(np.ceil(np.log2(len(a)*2))); F=np.fft.rfft(a,m); q=np.fft.rfftfreq(m,1/SR)+1e-9; return np.fft.irfft(F/(1+(q/hi)**(2*s))/(1+(lo/q)**(2*s)),m)[:len(a)]
def T(t): return np.arange(int(t*SR))/SR
def unit(a): return a/max(1e-9,np.abs(a).max())
def env(a,w=240): return np.sqrt(np.convolve(a*a,np.ones(w)/w,'same'))
def at_peak(a,pre):   # start the recording 'pre' seconds before its loudest moment
    i=int(np.argmax(env(a))-pre*SR); a=a[max(0,i):]; return a
def at_hit(a):        # start the recording where the hit starts
    e=env(a); i=max(0,int(np.argmax(e>e.max()*.35))-200); return a[i:]
def mix(n,*L):
    o=np.zeros(int(n*SR))
    for g,a in L: k=min(len(o),len(a)); o[:k]+=g*a[:k]
    return o
def save(n,a,rms):    # level by the loudest 30 ms, so every take of a set is equally loud, then a soft limit
    a=a*(10**(rms/20)/env(a,1440).max()); a=np.tanh(a*1.05)/1.05; f=int(.03*SR); a[-f:]*=np.linspace(1,0,f); a[:48]*=np.linspace(0,1,48)
    w=wave.open(f'assets/sfx/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(a,-.98,.98)*32767).astype('<i2').tobytes()); w.close()
def air(t,peak,f0,f1,width):   # noise through a band that rises and falls with the speed of the blade
    x=T(t); e=np.exp(-((x-peak)/np.where(x<peak,width*.8,width*1.25))**2); n=R.standard_normal(len(x)); o=np.zeros(len(x)); fs=np.geomspace(f0*.8,f1*1.25,9); c=f0*(f1/f0)**e
    for f in fs: o+=band(n,f*.80,f*1.25)*np.exp(-(np.log2(c/f)/.42)**2)/np.sqrt(f)
    return unit(o*e**1.4)
def ring(f,t,d,bright=1.0):    # a struck bar: uneven overtones, each a close pair so it shimmers
    x=T(t); o=np.zeros(len(x))
    for i,k in enumerate((1,2.76,5.40,8.93,1.71,3.9)):
        q=f*k
        if q>15000: continue
        g=(1,.85*bright,.6*bright,.35*bright,.4,.5*bright)[i]; o+=g*np.exp(-x*d*(1+.55*i if i<4 else 2.2))*(np.sin(TAU*q*x+R.random()*6)+.7*np.sin(TAU*q*(1+R.uniform(.002,.006))*x+R.random()*6))
    return unit(o*np.minimum(1,x/.0008))
def thud(t,a,b,d): x=T(t); return unit(np.sin(TAU*np.cumsum(b+(a-b)*np.exp(-x*30))/SR)*np.exp(-x*d)+.5*band(R.standard_normal(len(x)),a,a*5)*np.exp(-x*d*1.6))
def crack(t=.05): x=T(t); return unit(band(R.standard_normal(len(x)),1500,9000)*np.exp(-x*160))
D='art/audio/'; swing=[rd(f'{D}starninjas/sword.{i}.ogg') for i in range(1,11)]; clash=[rd(f'{D}starninjas/sword_clash.{i}.ogg') for i in range(1,11)]
G=lambda p:[rd(f) for f in sorted(glob.glob(D+p))]; metal=G('hit_metal_*.wav'); wet=G('hit_wet_*.wav'); blunt=G('hit_blunt_*.wav')
for i in range(6):
    s=unit(band(at_peak(swing[i],.07),2500,9000)); save(f'cut_{i+1}',mix(.42,(1,air(.42,.075,480*R.uniform(.9,1.15),2500*R.uniform(.85,1.2),.055)),(.20,s)),-13)
    s=unit(band(at_peak(swing[(i+4)%10],.13),1800,7000)); save(f'cleave_{i+1}',mix(.62,(1,air(.62,.12,230*R.uniform(.9,1.1),1350*R.uniform(.9,1.15),.095)),(.45,air(.62,.13,150,420,.10)),(.13,s)),-10)
    c=unit(band(at_hit(clash[i]),1800,10000)); f=R.uniform(760,1050); save(f'steel_{i+1}',mix(1.25,(.75,c),(.62,ring(f,1.25,4.2)),(.55,unit(at_hit(metal[i%4]))),(.5,crack()),(.35,thud(.2,260,150,26))),-9)
    c=unit(band(at_hit(clash[(i+5)%10]),1500,8000)); save(f'armour_{i+1}',mix(.75,(.42,c),(.45,ring(R.uniform(520,700),.75,7,.8)),(.8,unit(at_hit(metal[(i+1)%4]))),(.45,crack()),(.6,thud(.3,240,100,17))),-9)
    save(f'shield_{i+1}',mix(.8,(.9,unit(at_hit(blunt[i]))),(.8,thud(.35,240,110,15)),(.35,unit(band(at_hit(clash[i]),1500,7000))),(.28,ring(R.uniform(430,560),.8,8,.6))),-8)
    save(f'flesh_{i+1}',mix(.5,(.9,unit(band(at_hit(wet[i]),250,6500))),(.5,thud(.28,280,120,20)),(.55,unit(band(at_hit(blunt[i]),250,2500)))),-9)
for i in range(3): save(f'parry_{i+1}',mix(1.9,(.9,unit(band(at_hit(clash[i*3]),1800,12000))),(.9,ring((1180,1290,1080)[i],1.9,2.3,1.2)),(.6,crack()),(.4,thud(.25,300,140,20))),-8)
