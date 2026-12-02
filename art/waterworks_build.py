"""Waterworks kit for chapter one. Metres, Z up, front = -Y.

WaterWheel  portable wheel on a low frame; child "Spin" turns about X at z=0.40
AxleSocket  stone cradle with brass bearings for one floor cell (0.5 m)
Golem       iron waterworks construct, 1.5 m; children Armor_1..3 fall away, "Eye" glows
PipeRun4    wall pipe run, 4 m along X, mounted against a north wall (back at +Y)
Barrel      0.5 m cask
InletArch   wall mouth above a channel head, 1.1 m wide

Run: blender -b --factory-startup --python art/waterworks_build.py
"""
import bpy, json, math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import common
from common import box, cyl, torus, sphere, ROOT

NAME = 'waterworks'
EXTRA = {'forged_iron': ((.10, .11, .13, 1), .55, .85), 'boiler_iron': ((.20, .22, .26, 1), .45, .9),
         'rust': ((.30, .15, .09, 1), .85, .3), 'water_dark': ((.03, .12, .16, 1), .1, 0)}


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


def group(name, parts, at=(0, 0, 0)):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    root.location = at
    for ob in parts:
        ob.parent = root
    return root


def water_wheel():
    spin = []
    spin.append(torus('Rim', (0, 0, 0), .30, .028, 'wood_light', (0, math.pi / 2, 0)))
    spin.append(torus('Rim inner', (0, 0, 0), .21, .016, 'wood', (0, math.pi / 2, 0)))
    hub = cyl('Hub', (0, 0, 0), .06, .16, 'brass', 12)
    hub.rotation_euler = (0, math.pi / 2, 0)
    spin.append(hub)
    for i in range(8):
        a = math.radians(45 * i)
        spoke = box('Spoke', (0, math.cos(a) * .15, math.sin(a) * .15), (.03, .30, .03), 'wood', .004)
        spoke.rotation_euler = (a, 0, 0)
        paddle = box('Paddle', (0, math.cos(a) * .31, math.sin(a) * .31), (.13, .02, .09), 'wood_dark', .004)
        paddle.rotation_euler = (a, 0, 0)
        spin += [spoke, paddle]
    spin_root = group('Spin', spin, (0, 0, .40))
    frame = []
    for side in (-1, 1):
        frame.append(paint(box('Frame foot', (side * .13, 0, .03), (.05, .42, .06), 'brass', .006), 'forged_iron'))
        for lean in (-1, 1):
            leg = paint(box('Frame leg', (side * .13, lean * .09, .22), (.035, .035, .42), 'brass', .004), 'forged_iron')
            leg.rotation_euler = (lean * math.radians(-24), 0, 0)
            frame.append(leg)
        frame.append(cyl('Bearing', (side * .13, 0, .40), .045, .05, 'brass_light', 12))
        frame[-1].rotation_euler = (0, math.pi / 2, 0)
    root = group('WaterWheel', frame)
    spin_root.parent = root
    return root


def axle_socket():
    parts = [box('Cradle slab', (0, 0, .03), (.62, .62, .06), 'stone_dark', .01)]
    for side in (-1, 1):
        parts.append(box('Cradle cheek', (side * .24, 0, .11), (.10, .46, .16), 'stone', .012))
        parts.append(box('Bearing shoe', (side * .24, 0, .20), (.08, .16, .04), 'brass', .006))
    parts.append(paint(box('Drive shaft', (0, .36, .10), (.06, .16, .06), 'brass', .004), 'forged_iron'))
    return group('AxleSocket', parts)


def golem():
    parts = [paint(cyl('Skirt', (0, 0, .13), .40, .26, 'brass', 10, .34), 'forged_iron'),
             paint(cyl('Boiler', (0, 0, .62), .33, .72, 'brass', 16), 'boiler_iron'),
             torus('Boiler band low', (0, 0, .36), .335, .022, 'brass'),
             torus('Boiler band high', (0, 0, .88), .335, .022, 'brass'),
             paint(box('Shoulders', (0, 0, 1.03), (.98, .30, .20), 'brass', .03), 'forged_iron'),
             paint(box('Head', (0, -.02, 1.27), (.36, .30, .26), 'brass', .03), 'boiler_iron'),
             box('Brow', (0, -.17, 1.34), (.38, .04, .06), 'brass', .01),
             paint(cyl('Chimney', (.20, .12, 1.48), .05, .32, 'brass', 10), 'rust'),
             paint(cyl('Chimney cap', (.20, .12, 1.65), .075, .04, 'brass', 10), 'forged_iron')]
    for side in (-1, 1):
        parts.append(paint(cyl('Arm', (side * .49, 0, .74), .085, .52, 'brass', 10), 'boiler_iron'))
        parts.append(paint(sphere('Fist', (side * .49, 0, .43), (.14, .14, .14), 'brass'), 'forged_iron'))
        parts.append(torus('Wrist band', (side * .49, 0, .55), .09, .016, 'brass'))
    for i in range(6):
        a = math.radians(60 * i + 30)
        parts.append(cyl('Rivet', (math.cos(a) * .335, math.sin(a) * .335, .62), .022, .03, 'brass_light', 8))
    root = group('Golem', parts)
    eye = sphere('Eye', (0, -.165, 1.27), (.075, .03, .075), 'flame')
    eye.parent = root
    plates = [((0, -.345, .62), (.44, .035, .48), 0), ((-.30, -.17, .62), (.035, .30, .48), math.radians(-30)),
              ((.30, -.17, .62), (.035, .30, .48), math.radians(30))]
    for i, (location, size, turn) in enumerate(plates):
        plate = box('Armor_%d' % (i + 1), location, size, 'brass', .01)
        plate.rotation_euler = (0, 0, turn)
        plate.parent = root
    return root


def pipe_run():
    parts = [paint(cyl('Pipe', (0, 0, 1.45), .07, 4.0, 'brass', 12), 'boiler_iron')]
    parts[0].rotation_euler = (0, math.pi / 2, 0)
    for x in (-1.6, 0, 1.6):
        parts.append(torus('Pipe flange', (x, 0, 1.45), .085, .022, 'brass', (0, math.pi / 2, 0)))
        parts.append(paint(box('Pipe bracket', (x + .2, .08, 1.45), (.04, .16, .05), 'brass', .004), 'forged_iron'))
    parts.append(paint(cyl('Valve stem', (.8, -.10, 1.45), .018, .16, 'brass', 8), 'forged_iron'))
    parts[-1].rotation_euler = (math.pi / 2, 0, 0)
    parts.append(paint(torus('Valve wheel', (.8, -.19, 1.45), .09, .014, 'brass', (math.pi / 2, 0, 0)), 'rust'))
    return group('PipeRun4', parts)


def barrel():
    parts = [cyl('Staves', (0, 0, .30), .22, .60, 'wood', 14), cyl('Belly', (0, 0, .30), .245, .30, 'wood_light', 14),
             cyl('Lid', (0, 0, .605), .20, .02, 'wood_dark', 14)]
    for z in (.10, .30, .50):
        parts.append(paint(torus('Hoop', (0, 0, z), .235 if z == .30 else .225, .012, 'brass'), 'forged_iron'))
    return group('Barrel', parts)


def inlet_arch():
    parts = [box('Arch jamb L', (-.45, 0, .45), (.20, .30, .90), 'stone', .02), box('Arch jamb R', (.45, 0, .45), (.20, .30, .90), 'stone', .02),
             box('Arch lintel', (0, 0, .98), (1.10, .32, .18), 'stone_light', .02),
             paint(box('Arch dark', (0, .06, .42), (.70, .16, .84), 'stone', 0), 'water_dark')]
    for x in (-.2, 0, .2):
        parts.append(paint(cyl('Grate bar', (x, -.08, .45), .016, .88, 'brass', 8), 'forged_iron'))
    return group('InletArch', parts)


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
    roots = [water_wheel(), axle_socket(), golem(), pipe_run(), barrel(), inlet_arch()]
    manifest = {'units': 'm', 'coordinates': 'Blender(x,y,z) -> Godot(x,z,-y)', 'source': 'art/waterworks_build.py',
                'materials': 'common.py academy palette plus flat PBR iron, rust and water solids; no AI images',
                'modules': {root.name: measure(root) for root in roots}}
    wheel, golem_box = manifest['modules']['WaterWheel'], manifest['modules']['Golem']
    assert wheel['bbox_min'][2] > -.01 and wheel['bbox_max'][2] < .80 and wheel['bbox_max'][1] < .40, wheel
    assert 1.4 < golem_box['bbox_max'][2] < 1.75 and golem_box['bbox_max'][0] < .70, golem_box
    common.export(NAME)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / 'assets/models' / (NAME + '.glb')))
    manifest['roundtrip'] = {root: measure(bpy.data.objects[root]) for root in manifest['modules']}
    for part in ('Spin', 'Eye', 'Armor_1', 'Armor_2', 'Armor_3'):
        assert part in bpy.data.objects, part
    (ROOT / 'art' / (NAME + '_manifest.json')).write_text(json.dumps(manifest, indent=2), encoding='utf8')
    for name, data in manifest['roundtrip'].items():
        print('MEASURED', name, data)


if __name__ == '__main__':
    build()
