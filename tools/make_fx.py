"""Paints the particle sprites and decals. usage: python3 -I make_fx.py out_dir"""
import sys,numpy as np
from PIL import Image,ImageFilter
out=sys.argv[1]; R=np.random.default_rng(3); N=256
y,x=np.mgrid[0:N,0:N]; u=(x-N/2+.5)/(N/2); v=(y-N/2+.5)/(N/2); r=np.hypot(u,v); th=np.arctan2(v,u)
def fbm(n,seed,o=5,b=4):
    q=np.random.default_rng(seed); a=np.zeros((n,n)); k=1.0
    for i in range(o):
        g=q.random((b*2**i,)*2); a+=k*np.asarray(Image.fromarray((g*255).astype('u1')).resize((n,n),Image.BICUBIC),float)/255; k*=.5
    return (a-a.min())/(a.max()-a.min())
def save(name,rgb,al):
    im=np.dstack([np.clip(rgb,0,1)]*3 if rgb.ndim==2 else [np.clip(rgb,0,1)]) if rgb.ndim==2 else np.clip(rgb,0,1)
    Image.fromarray((np.dstack([im,np.clip(al,0,1)])*255).astype('u1'),'RGBA').save(f'{out}/{name}.png')
n=fbm(N,1); m=fbm(N,2)
save('smoke',.62+.38*n,np.clip(1-r,0,1)**1.1*np.clip(n*1.9-.45,0,1))
save('soft',np.ones((N,N)),np.clip(1-r,0,1)**2)
fl=np.clip(1-np.hypot(u*1.7,(v-.12)*1.05+.35*(m-.5)),0,1)**.8*np.clip(n*2.0-.35,0,1); save('flame',np.dstack([np.ones_like(fl),.35+.6*fl,.05+.5*fl**3]),fl)
save('spark',np.ones((N,N)),np.clip(1-np.abs(u)*9,0,1)**1.5*np.clip(1-np.abs(v),0,1)**1.2)
h=lambda a,b,w:np.clip(1-np.abs(a)*w*(1+3*np.abs(b)),0,1)**2*np.clip(1-np.abs(b),0,1)**1.6
save('star',np.ones((N,N)),np.clip(h(u,v,26)+h(v,u,26)*.8+.55*h((u+v)*.7,(u-v)*1.1,30)+.45*h((u-v)*.7,(u+v)*1.25,30)+np.clip(1-r*3.2,0,1)**2*.9,0,1))
def blot(seed,drops):
    q=np.random.default_rng(seed); a=np.zeros((N,N)); f=fbm(N,seed+9)
    a=np.maximum(a,np.clip((.30+.24*(f-.5)*2+.05*np.sin(th*7+seed)-r)*9,0,1))
    for i in range(drops):
        an=q.uniform(0,6.28); d=q.uniform(.25,.88); s=q.uniform(.012,.075)*(1.15-d); el=q.uniform(1,3.6); cx,cy=np.cos(an)*d,np.sin(an)*d
        du=(u-cx)*np.cos(an)+(v-cy)*np.sin(an); dv=-(u-cx)*np.sin(an)+(v-cy)*np.cos(an); a=np.maximum(a,np.clip((1-np.hypot(du/el,dv)/s)*2.5,0,1))
    return a
for i in range(3): a=blot(20+i,70); save(f'blood{i}',np.dstack([.16+.10*n,.006+.01*n,.006+.01*n]),a*(.80+.2*m))
a=blot(3,26); save('drop',np.ones((N,N)),np.clip((.42+.25*(n-.5)-np.hypot(u,v*.7))*8,0,1))
# cracked, scorched ground for hammer impacts
cr=np.zeros((N,N)); im=Image.new('L',(N*4,N*4)); from PIL import ImageDraw
d=ImageDraw.Draw(im)
def walk(px,py,an,w,l):
    while l>0 and w>.6:
        nx,ny=px+np.cos(an)*26,py+np.sin(an)*26; d.line([px,py,nx,ny],fill=255,width=int(w)); px,py=nx,ny; an+=R.normal(0,.36); w*=.93; l-=1
        if R.random()<.22: walk(px,py,an+R.choice([-1,1])*R.uniform(.5,1.1),w*.65,l*.6)
for i in range(11): walk(512,512,i*.571+R.uniform(-.2,.2),R.uniform(12,20),R.uniform(11,19))
cr=np.asarray(im.resize((N,N),Image.LANCZOS),float)/255
sc=np.clip(1-r*1.05,0,1)*np.clip(.35+n,0,1); save('crack',np.dstack([.018+.03*n]*3),np.clip(np.maximum(cr*np.clip(1.25-r,0,1),sc**1.4*.72),0,1))
save('crack_glow',np.dstack([np.ones((N,N)),np.full((N,N),.30),np.full((N,N),.04)])*cr[...,None]*np.clip(1.15-r,0,1)[...,None],np.ones((N,N)))
save('scorch',np.dstack([.012+.02*n]*3),np.clip((1-r)*1.7*(.4+n),0,1)*.93)
save('ring',np.ones((N,N)),np.clip(1-np.abs(r-.82)*7,0,1)**1.5*(.45+.55*m))
save('splinter',np.dstack([.33+.2*n,.24+.15*n,.16+.1*n]),((np.abs(u)<.16*(1-np.abs(v)))|False).astype(float))
