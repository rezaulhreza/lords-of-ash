"""Writes Godot .import presets: mipmapped VRAM textures, normal-map flags and the humanoid bone map for every rig."""
import os,sys,re,glob
P=sys.argv[1]; os.chdir(P)
BM=open('tools/bonemap.txt').read()
def tex(f):
    n=os.path.basename(f).lower(); nor=1 if re.search(r'(_n|nor_gl|normal|normals)(_1k)?\.(jpg|png)$',n) else 0
    open(f+'.import','w').write(f'''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://{f}"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map={1 if nor else 2}
mipmaps/generate=true
process/size_limit={1024 if 'models/' in f else 0}
detect_3d/compress_to=0
''')
def rig(f,node):
    open(f+'.import','w').write(f'''[remap]

importer="scene"
importer_version=1
type="PackedScene"

[deps]

source_file="res://{f}"

[params]

nodes/apply_root_scale=true
nodes/root_scale=1.0
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
skins/use_named_skins=true
animation/import=true
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
_subresources={{
"nodes": {{
"PATH:{node}": {{
"retarget/bone_map": {BM}
}}
}}
}}
gltf/naming_version=1
gltf/embedded_image_handling=1
''')
for f in glob.glob('assets/tex/**/*.jpg',recursive=True)+glob.glob('assets/tex/**/*.png',recursive=True)+glob.glob('assets/models/**/*.jpg',recursive=True)+glob.glob('assets/models/**/*.png',recursive=True)+glob.glob('assets/char/*.png'): tex(f)
for f in glob.glob('assets/char/built/*.glb'):
    if 'weapons' not in f: rig(f,'godot_rig/Skeleton3D')
rig('assets/char/mannyquin.glb','godot_rig/Skeleton3D'); rig('assets/char/ual.gltf','Rig/Skeleton3D')
for f in glob.glob('assets/char/minny*'): os.remove(f)
