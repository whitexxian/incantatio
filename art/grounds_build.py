"""Academy grounds kit: what lies outside the teaching wings. Metres, Z up.

GardenTree     broad-leaf tree, 3.0 m, origin at the foot of the trunk
Cypress        narrow evergreen for boundary rows, 3.4 m
Hedge2         clipped hedge run, 2.0 x 0.5 x 0.7 m, origin at ground centre
LowWall4       garden wall with coping, 4.0 x 0.3 x 0.63 m
Pier           gate / corner pier with ball finial, 0.5 x 0.5 x 1.25 m
LampPost       iron post with a lit brass lantern, 2.3 m
Pavers2        2 x 2 m patch of path slabs
GardenFountain round basin with a crystal spout, radius 1.15 m

Run: blender -b --factory-startup --python art/grounds_build.py
"""
import bpy, json, math, random, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import common
from common import box, cyl, sphere, torus, ROOT

NAME = 'academy_grounds'
EXTRA = {'leaf': ((.060, .150, .070, 1), .9, 0), 'leaf_light': ((.115, .230, .085, 1), .9, 0),
         'leaf_dark': ((.030, .090, .060, 1), .92, 0), 'forged_iron': ((.10, .11, .13, 1), .55, .85),
         'water': ((.05, .22, .30, 1), .08, 0)}


def extra(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    color, rough, metal = EXTRA[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    bsdf.inputs['Base Color'].default_value = color
    bsdf.inputs['Roughness'].default_value = rough
    bsdf.inputs['Metallic'].default_value = metal
    return m


def paint(ob, name):
    ob.data.materials.clear()
    ob.data.materials.append(extra(name))
    return ob


def foliage(name, location, scale, material, rng, roughness=.12):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1, location=location)
    ob = bpy.context.object
    ob.name = name
    for v in ob.data.vertices:
        v.co *= 1 + rng.uniform(-roughness, roughness)
    ob.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for p in ob.data.polygons:
        p.use_smooth = True
    ob.data.materials.append(extra(material))
    return ob


def group(name, parts):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for ob in parts:
        ob.parent = root
    return root


def garden_tree():
    rng = random.Random(11)
    parts = [cyl('Trunk', (0, 0, .7), .13, 1.4, 'wood', 10, .08),
             cyl('Root flare', (0, 0, .06), .22, .12, 'wood_dark', 10, .13)]
    for i, (x, y, z, r) in enumerate([(0, 0, 2.05, .95), (.55, .15, 1.75, .62), (-.5, -.2, 1.8, .66), (.1, -.45, 2.35, .58), (-.15, .5, 2.3, .6)]):
        parts.append(foliage('Canopy', (x, y, z), (r, r, r * .82), 'leaf_light' if i in (3, 4) else 'leaf', rng))
    return group('GardenTree', parts)


def cypress():
    rng = random.Random(5)
    return group('Cypress', [cyl('Trunk', (0, 0, .25), .07, .5, 'wood_dark', 8),
                             foliage('Lower', (0, 0, 1.25), (.52, .52, 1.0), 'leaf_dark', rng, .07),
                             foliage('Upper', (0, 0, 2.35), (.36, .36, 1.05), 'leaf_dark', rng, .07)])


def hedge():
    body = paint(box('Hedge body', (0, 0, .35), (2.0, .5, .7), 'teal', .1), 'leaf')
    top = paint(box('Hedge crown', (0, 0, .69), (1.9, .4, .04), 'teal', .02), 'leaf_light')
    return group('Hedge2', [body, top])


def low_wall():
    return group('LowWall4', [box('Wall course', (0, 0, .275), (4.0, .3, .55), 'stone', .015),
                              box('Wall coping', (0, 0, .59), (4.0, .38, .08), 'stone_light', .02)])


def pier():
    return group('Pier', [box('Pier shaft', (0, 0, .475), (.46, .46, .95), 'stone', .02),
                          box('Pier cap', (0, 0, 1.0), (.56, .56, .10), 'stone_light', .025),
                          sphere('Pier finial', (0, 0, 1.15), (.11, .11, .11), 'stone_light')])


def lamp_post():
    parts = [paint(cyl('Lamp foot', (0, 0, .06), .13, .12, 'brass', 12, .07), 'forged_iron'),
             paint(cyl('Lamp post', (0, 0, 1.0), .035, 1.9, 'brass', 12), 'forged_iron'),
             paint(torus('Lamp collar', (0, 0, 1.93), .06, .015, 'brass'), 'forged_iron'),
             box('Lantern cage', (0, 0, 2.08), (.2, .2, .24), 'brass', .01),
             sphere('Lantern light', (0, 0, 2.08), (.075, .075, .095), 'flame'),
             cyl('Lantern cap', (0, 0, 2.25), .16, .1, 'brass', 4, .02)]
    cage = parts[3]
    # Open the cage sides so the light inside is seen, keeping a real frame.
    for axis, size in (('x', (.22, .13, .17)), ('y', (.13, .22, .17))):
        cutter = box('cut', (0, 0, 2.08), size, 'brass', 0)
        mod = cage.modifiers.new('open ' + axis, 'BOOLEAN')
        mod.object = cutter
        mod.operation = 'DIFFERENCE'
        bpy.context.view_layer.objects.active = cage
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(cutter, do_unlink=True)
    return group('LampPost', parts)


def pavers():
    rng = random.Random(3)
    parts = []
    for ix in range(2):
        for iy in range(2):
            parts.append(box('Path slab', (-.5 + ix, -.5 + iy, .02), (.94 + rng.uniform(-.03, .02), .94 + rng.uniform(-.03, .02), .04), 'stone_light', .012))
    return group('Pavers2', parts)


def fountain():
    parts = [cyl('Basin wall', (0, 0, .22), 1.15, .44, 'stone', 24),
             cyl('Basin coping', (0, 0, .46), 1.2, .06, 'stone_light', 24),
             paint(cyl('Water', (0, 0, .40), 1.02, .04, 'brass', 24), 'water'),
             cyl('Column', (0, 0, .75), .14, .7, 'stone_light', 12),
             cyl('Upper bowl', (0, 0, 1.12), .42, .1, 'stone', 16, .2),
             paint(cyl('Upper water', (0, 0, 1.165), .36, .02, 'brass', 16), 'water'),
             torus('Bowl band', (0, 0, 1.1), .43, .015, 'brass')]
    crystal = cyl('Spout crystal', (0, 0, 1.38), .09, .36, 'crystal', 6, .01)
    parts.append(crystal)
    return group('GardenFountain', parts)


def paintmat(name, color, rough=.8, metal=0):
    EXTRA[name] = (color, rough, metal)


paintmat('slate', (.085, .10, .16, 1), .7)
paintmat('slate_light', (.14, .16, .24, 1), .7)
paintmat('window_glow', (1.0, .62, .25, 1), .5)


def buttress():
    return group('Buttress', [box('Buttress base', (0, 0, .5), (.8, 1.1, 1.0), 'stone', .03),
                              box('Buttress shaft', (0, .12, 1.8), (.7, .8, 1.7), 'stone', .03),
                              box('Buttress head', (0, .25, 3.0), (.6, .5, .8), 'stone_light', .03),
                              paint(box('Buttress weathering', (0, .2, 3.45), (.66, .62, .12), 'stone', .03), 'slate')])


def eave():
    # Slate coping that closes the top of an outer wall; origin on the wall line at its top.
    parts = []
    for i, (y, z, d) in enumerate([(0, .09, 1.0), (0, .25, .66), (0, .40, .3)]):
        parts.append(paint(box('Eave course', (0, y, z), (4.0, d, .17), 'stone', .03), 'slate' if i != 1 else 'slate_light'))
    parts.append(box('Eave bed', (0, 0, -.04), (4.0, 1.06, .1), 'stone_light', .02))
    return group('Eave4', parts)


def tower(name, radius, height, roof):
    parts = [cyl('Tower plinth', (0, 0, .3), radius + .18, .6, 'stone_dark', 8),
             cyl('Tower drum', (0, 0, height / 2), radius, height, 'stone', 8),
             cyl('Tower corbel', (0, 0, height - .15), radius + .22, .3, 'stone_light', 8)]
    for band in range(1, int(height // 3) + 1):
        parts.append(cyl('Tower string course', (0, 0, band * 3.0 - .6), radius + .06, .14, 'stone_light', 8))
        for k in range(8):
            a = math.radians(45 * k + 22.5)
            w = paint(box('Tower window', (math.cos(a) * (radius - .04), math.sin(a) * (radius - .04), band * 3.0 - 1.6), (.12, .34, .9), 'stone', .02), 'window_glow')
            w.rotation_euler = (0, 0, a)
            parts.append(w)
    if roof:
        parts.append(paint(cyl('Tower roof', (0, 0, height + roof / 2), radius + .35, roof, 'stone', 8, .04), 'slate'))
        parts.append(sphere('Tower finial', (0, 0, height + roof + .1), (.12, .12, .2), 'brass_light'))
    else:
        parts.append(cyl('Tower cut', (0, 0, height + .02), radius - .3, .04, 'stone_dark', 8))
    return group(name, parts)


def keep():
    parts = [box('Keep plinth', (0, 0, .4), (9.4, 7.4, .8), 'stone_dark', .05),
             box('Keep body', (0, 0, 5.5), (9.0, 7.0, 11.0), 'stone', .06),
             box('Keep cornice', (0, 0, 11.1), (9.5, 7.5, .35), 'stone_light', .05)]
    for z in (3.2, 7.2):
        for x in (-3.0, -1.0, 1.0, 3.0):
            parts.append(paint(box('Keep window', (x, -3.5, z), (.8, .12, 2.2), 'stone', .03), 'window_glow'))
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=6.6, radius2=.2, depth=6.0, location=(0, 0, 14.3), rotation=(0, 0, math.pi / 4))
    roof = bpy.context.object
    roof.name = 'Keep roof'
    roof.scale = (1.0, .8, 1.0)
    parts.append(paint(roof, 'slate'))
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(cyl('Keep turret', (sx * 4.5, sy * 3.5, 6.5), .7, 13.0, 'stone', 8))
            parts.append(paint(cyl('Keep turret roof', (sx * 4.5, sy * 3.5, 14.4), .95, 2.8, 'stone', 8, .03), 'slate'))
    parts.append(sphere('Keep finial', (0, 0, 17.5), (.16, .16, .3), 'brass_light'))
    return group('Keep', parts)


def well():
    parts = [cyl('Well wall', (0, 0, .35), .7, .7, 'stone', 12), cyl('Well coping', (0, 0, .73), .78, .08, 'stone_light', 12),
             paint(cyl('Well water', (0, 0, .5), .58, .04, 'brass', 12), 'water')]
    for sx in (-1, 1):
        parts.append(box('Well post', (sx * .66, 0, 1.25), (.1, .1, 1.1), 'wood', .01))
    parts.append(box('Well beam', (0, 0, 1.83), (1.6, .14, .12), 'wood_dark', .01))
    parts.append(paint(box('Well roof', (0, 0, 2.0), (1.8, 1.1, .1), 'stone', .02), 'slate'))
    return group('Well', parts)


def measure(root):
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    points, triangles = [], 0
    for ob in root.children_recursive:
        if ob.type != 'MESH':
            continue
        ev = ob.evaluated_get(deps)
        mesh = ev.to_mesh()
        mesh.calc_loop_triangles()
        triangles += len(mesh.loop_triangles)
        points.extend(ob.matrix_world @ v.co for v in mesh.vertices)
        ev.to_mesh_clear()
    return {'bbox_min': [round(min(p[i] for p in points), 3) for i in range(3)],
            'bbox_max': [round(max(p[i] for p in points), 3) for i in range(3)], 'triangles': triangles}


def build():
    common.reset()
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1
    roots = [garden_tree(), cypress(), hedge(), low_wall(), pier(), lamp_post(), pavers(), fountain(), buttress(), eave(), tower('CornerTower', 2.4, 9.0, 4.2), tower('TowerStump', 2.4, 1.1, 0), keep(), well()]
    manifest = {'units': 'm', 'coordinates': 'Blender(x,y,z) -> Godot(x,z,-y)', 'source': 'art/grounds_build.py',
                'materials': 'common.py academy palette plus flat PBR foliage, iron and water solids; no AI images',
                'modules': {root.name: measure(root) for root in roots}}
    for name, data in manifest['modules'].items():
        assert data['bbox_min'][2] > -.1, (name, data)
    assert manifest['modules']['GardenTree']['bbox_max'][2] < 3.2 and manifest['modules']['Cypress']['bbox_max'][2] < 3.6
    common.export(NAME)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / 'assets/models' / (NAME + '.glb')))
    manifest['roundtrip'] = {root: measure(bpy.data.objects[root]) for root in manifest['modules']}
    (ROOT / 'art' / (NAME + '_manifest.json')).write_text(json.dumps(manifest, indent=2), encoding='utf8')
    for name, data in manifest['roundtrip'].items():
        print('MEASURED', name, data)


if __name__ == '__main__':
    build()
