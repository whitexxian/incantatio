"""Course focus pieces for the continuous academy. Metres, Z up, front = -Y.

RecordStation  completion stand for "reach" lessons: stone plinth, open ledger and
               an upright brass hoop that holds the floating goal crystal. Same
               0.91 x 0.67 m footprint as the lectern it replaces.
RecordSeal     gold seal that fills the hoop once the lesson is recorded.
MagnetPoles    enamelled N/S caps and a wound keeper for a 0.5 x 0.5 x 0.25 m body;
               shown on any object that currently carries `magnes`.
AnchorBrackets four bolted floor brackets for an anchored 0.5 x 0.5 m body.

Run: blender -b --factory-startup --python art/course_focus_build.py
"""
import bpy, json, math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import common
from common import box, cyl, torus, sphere, mat, ROOT

NAME = 'course_focus'
EXTRA = {'enamel_red': ((.55, .07, .06, 1), .35, .1), 'enamel_blue': ((.05, .16, .50, 1), .35, .1),
         'forged_iron': ((.10, .11, .13, 1), .55, .85), 'seal_gold': ((.86, .58, .16, 1), .28, .9)}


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
    if name == 'seal_gold':
        bsdf.inputs['Emission Color'].default_value = color
        bsdf.inputs['Emission Strength'].default_value = .6
    return m


def paint(ob, name):
    ob.data.materials.clear()
    ob.data.materials.append(extra(name))
    return ob


def group(name, parts):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for ob in parts:
        ob.parent = root
    return root


def record_station():
    tilt = math.radians(24)
    parts = [
        cyl('Plinth foot', (0, 0, .05), .33, .10, 'stone_dark', 8),
        cyl('Plinth shaft', (0, 0, .34), .25, .48, 'stone_light', 8),
        cyl('Plinth table', (0, 0, .61), .32, .07, 'stone', 8),
        torus('Brass collar', (0, 0, .575), .27, .018, 'brass'),
        box('Hanging runner', (0, -.262, .37), (.20, .016, .40), 'teal', .004),
        box('Runner brass hem', (0, -.264, .18), (.20, .02, .025), 'brass_light', .004),
        cyl('Hoop stem', (0, .17, .74), .04, .20, 'brass', 16),
        sphere('Hoop knuckle', (0, .17, .83), (.06, .06, .05), 'brass_light'),
        torus('Seal hoop', (0, .17, 1.27), .41, .028, 'brass', (math.pi / 2, 0, 0)),
        torus('Seal hoop inner', (0, .17, 1.27), .33, .012, 'brass_light', (math.pi / 2, 0, 0)),
        sphere('Hoop finial', (0, .17, 1.725), (.05, .05, .06), 'brass_light'),
    ]
    for angle in range(0, 360, 45):
        a = math.radians(angle)
        parts.append(box('Hoop degree mark', (math.cos(a) * .37, .17, 1.27 + math.sin(a) * .37), (.012, .03, .06), 'brass_light', 0))
        parts[-1].rotation_euler = (0, -a + math.pi / 2, 0)
    desk = box('Ledger rest', (0, -.05, .70), (.60, .42, .035), 'wood_dark', .008)
    pages = [box('Ledger page', (side * .135, -.05, .725), (.255, .36, .022), 'paper', .006) for side in (-1, 1)]
    spine = box('Ledger spine', (0, -.05, .722), (.03, .37, .028), 'cloth', .004)
    ribbon = box('Ledger ribbon', (.05, -.16, .738), (.02, .22, .004), 'teal', 0)
    pivot_y, pivot_z = -.05, .775
    for ob in [desk, spine, ribbon] + pages:
        # Tilt the reading surface toward the approach side about the desk centre.
        y, z = ob.location.y - pivot_y, ob.location.z + .075 - pivot_z
        ob.rotation_euler = (tilt, 0, 0)
        ob.location.y = pivot_y + y * math.cos(tilt) - z * math.sin(tilt)
        ob.location.z = pivot_z + y * math.sin(tilt) + z * math.cos(tilt)
        parts.append(ob)
    return group('RecordStation', parts)


def record_seal():
    disc = paint(cyl('Seal disc', (0, .17, 1.27), .318, .022, 'brass_light', 48), 'seal_gold')
    disc.rotation_euler = (math.pi / 2, 0, 0)
    star = []
    for i in range(4):
        bar = paint(box('Seal star', (0, .152, 1.27), (.40, .012, .035), 'brass_light', .004), 'seal_gold')
        bar.rotation_euler = (0, math.radians(45 * i), 0)
        star.append(bar)
    return group('RecordSeal', [disc] + star)


def magnet_poles():
    parts = [paint(box('North cap', (-.262, 0, .135), (.075, .53, .275), 'brass', .01), 'enamel_red'),
             paint(box('South cap', (.262, 0, .135), (.075, .53, .275), 'brass', .01), 'enamel_blue'),
             paint(box('Keeper bar', (0, 0, .268), (.46, .11, .028), 'brass', .006), 'forged_iron')]
    for x in (-.14, -.07, 0, .07, .14):
        parts.append(torus('Keeper winding', (x, 0, .268), .062, .013, 'brass_light', (0, math.pi / 2, 0)))
    for side in (-1, 1):
        parts.append(box('Pole mark', (side * .262, 0, .2745), (.03, .30, .006), 'paper', 0))
    return group('MagnetPoles', parts)


def anchor_brackets():
    parts = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(paint(box('Bracket foot', (sx * .30, sy * .30, .012), (.17, .17, .024), 'brass', .004), 'forged_iron'))
            parts.append(paint(box('Bracket upright x', (sx * .262, sy * .215, .07), (.022, .10, .14), 'brass', .004), 'forged_iron'))
            parts.append(paint(box('Bracket upright y', (sx * .215, sy * .262, .07), (.10, .022, .14), 'brass', .004), 'forged_iron'))
            parts.append(cyl('Bracket bolt', (sx * .335, sy * .335, .03), .022, .02, 'brass_light', 8))
    return group('AnchorBrackets', parts)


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
    lo = [round(min(p[i] for p in points), 4) for i in range(3)]
    hi = [round(max(p[i] for p in points), 4) for i in range(3)]
    return {'bbox_min': lo, 'bbox_max': hi, 'triangles': triangles, 'parts': len(root.children)}


def build():
    common.reset()
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1
    roots = [record_station(), record_seal(), magnet_poles(), anchor_brackets()]
    manifest = {'units': 'm', 'coordinates': 'Blender(x,y,z) -> Godot(x,z,-y)', 'source': 'art/course_focus_build.py',
                'materials': 'common.py academy palette plus four flat PBR solids defined in this script; no AI images',
                'modules': {root.name: measure(root) for root in roots}}
    station = manifest['modules']['RecordStation']
    assert station['bbox_min'][2] >= -.001 and station['bbox_max'][0] - station['bbox_min'][0] <= .91 and station['bbox_max'][1] - station['bbox_min'][1] <= .68, station
    assert abs(manifest['modules']['MagnetPoles']['bbox_max'][0] - .2995) < .01, manifest['modules']['MagnetPoles']
    common.export(NAME)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / 'assets/models' / (NAME + '.glb')))
    manifest['roundtrip'] = {root: measure(bpy.data.objects[root]) for root in manifest['modules']}
    for name, before in manifest['modules'].items():
        after = manifest['roundtrip'][name]
        assert all(abs(before['bbox_max'][i] - after['bbox_max'][i]) < .002 for i in range(3)), (name, before, after)
    (ROOT / 'art' / (NAME + '_manifest.json')).write_text(json.dumps(manifest, indent=2), encoding='utf8')
    for name, data in manifest['roundtrip'].items():
        print('MEASURED', name, data)


if __name__ == '__main__':
    build()
