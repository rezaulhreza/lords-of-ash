"""Fetches the CC0 Poly Haven assets this game uses. Usage: python3 fetch_polyhaven.py <project dir>"""
import json,sys,os,urllib.request,concurrent.futures as cf
P=sys.argv[1]; UA={'User-Agent':'godot-asset-fetch/1.0'}
def get(u): return urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=90).read()
TEX={'2k':'medieval_blocks_03 stone_brick_wall_001 monastery_stone_floor cobblestone_floor_04 mossy_stone_wall'.split(),
'1k':'medieval_wall_02 castle_wall_varriation rock_tile_floor large_floor_tiles_02 plastered_stone_wall forrest_ground_01 forest_ground_04 mud_forest burned_ground_01 aerial_rocks_02 lichen_rock mossy_rock roof_slates_02 dark_wooden_planks medieval_wood rough_wood weathered_planks metal_plate_02 rusty_metal_04 rust_coarse_01 brown_leather denim_fabric_05 quatrefoil_jacquard_fabric bark_brown_02 pine_bark worn_mossy_plasterwall'.split()}
MOD='large_castle_door large_iron_gate gothic_statue kite_shield antique_estoc ornate_war_hammer ornate_medieval_mace wooden_barrels_01 barrel_03 wine_barrel_01 wooden_crate_01 wooden_crate_02 stone_fire_pit fern_02 shrub_03 shrub_04 treasure_chest Chandelier_01 lantern_chandelier_01 wooden_lantern_01 modular_fort_01 rock_face_01 rock_face_02 namaqualand_cliff_01 boulder_01 rock_moss_set_01 rock_moss_set_02 antique_ceramic_vase_01 ceramic_vase_02 ceramic_vase_04 jug_01 WoodenTable_01 wooden_table_02 wooden_stool_01 WoodenChair_01 wooden_candlestick brass_candleholders dead_tree_trunk tree_stump_01 dry_branches_medium_01 wooden_axe_02 wooden_bucket_01 lion_head marble_bust_01 old_bed_frame brass_goblets root_cluster_01'.split()
HDR='overcast_soil_puresky kloppenheim_02_puresky'.split()
jobs=[];lic=[]
def tex(a,r):
    f=json.loads(get(f'https://api.polyhaven.com/files/{a}'))
    out=[]
    for key,suf in (('Diffuse','d'),('nor_gl','n'),('arm','arm')):
        if key in f: out.append((f[key][r]['jpg']['url'],f'{P}/assets/tex/{a}_{suf}.jpg'))
        else: print('no',key,a)
    return out
def mod(a):
    f=json.loads(get(f'https://api.polyhaven.com/files/{a}'))['gltf']['1k']['gltf']
    d=f'{P}/assets/models/{a}'; out=[(f['url'],f'{d}/{a}.gltf')]
    for k,v in f['include'].items(): out.append((v['url'],f'{d}/{k}'))
    return out
def hdr(a): return [(json.loads(get(f'https://api.polyhaven.com/files/{a}'))['hdri']['2k']['hdr']['url'],f'{P}/assets/sky/{a}.hdr')]
def dl(j):
    u,o=j
    if os.path.exists(o): return 0
    os.makedirs(os.path.dirname(o),exist_ok=True); b=get(u); open(o,'wb').write(b); return len(b)
with cf.ThreadPoolExecutor(10) as ex:
    fs=[(a,ex.submit(tex,a,r)) for r,l in TEX.items() for a in l]+[(a,ex.submit(mod,a)) for a in MOD]+[(a,ex.submit(hdr,a)) for a in HDR]
    for a,f in fs:
        try: jobs+=f.result(); lic.append(a)
        except Exception as e: print('FAIL',a,e)
    n=0
    for r in ex.map(dl,jobs): n+=r
print(len(jobs),'files',n//1000000,'MB')
open(f'{P}/tools/polyhaven_assets.txt','w').write('\n'.join(f'{a}  https://polyhaven.com/a/{a}  CC0' for a in lic))
