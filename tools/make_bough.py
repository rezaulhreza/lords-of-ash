"""Composites single fir sprigs into one dense bough card."""
import sys,random,math
from PIL import Image
P=sys.argv[1]+'/assets/tex/'; d=Image.open(P+'twig/fir_twig_diff.png').convert('RGB'); a=Image.open(P+'twig/fir_twig_alpha.png').convert('L'); s=d.width/500
im=d.copy(); im.putalpha(a); C=[im.crop([int(v*s) for v in b]) for b in ((150,196,325,392),(320,222,485,418),(325,15,475,190),(95,20,215,160))]
random.seed(3); N=1024; out=Image.new('RGBA',(N,N),(58,72,38,0))
def put(k,x,y,ang,sz):
    t=C[k]; r=sz/t.height; t=t.resize((int(t.width*r),int(t.height*r)),Image.LANCZOS); q=Image.new('RGBA',(sz*2,sz*2),(58,72,38,0)); q.paste(t,(sz-t.width//2,sz-t.height),t); q=q.rotate(ang,Image.BICUBIC,center=(sz,sz)); out.alpha_composite(q,(max(0,int(x-sz)),max(0,int(y-sz)))) if 0<=x-sz and x+sz<=N and 0<=y-sz and y+sz<=N else out.alpha_composite(q.crop((max(0,-int(x-sz)),max(0,-int(y-sz)),min(2*sz,N-int(x-sz)),min(2*sz,N-int(y-sz)))),(max(0,int(x-sz)),max(0,int(y-sz))))
for i in range(15):
    t=i/14; y=N*(1.0-.80*t)
    for sd in (-1,1): put(random.choice((0,1,0,2)),N/2,y,-sd*random.uniform(48,72)*(1-.35*t),int(N*(.50-.24*t)*random.uniform(.85,1.1)))
    put(random.choice((0,3)),N/2+random.uniform(-20,20),y,random.uniform(-18,18),int(N*.24))
out.resize((512,512),Image.LANCZOS).save(P+'bough.png')
