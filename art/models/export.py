"""python3 export.py -> out/<batch>.fbx + out/models.json (sizes and centres in Roblox axes, colours, pivots)."""
import sys, json, math; sys.path.insert(0,'/home/claude/art')
import os
import bpy, bmesh, kit, robots, props, kitparts, tower, evergreen, living
NEON = ('Glow','Eye','Diamond','Edge','Atrium','Clear','Glass','Cyan','Pink','Water','Sky','Shell')
def rb(v): return [round(-v[0],4), round(v[2],4), round(v[1],4)]      # Blender -> Roblox
info = {}
def batch(name, makers):
    kit.reset(); obs = []
    for f in makers:
        a = f(); fam = {}
        for g, ob in kit.build(a, glow=NEON, rays=48).items():
            bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(ob.data); bm.free()
            m = bpy.data.materials.get('P') or bpy.data.materials.new('P'); ob.data.materials.append(m)
            co = [v.co for v in ob.data.vertices]; lo = [min(c[i] for c in co) for i in range(3)]; hi = [max(c[i] for c in co) for i in range(3)]
            s = [hi[i]-lo[i] for i in range(3)]; assert max(s) < 2048, (ob.name, s)
            fam[g] = dict(size=[round(s[0],4),round(s[2],4),round(s[1],4)], centre=rb([(lo[i]+hi[i])/2 for i in range(3)]), tris=len(ob.data.polygons), batch=name)
            obs.append(ob)
        info[a.name] = dict(groups=fam, tris=sum(q['tris'] for q in fam.values()))
    for o in bpy.context.scene.objects: o.select_set(o in obs)
    bpy.ops.export_scene.fbx(filepath=f'/home/claude/art/out/{name}.fbx', use_selection=True, object_types={'MESH'}, axis_forward='Z', axis_up='Y', apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS', mesh_smooth_type='FACE', use_mesh_modifiers=True, bake_anim=False, path_mode='STRIP')
    print(name, len(obs), 'meshes', sum(q['tris'] for v in info.values() for q in v['groups'].values() if q['batch']==name), 'tris')
OUT = '/home/claude/art/out/'
FIRST = dict(sgi_robots=robots.ALL, sgi_props=props.ALL, sgi_fixed=kitparts.FIXED, sgi_kit=kitparts.ALL, sgi_kit2=kitparts.EXTRA, sgi_kit3=kitparts.EXTRA2, sgi_kit4=kitparts.EXTRA3, sgi_kit5=kitparts.EXTRA4, sgi_tower=tower.PIECES)
SECOND = dict(eg_hero=evergreen.HERO, eg_pillars=evergreen.PILLARS, eg_bays=evergreen.BAYS, eg_small=evergreen.SMALL, eg_light=evergreen.LIGHT, eg_life=living.LIFE, eg_rose=living.ROSE)
# python3 export.py [batch ...] all or some batches of the first palette
# python3 export.py evergreen [batch ...]  the Evergreen interior, second palette
if os.path.exists(OUT+'models.json'): info.update(json.load(open(OUT+'models.json')))
if 'evergreen' in sys.argv: kit.use(kit.EVERGREEN); kit.palette_image(OUT+'palette2.png'); todo = {k: v for k, v in SECOND.items() if k in sys.argv or len(sys.argv) < 3}
else: kit.palette_image(OUT+'palette.png'); todo = {k: v for k, v in FIRST.items() if len(sys.argv) < 2 or k in sys.argv}
for name, makers in todo.items(): batch(name, makers)
if 'sgi_robots' in todo:
    for k, v in robots.PIVOTS.items(): n, g = k.split('.'); info[n]['groups'][g]['pivot'] = rb(v)
json.dump(info, open(OUT+'models.json','w'), indent=1)
print({k: v['tris'] for k, v in info.items()})
