"""Shared editable modeling primitives, materials, export; Blender 4.5+."""
import bpy, math, random, os
from mathutils import Vector
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
PALETTE={'stone':(.38,.32,.27,1),'stone_light':(.56,.47,.36,1),
'stone_dark':(.24,.25,.27,1),'wood':(.19,.075,.036,1),'wood_light':(.34,.16,.065,1),
'wood_dark':(.085,.034,.022,1),'brass':(.55,.32,.09,1),'brass_light':(.72,.49,.19,1),
'teal':(.009,.040,.052,1),'cloth':(.065,.035,.12,1),'paper':(.70,.59,.40,1),
'glass_blue':(.10,.25,.48,1),'glass_purple':(.26,.10,.38,1),
'crystal':(.08,.65,.64,1),'flame':(1,.58,.19,1),'ink':(.025,.03,.045,1)}
def reset():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    random.seed(28)
def mat(name):
    if name in bpy.data.materials:return bpy.data.materials[name]
    c=PALETTE.get(name,PALETTE['wood']);m=bpy.data.materials.new(name);m.diffuse_color=c;m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=c
    p.inputs['Roughness'].default_value=.40 if 'brass' in name else (.88 if name.startswith('stone') else .72)
    p.inputs['Metallic'].default_value=.78 if 'brass' in name else 0
    if name in ['flame','crystal','glass_blue','glass_purple']:
        p.inputs['Emission Color'].default_value=c;p.inputs['Emission Strength'].default_value=2 if name in ['flame','crystal'] else .25
    if name.startswith(('wood','stone')):
        texdir=ROOT/'assets/textures';texdir.mkdir(parents=True,exist_ok=True)
        path=texdir/(name+'.png');n=128;rng=random.Random(name)
        img=bpy.data.images.new(name+'_grain',width=n,height=n);pixels=[]
        for y in range(n):
            for x in range(n):
                v=1+(rng.random()-.5)*.055
                if name.startswith('wood'):v+=.055*math.sin(x*.6+math.sin(y*.045)*1.8)+.025*math.sin(x*1.9+y*.02)
                else:v+=.025*math.sin(x*.14+math.sin(y*.09)*2)
                pixels.extend([min(1,c[0]*v),min(1,c[1]*v),min(1,c[2]*v),1])
        img.pixels=pixels;img.filepath_raw=str(path);img.file_format='PNG';img.save();img.pack()
        t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=img
        m.node_tree.links.new(t.outputs['Color'],p.inputs['Base Color'])
        # Explicit tangent-space normal PNG survives glTF; procedural shader-only
        # bump nodes would vanish on export. Keep relief subordinate to geometry.
        normal=bpy.data.images.new(name+'_normal',width=n,height=n)
        normal.colorspace_settings.name='Non-Color';data=[]
        for y in range(n):
            for x in range(n):
                if name.startswith('wood'):
                    dx=.11*math.cos(x*.6+math.sin(y*.045)*1.8)+.05*math.cos(x*1.9+y*.02);dy=.008*math.cos(y*.045)
                else:
                    dx=.075*math.cos(x*.63+math.sin(y*.31)*2);dy=.075*math.cos(y*.51+math.sin(x*.27)*2)
                v=Vector((-dx,-dy,1)).normalized();data.extend([v.x*.5+.5,v.y*.5+.5,v.z*.5+.5,1])
        normal.pixels=data;normal.filepath_raw=str(texdir/(name+'_normal.png'));normal.file_format='PNG';normal.save();normal.pack()
        nt=m.node_tree.nodes.new('ShaderNodeTexImage');nt.image=normal
        nm=m.node_tree.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.45
        m.node_tree.links.new(nt.outputs['Color'],nm.inputs['Color']);m.node_tree.links.new(nm.outputs['Normal'],p.inputs['Normal'])
    return m
def finish(o,name,material,bevel=0):
    o.name=name;o.data.materials.append(mat(material))
    if bevel:
        mod=o.modifiers.new('Hand softened edges','BEVEL');mod.width=bevel;mod.segments=3
        mod=o.modifiers.new('Weighted face normals','WEIGHTED_NORMAL')
    return o
def box(name,loc,size,material='wood',bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,name,material,bevel)
def cyl(name,loc,radius,depth,material='brass',vertices=32,radius2=None):
    if radius2 is None:bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=loc)
    else:bpy.ops.mesh.primitive_cone_add(vertices=vertices,radius1=radius,radius2=radius2,depth=depth,location=loc)
    o=finish(bpy.context.object,name,material,.008)
    for f in o.data.polygons:f.use_smooth=True
    return o
def sphere(name,loc,size,material='brass'):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=loc);o=bpy.context.object;o.scale=size
    return finish(o,name,material)
def torus(name,loc,radius,tube=.025,material='brass',rot=(0,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_segments=64,minor_segments=8,location=loc,major_radius=radius,minor_radius=tube,rotation=rot)
    o=finish(bpy.context.object,name,material)
    for p in o.data.polygons:p.use_smooth=True
    return o
def rod(name,a,b,r=.025,material='brass'):
    a,b=Vector(a),Vector(b);o=cyl(name,(a+b)/2,r,(b-a).length,material,16)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
def curve(name,points,thickness=.025,material='brass',cyclic=False):
    c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.bevel_depth=thickness;c.bevel_resolution=2
    s=c.splines.new('POLY');s.points.add(len(points)-1)
    for p,v in zip(s.points,points):p.co=(*v,1)
    s.use_cyclic_u=cyclic;o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.data.materials.append(mat(material));return o
def export(name):
    out=ROOT/'assets/models';out.mkdir(parents=True,exist_ok=True)
    # Keep curves editable in .blend; exporter converts curves to evaluated meshes.
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art'/(name+'.blend')))
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_apply=True,export_yup=True,export_extras=True)
    print('ASSET_EXPORTED',name)
