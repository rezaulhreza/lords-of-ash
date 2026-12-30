"""Shared Blender toolkit: fitted plate shells, rolled rims, lofts, vertex AO and GLB export.
Vertex colour layout used by the game shaders: R = ambient occlusion, G = edge wear, B = per-part random."""
import bpy, bmesh, math, random, os
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
V = Vector
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
_m = {}
PREVIEW = dict(plate=((.42,.43,.46),1,.38), trim=((.62,.44,.18),1,.35), mail=((.25,.26,.28),1,.5), leather=((.10,.055,.03),0,.6), cloth=((.16,.02,.02),0,.9),
  skin=((.32,.26,.22),0,.6), dark=((.004,.004,.005),0,1), glow=((1,.35,.05),0,.5), wood=((.16,.09,.05),0,.7), bone=((.55,.5,.4),0,.6), stone=((.3,.29,.27),0,.85),
  stone_trim=((.36,.35,.33),0,.8), iron=((.09,.09,.1),1,.5), glass=((.25,.08,.06),0,.2), roof=((.1,.11,.13),0,.7), gold=((.7,.5,.2),1,.3), bark=((.13,.1,.08),0,.9), needles=((.05,.09,.04),0,.8), hair=((.03,.02,.02),0,.6), ember=((1,.3,.03),0,.5), ash=((.12,.115,.11),0,1), plaster=((.4,.37,.31),0,.9))
def mat(n):
    if n in bpy.data.materials: return bpy.data.materials[n]
    m = bpy.data.materials.new(n); c, me, ro = PREVIEW.get(n, ((.5,.5,.5),0,.6))
    m.use_nodes = True
    b = m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Metallic'].default_value = me; b.inputs['Roughness'].default_value = ro
    if n in ('glow', 'ember'): b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = 6
    m.diffuse_color = (*c, 1); return m

class Part:
    """Accumulates geometry with per-vertex bone weights, wear and material."""
    def __init__(s): s.v=[]; s.f=[]; s.fm=[]; s.w=[]; s.wear=[]; s.rnd=[]; s.sm=[]
    def add(s, verts, faces, m, w, wear=0.0, smooth=True, rnd=None):
        o=len(s.v); r=random.random() if rnd is None else rnd
        s.v += [V(p) for p in verts]; s.f += [tuple(i+o for i in f) for f in faces]; s.fm += [m]*len(faces); s.sm += [smooth]*len(faces)
        for i,p in enumerate(verts):
            s.w.append(w(V(p)) if callable(w) else ({w:1.0} if isinstance(w,str) else w))
            s.wear.append(wear[i] if hasattr(wear,'__len__') else wear); s.rnd.append(r)
        return o
    def mirrored(s):
        n=Part(); sw=lambda k: k[:-2]+('.R' if k.endswith('.L') else '.L') if k[-2:] in ('.L','.R') else k
        n.v=[V((-p.x,p.y,p.z)) for p in s.v]; n.f=[tuple(reversed(f)) for f in s.f]; n.fm=list(s.fm); n.sm=list(s.sm)
        n.w=[{sw(k):x for k,x in w.items()} for w in s.w]; n.wear=list(s.wear); n.rnd=[(r*7.13)%1 for r in s.rnd]; return n
    def join(s,o):
        k=len(s.v); s.v+=o.v; s.f+=[tuple(i+k for i in f) for f in o.f]; s.fm+=o.fm; s.w+=o.w; s.wear+=o.wear; s.rnd+=o.rnd; s.sm+=o.sm; return s
    def xform(s,M): s.v=[M@p for p in s.v]; return s

def smooth2(a, n, wrap):
    for _ in range(n):
        if wrap: h=(np.roll(a,1,1)+np.roll(a,-1,1))/2
        else: p=np.pad(a,((0,0),(1,1)),'edge'); h=(p[:,:-2]+p[:,2:])/2
        p=np.pad(a,((1,1),(0,0)),'edge'); v=(p[:-2]+p[2:])/2; a=a*.4+h*.3+v*.3
    return a

def tube(P, pts, r, m, w, seg=5, closed=False, wear=.9, taper=None):
    n=len(pts); pts=[V(p) for p in pts]; vs=[]; prev=None
    for i,p in enumerate(pts):
        a=pts[(i-1)%n] if (closed or i>0) else p; b=pts[(i+1)%n] if (closed or i<n-1) else p
        t=(b-a); t=t.normalized() if t.length>1e-9 else V((0,0,1))
        if prev is None: u=t.orthogonal().normalized()
        else: u=(prev-t*prev.dot(t)); u=u.normalized() if u.length>1e-6 else t.orthogonal().normalized()
        prev=u; q=t.cross(u); rr=r*(taper(i/(n-1)) if taper else 1)
        vs+=[p+(u*math.cos(k/seg*math.tau)+q*math.sin(k/seg*math.tau))*rr for k in range(seg)]
    fs=[]
    for i in range(n if closed else n-1):
        j=(i+1)%n
        fs+=[(i*seg+k, i*seg+(k+1)%seg, j*seg+(k+1)%seg, j*seg+k) for k in range(seg)]
    if not closed: fs+=[tuple(reversed(range(seg))), tuple(range((n-1)*seg,n*seg))]
    P.add(vs,fs,m,w,wear)

def sheet(P, G, thick, m, w, rim=0, rim_m=None, closed=False, wear_edge=.7, rims='tblr', inner='dark'):
    """G: rows x cols x 3 outer surface grid. Adds a solid plate with optional rolled rims."""
    G=np.asarray(G,float); R,C=G.shape[:2]
    du=np.roll(G,-1,1)-np.roll(G,1,1) if closed else np.gradient(G,axis=1)
    dv=np.gradient(G,axis=0); N=np.cross(du,dv); N/=np.linalg.norm(N,axis=2,keepdims=True)+1e-9
    I=G-N*thick; vs=[tuple(p) for p in G.reshape(-1,3)]+[tuple(p) for p in I.reshape(-1,3)]
    o=R*C; fs=[]; cc=C if closed else C-1
    for r in range(R-1):
        for c in range(cc):
            d=(c+1)%C; fs.append((r*C+c,r*C+d,(r+1)*C+d,(r+1)*C+c))
    for c in range(cc):
        d=(c+1)%C; fs.append((c,o+c,o+d,d)); k=(R-1)*C; fs.append((k+d,o+k+d,o+k+c,k+c))
    if not closed:
        for r in range(R-1):
            a,b=r*C,(r+1)*C; fs.append((a,b,o+b,o+a)); a+=C-1; b+=C-1; fs.append((b,a,o+a,o+b))
    we=np.zeros((R,C)); we[0]=we[-1]=wear_edge
    if not closed: we[:,0]=we[:,-1]=wear_edge
    P.add(vs,fs,m,w,list(we.reshape(-1))+[0]*(R*C))
    if rim:
        q=G-N*thick*.5; rm=rim_m or m
        if closed:
            if 'b' in rims: tube(P,q[0],rim,rm,w,closed=True)
            if 't' in rims: tube(P,q[-1],rim,rm,w,closed=True)
        else:
            if 'b' in rims: tube(P,q[0],rim,rm,w)
            if 't' in rims: tube(P,q[-1],rim,rm,w)
            if 'l' in rims: tube(P,q[:,0],rim,rm,w)
            if 'r' in rims: tube(P,q[:,-1],rim,rm,w)

def fit(bvh, A, B, front, rows, cols, a0, a1, off, t0=0, t1=1, minr=0, sm=3, maxr=.6, dflt=.08):
    """Grid of points hugging the body around axis A->B. off/t0/t1 may be functions of (t, angle in degrees)."""
    A,B=V(A),V(B); d=(B-A); L=d.length; d.normalize(); f=V(front); f=(f-d*f.dot(d)).normalized(); s=d.cross(f)
    closed=abs(a1-a0)>=359.9; ang=[a0+(a1-a0)*c/(cols if closed else cols-1) for c in range(cols)]
    rad=np.zeros((rows,cols)); T=np.zeros((rows,cols))
    for c,a in enumerate(ang):
        lo=t0(a) if callable(t0) else t0; hi=t1(a) if callable(t1) else t1; ra=math.radians(a); dr=f*math.cos(ra)+s*math.sin(ra)
        for r in range(rows):
            t=lo+(hi-lo)*r/(rows-1); T[r,c]=t; p=A+d*(L*t)
            h=bvh.ray_cast(p+dr*maxr,-dr,maxr) if bvh else (None,)
            rad[r,c]=max(minr,(h[0]-p).dot(dr)) if h[0] else max(minr,dflt)
    rad=smooth2(rad,sm,closed); G=np.zeros((rows,cols,3))
    for r in range(rows):
        for c,a in enumerate(ang):
            ra=math.radians(a); dr=f*math.cos(ra)+s*math.sin(ra); G[r,c]=A+d*(L*T[r,c])+dr*(rad[r,c]+(off(T[r,c],a) if callable(off) else off))
    return G

def dome(P, c, r, axis, m, w, wear=.5, seg=8, rings=3):
    ax=V(axis).normalized(); u=ax.orthogonal().normalized(); q=ax.cross(u); c=V(c); vs=[]
    for i in range(rings):
        ph=i/rings*math.pi/2; vs+=[c+(u*math.cos(k/seg*math.tau)+q*math.sin(k/seg*math.tau))*r*math.cos(ph)+ax*r*math.sin(ph) for k in range(seg)]
    vs.append(c+ax*r); fs=[]
    for i in range(rings-1): fs+=[(i*seg+k,i*seg+(k+1)%seg,(i+1)*seg+(k+1)%seg,(i+1)*seg+k) for k in range(seg)]
    t=(rings-1)*seg; fs+=[(t+k,t+(k+1)%seg,len(vs)-1) for k in range(seg)]
    P.add(vs,fs,m,w,wear)

def loft(P, rings, m, w, cap=True, wear=0, smooth=True, closed=True):
    n=len(rings[0]); vs=[p for r in rings for p in r]; fs=[]
    for i in range(len(rings)-1):
        fs+=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for k in range(n if closed else n-1)]
    if cap: fs+=[tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))]
    if closed:   # keep every loft facing outward whichever way its rings were wound
        q=[V(p) for p in vs]; c=sum(q,V((0,0,0)))/len(q); vol=sum((q[f[0]]-c).dot((q[f[1]]-c).cross(q[f[2]]-c)) for f in fs[:n*(len(rings)-1)])
        if vol<0: fs=[f[::-1] for f in fs]
    P.add(vs,fs,m,w,wear,smooth)

def ring(c, rx, ry, n, ax=(1,0,0), ay=(0,1,0), p=2.0, rot=0):
    c,ax,ay=V(c),V(ax),V(ay); o=[]
    for k in range(n):
        a=k/n*math.tau+rot; x,y=math.cos(a),math.sin(a); o.append(c+ax*rx*math.copysign(abs(x)**(2/p),x)+ay*ry*math.copysign(abs(y)**(2/p),y))
    return o

def box(P, c, s, m, w='root', bev=.02, M=None, wear=.5, jitter=0, seg=1):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
    for v in bm.verts: v.co=V((v.co.x*s[0],v.co.y*s[1],v.co.z*s[2]))
    if bev: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=min(bev,min(s)*.45),segments=seg,affect='EDGES',profile=.6)
    vs=[]
    for v in bm.verts:
        p=v.co.copy()
        if jitter: p+=V((random.uniform(-1,1),random.uniform(-1,1),random.uniform(-1,1)))*jitter
        if M: p=M@p
        vs.append(p+V(c))
    bm.verts.index_update(); P.add(vs,[tuple(v.index for v in f.verts) for f in bm.faces],m,w,wear if bev else 0,smooth=False); bm.free()

def noise_disp(P, amp, freq, seed=0, sel=None):
    from mathutils import noise
    for i,p in enumerate(P.v):
        if sel and not sel(p): continue
        q=p*freq+V((seed*3.1,seed*1.7,seed)); P.v[i]=p+V((noise.noise(q),noise.noise(q+V((31,0,0))),noise.noise(q+V((0,57,0)))))*amp

def prune(P):
    used=sorted({i for f in P.f for i in f}); k={j:i for i,j in enumerate(used)}
    P.v=[P.v[i] for i in used]; P.w=[P.w[i] for i in used]; P.wear=[P.wear[i] for i in used]; P.rnd=[P.rnd[i] for i in used]; P.f=[tuple(k[i] for i in f) for f in P.f]

def build(P, name, arm=None, ao=True, ao_dist=.25, uv=1.0, sharp=38, extra_bvh=None, rays=20):
    prune(P); me=bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in P.v],[],P.f)
    ms=list(dict.fromkeys(P.fm))
    for m in ms: me.materials.append(mat(m))
    idx={m:i for i,m in enumerate(ms)}; me.polygons.foreach_set('material_index',[idx[m] for m in P.fm]); me.polygons.foreach_set('use_smooth',P.sm)
    me.update(); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    if arm:
        g={}
        for i,w in enumerate(P.w):
            for b,x in w.items():
                if x<=0: continue
                if b not in g: g[b]=o.vertex_groups.new(name=b)
                g[b].add([i],x,'REPLACE')
        md=o.modifiers.new('a','ARMATURE'); md.object=arm; o.parent=arm
    # box-projected UVs in metres, chosen per face so texel density is constant
    ul=me.uv_layers.new(name='UVMap').data
    for poly in me.polygons:
        n=poly.normal; k=max(range(3),key=lambda i:abs(n[i]))
        for li in poly.loop_indices:
            p=me.vertices[me.loops[li].vertex_index].co
            ul[li].uv=((p.y if k==0 else p.x)*uv,(p.y if k==2 else p.z)*uv)
    bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); bm.normal_update()
    lim=math.radians(sharp)
    for e in bm.edges:
        if len(e.link_faces)==2 and e.calc_face_angle(0)>lim: e.smooth=False
    aov=[1.0]*len(bm.verts)
    if ao:
        tree=BVHTree.FromBMesh(bm); rnd=random.Random(4); dirs=[]
        for _ in range(rays):
            z=rnd.random(); a=rnd.random()*math.tau; r=math.sqrt(1-z*z); dirs.append((r*math.cos(a),r*math.sin(a),z))
        for v in bm.verts:
            n=v.normal; u=n.orthogonal().normalized(); q=n.cross(u); h=0; o0=v.co+n*.0025
            for d in dirs:
                x=u*d[0]+q*d[1]+n*d[2]; t=tree.ray_cast(o0,x,ao_dist)
                if t[0] is not None: h+=1-t[3]/ao_dist*.6
            aov[v.index]=max(0,1-h/len(dirs)*1.15)
    bm.to_mesh(me); bm.free()
    ca=me.color_attributes.new('Color','BYTE_COLOR','POINT'); rnd=P.rnd
    for i in range(len(P.v)): ca.data[i].color_srgb=(aov[i],min(1,max(0,P.wear[i])),rnd[i],1)
    me.color_attributes.active_color=ca
    return o

def export(path, objs=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in (objs or bpy.context.scene.objects): o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_apply=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_materials='EXPORT',export_def_bones=False)

def preview(path, views=((0,0),(35,8),(180,5)), center=(0,0,.92), size=2.1, res=560, engine='CYCLES', samples=10):
    sc=bpy.context.scene; cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=size
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value=(.20,.23,.28,1); bg.inputs[1].default_value=.9
    ls=[]
    for e,az,el,c in ((5,-40,40,(1,.9,.75)),(4,150,35,(.6,.75,1)),(1.2,60,10,(.8,.85,1))):
        l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=e; l.data.color=c; l.data.angle=.2; sc.collection.objects.link(l); l.rotation_euler=(math.radians(90-el),0,math.radians(az)); ls.append(l)
    sc.render.engine=engine; sc.render.resolution_x=int(res*(1.6 if size>5 else .75)); sc.render.resolution_y=res
    if engine=='CYCLES':
        sc.cycles.samples=samples; sc.cycles.use_denoising=True
        sc.cycles.device='CPU'  # a 16 GB machine runs out of GPU memory when the editor is open too
    fs=[]
    for i,(az,el) in enumerate(views):
        a,e=math.radians(az),math.radians(el); d=V((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e))); cam.location=V(center)+d*(8+size*2); cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
        f=f'{path}_{i}.png'; sc.render.filepath=f; bpy.ops.render.render(write_still=True); fs.append(f)
    for x in ls+[cam]: bpy.data.objects.remove(x)
    return fs
