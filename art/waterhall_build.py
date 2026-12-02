"""Continuous waterhall architectural sample; no ASCII, no generated image assets.

All builder inputs and manifest geometry use Godot local metres (global-[36,0,-30]).
Only mesh vertices are converted to Blender (x,-z,y). Existing packed PBR materials
are linked from accepted project sources. Independent structural groups, complete
walls/roof, real floor holes and real steps. Rebuild is idempotent.
"""
from pathlib import Path
import sys,math,json,random,argparse
import bpy,bmesh
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]
REPORT=ROOT.parents[1]/'reports/academy/waterhall';REPORT.mkdir(parents=True,exist_ok=True)
args=argparse.ArgumentParser();args.add_argument('--revision',default='v1');args.add_argument('--render',action='store_true')
OPT=args.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
REV=OPT.revision
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.context.scene.unit_settings.system='METRIC';bpy.context.scene.unit_settings.scale_length=1
for file in ['architecture.blend','furniture.blend','waterworks_architecture.blend']:
    with bpy.data.libraries.load(str(ROOT/'art'/file),link=False) as (src,dst):dst.materials=src.materials
def existing(*names):
    for name in names:
        if bpy.data.materials.get(name):return bpy.data.materials[name]
    raise RuntimeError('No existing material '+str(names))
MATS={'stone':existing('pump_stone','stone'),'cut':existing('pump_cut','stone_light'),
      'floor':existing('stone','pump_stone'),'dark':existing('stone_dark','pump_stone'),
      'wood':existing('wood'),'wood_light':existing('wood_light'),'wood_dark':existing('wood_dark'),
      'iron':existing('pump_iron','ink'),'roof':existing('pump_slate','stone_dark'),
      'brass':existing('brass'),'glass':existing('pump_glass','glass_blue')}

# v3 material-only repair. Reuse existing packed colour/normal PNGs explicitly.
# pump_stone/pump_cut originally had only a constant Base Color + stone normal;
# no unsupported procedural chain was lost by glTF. Standard image/MixMultiply/
# Principled nodes below export an image plus a baseColorFactor (verified in GLB).
SOURCE_AUDIT={}
for key,mat in MATS.items():
    SOURCE_AUDIT[key]={'source_material':mat.name,'nodes':[{'name':n.name,'type':n.type,'image':n.image.name if n.type=='TEX_IMAGE' and n.image else None} for n in mat.node_tree.nodes],
                       'links':[[l.from_node.name,l.from_socket.name,l.to_node.name,l.to_socket.name] for l in mat.node_tree.links]}
(REPORT/(REV+'-material-source-audit.json')).write_text(json.dumps(SOURCE_AUDIT,ensure_ascii=False,indent=2),encoding='utf-8')
def textured_material(name,source_name,tint,rough,normal_strength):
    source=existing(source_name)
    images=[n.image for n in source.node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
    colour=next(im for im in images if 'normal' not in im.name.lower())
    normal=next(im for im in images if 'normal' in im.name.lower())
    mat=bpy.data.materials.new(name);mat.use_nodes=True;mat.use_backface_culling=True
    nodes=mat.node_tree.nodes;links=mat.node_tree.links
    bsdf=nodes.get('Principled BSDF');bsdf.inputs['Roughness'].default_value=rough
    bsdf.inputs['Metallic'].default_value=0
    tex=nodes.new('ShaderNodeTexImage');tex.image=colour;tex.label='Existing packed colour PNG'
    # Blender4.5 glTF NodeNav.get_multiply_factors recognizes MIX RGBA, not
    # legacy MIX_RGB. A legacy MixRGB kept the image but silently lost tint.
    multiply=nodes.new('ShaderNodeMix');multiply.data_type='RGBA';multiply.blend_type='MULTIPLY'
    multiply.inputs[0].default_value=1
    assert multiply.inputs[6].type=='RGBA' and multiply.inputs[7].type=='RGBA'
    multiply.inputs[7].default_value=(*tint,1)
    links.new(tex.outputs['Color'],multiply.inputs[6]);links.new(multiply.outputs[2],bsdf.inputs['Base Color'])
    nt=nodes.new('ShaderNodeTexImage');nt.image=normal;nt.label='Existing packed tangent normal PNG'
    nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=normal_strength
    links.new(nt.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],bsdf.inputs['Normal'])
    mat['source_colour']=colour.name;mat['source_normal']=normal.name;mat['no_new_images']=True
    return mat
MATS['stone']=textured_material('waterhall_wall_stone','stone',(.74,.83,.89),.95,.22)
MATS['cut']=textured_material('waterhall_cut_stone','stone_light',(.53,.58,.67),.93,.15)
MATS['floor']=textured_material('waterhall_floor_stone','stone',(.75,.80,.86),.95,.12)
MATS['mortar']=textured_material('waterhall_floor_mortar','stone',(.68,.74,.80),1.0,.05)
MATS['dark']=textured_material('waterhall_foundation','stone_dark',(.9,.9,.9),.97,.18)
MATS['roof']=textured_material('waterhall_roof_slate','stone_dark',(.40,.48,.55),.90,.10)
def P(a):return (a[0],-a[2],a[1])
GROUP=None;ORIGIN=(0,0,0);GROUPS={}
MAN={'schema':1,'revision':REV,'status':'architectural sample, not accepted; gameplay integration by root',
     'coordinates':'Godot local [x,y,z] metres = global - [36,0,-30]',
     'source':'art/waterhall_build.py','source_of_truth':'authored architecture/anchors/collisions; never ASCII',
     'surfaces':[],'stairs':[],'colliders':[],'holes':[],
     'occlusion_groups':{},'anchors':{},'materials':'Existing packed project PBR only; no new image assets',
     'local_adjustments':['West lean-to eave5.0/high6.1 retains >2.1m headroom over2.4m gallery; main eave6.6/ridge9.2 unchanged',
                         'Wheel pit proposed x19.7..20.8,z3..4 adjacent race; root must align actual water/wheel rules before acceptance']}
def group(name,role='permanent',origin=(0,0,0)):
    global GROUP,ORIGIN
    o=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(o);o.location=P(origin)
    o['architecture_role']=role;o['occlusion_group']=name
    GROUP=o;ORIGIN=origin;GROUPS[name]=o
    MAN['occlusion_groups'][name]={'role':role,'nodes':[name],
        'rule':{'roof':'Hide this roof structural bay only while camera inside/blocked; exterior keeps complete roof',
                'foreground_wall':'Hide only this actual wall bay when it occludes actor/active target, preserve neighbors',
                'gallery':'Never hide whole gallery to expose lower actors; only railing bay may cut',
                'equipment_partition':'True blocker; visual cut follows actor LOS, collision remains',
                'dynamic_bridge':'Transform about exported pivot; surface active only bridge_down',
                'permanent':'Structural/floor support remains visible unless explicit local foreground cut'}.get(role,'Explicit integration rule required')}
    return o
def solid_mesh(name,verts,faces,mat,bevel=0):
    me=bpy.data.meshes.new(name);me.from_pydata([P(v) for v in verts],[],faces);me.update()
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
    uv=me.uv_layers.new(name='ArchitecturalUV')
    for poly in me.polygons:
        normal=poly.normal;axis=max(range(3),key=lambda i:abs(normal[i]));axes=[i for i in range(3) if i!=axis]
        for li in poly.loop_indices:
            v=me.vertices[me.loops[li].vertex_index].co
            frequency=3.0 if mat in ['stone','cut','floor','dark','mortar','roof'] else .7
            uv.data[li].uv=(v[axes[0]]*frequency,v[axes[1]]*frequency)
    ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(MATS[mat]);ob.parent=GROUP
    if bevel:
        m=ob.modifiers.new('Crafted edge bevel','BEVEL');m.width=bevel;m.segments=2
        ob.modifiers.new('Weighted planar normals','WEIGHTED_NORMAL')
    return ob
def box(name,c,size,mat='stone',bevel=.015,collision=False,kind='structure'):
    x,y,z=c;a,b,d=[v/2 for v in size]
    verts=[(x+xx*a,y+yy*b,z+zz*d) for xx,yy,zz in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]]
    ob=solid_mesh(name,verts,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)],mat,bevel)
    if collision:MAN['colliders'].append({'id':name,'center':[c[i]+ORIGIN[i] for i in range(3)],'size':list(size),'kind':kind,'group':GROUP.name})
    return ob
def beam(name,a,b,width=.14,depth=.14,mat='wood',collision=False):
    a,b=Vector(P(a)),Vector(P(b));axis=(b-a).normalized();ref=Vector((0,0,1)) if abs(axis.z)<.9 else Vector((0,1,0))
    u=axis.cross(ref).normalized()*width/2;v=axis.cross(u).normalized()*depth/2
    points=[end+uu*u+vv*v for end in [a,b] for uu,vv in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    verts=[(p.x,p.z,-p.y) for p in points]
    return solid_mesh(name,verts,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],mat,.008)
def prism(name,poly,axis,value,depth,mat='stone',bevel=.01):
    verts=[]
    for d in [-depth/2,depth/2]:
        for u,y in poly:verts.append((u,y,value+d) if axis=='x' else (value+d,y,u))
    n=len(poly);faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return solid_mesh(name,verts,faces,mat,bevel)
def wall_piece(name,axis,u0,u1,y0,y1,at,depth=.5,mat='stone',collide=True):
    if u1-u0<.01 or y1-y0<.01:return
    center=((u0+u1)/2,(y0+y1)/2,at) if axis=='x' else (at,(y0+y1)/2,(u0+u1)/2)
    size=(u1-u0,y1-y0,depth) if axis=='x' else (depth,y1-y0,u1-u0)
    box(name,center,size,mat,.018,collide,'wall')
def wall_with_arch(name,axis,u0,u1,at,height,center,width,bottom,spring,door=False):
    r=width/2;top=spring+r
    wall_piece(name+'_left',axis,u0,center-r,0,height,at)
    wall_piece(name+'_right',axis,center+r,u1,0,height,at)
    wall_piece(name+'_below',axis,center-r,center+r,0,bottom,at)
    wall_piece(name+'_above',axis,center-r,center+r,top,height,at)
    for i in range(12):
        a=i*math.pi/12;b=(i+1)*math.pi/12
        ua,ub=center+r*math.cos(a),center+r*math.cos(b)
        ya,yb=spring+r*math.sin(a),spring+r*math.sin(b)
        prism(name+'_arch_spandrel',[(ua,ya),(ub,yb),(ub,top),(ua,top)],axis,at,.5)
        ri=r;ro=r+.16
        prism(name+'_cut_voussoir',[(center+ri*math.cos(a+.012),spring+ri*math.sin(a+.012)),(center+ro*math.cos(a+.012),spring+ro*math.sin(a+.012)),(center+ro*math.cos(b-.012),spring+ro*math.sin(b-.012)),(center+ri*math.cos(b-.012),spring+ri*math.sin(b-.012))],axis,at,.57,'cut',.008)
    for sign in [-1,1]:wall_piece(name+'_jamb',axis,center+sign*r-.07,center+sign*r+.07,bottom,spring,at,.57,'cut',False)
    if not door:
        poly=[(center-r,bottom),(center+r,bottom),(center+r,spring)]+[(center+r*math.cos(i*math.pi/20),spring+r*math.sin(i*math.pi/20)) for i in range(1,21)]
        prism(name+'_real_glazing',poly,axis,at,.025,'glass',0)
        # Actual mullions in the aperture, not a painted window on a solid wall.
        for t in [-.32,.32]:
            u=center+width*t;yend=spring+math.sqrt(max(0,r*r-(u-center)**2))
            a=(u,bottom,at) if axis=='x' else (at,bottom,u);b=(u,yend,at) if axis=='x' else (at,yend,u)
            beam(name+'_mullion',a,b,.032,.032,'iron')
        a=(center-r,spring-.4,at) if axis=='x' else (at,spring-.4,center-r)
        b=(center+r,spring-.4,at) if axis=='x' else (at,spring-.4,center+r)
        beam(name+'_transom',a,b,.028,.028,'iron')
def subtract_rect(rect,hole):
    x,z,w,d=rect;hx,hz,hw,hd=hole;x1=max(x,hx);x2=min(x+w,hx+hw);z1=max(z,hz);z2=min(z+d,hz+hd)
    if x2<=x1 or z2<=z1:return [rect]
    out=[]
    if z1>z:out.append([x,z,w,z1-z])
    if z2<z+d:out.append([x,z2,w,z+d-z2])
    if x1>x:out.append([x,z1,x1-x,z2-z1])
    if x2<x+w:out.append([x2,z1,x+w-x2,z2-z1])
    return out
def floor_region(name,rect,height=0,holes=(),mat='floor',tiles=True):
    parts=[rect]
    for hole in holes:parts=[p for r in parts for p in subtract_rect(r,hole)]
    for j,r in enumerate(parts):
        x,z,w,d=r
        MAN['surfaces'].append({'id':name+'_'+str(j),'rect':r,'height':height,'group':GROUP.name})
        slab=box(name+'_support_slab',(x+w/2,height-.15,z+d/2),(w,.3,d),'dark',.008,True,'support_slab')
        if not tiles:continue
        # The v2 slab cap and flag tops occupied exactly the same Y: real Godot
        # depth fighting. Remove only cap render faces covered by flags, retain
        # slab vertices/support bounds/collision and restore uncovered grout caps.
        bm=bmesh.new();bm.from_mesh(slab.data)
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.normal.z>.99],context='FACES_ONLY')
        bm.to_mesh(slab.data);bm.free()
        # Ashlar flags of real dimensions. Tile density stays below structure.
        nx=max(1,math.ceil(w/1.2));nz=max(1,math.ceil(d/.9))
        tw=w/nx;td=d/nz;gap=.012
        def grout_rect(ax,az,bx,bz):
            if bx-ax<.0001 or bz-az<.0001:return
            solid_mesh(name+'_uncovered_grout',[(ax,height,az),(bx,height,az),(bx,height,bz),(ax,height,bz)],[(3,2,1,0)],'mortar')
        for ix in range(nx+1):
            gx=x+ix*tw;grout_rect(max(x,gx-gap/2),z,min(x+w,gx+gap/2),z+d)
        for ix in range(nx):
            ax=x+ix*tw+gap/2;bx=x+(ix+1)*tw-gap/2
            for iz in range(nz+1):
                gz=z+iz*td;grout_rect(ax,max(z,gz-gap/2),bx,min(z+d,gz+gap/2))
        for ix in range(nx):
            for iz in range(nz):
                tw=w/nx;td=d/nz
                box(name+'_flag',(x+(ix+.5)*tw,height-.022,z+(iz+.5)*td),(tw-.012,.044,td-.012),mat,.005)
def rails(name,a,b,height=2.4):
    count=max(1,math.ceil(Vector(a).lerp(Vector(b),1).length if False else math.hypot(b[0]-a[0],b[1]-a[1])/2))
    for i in range(count+1):
        t=i/count;x=a[0]+(b[0]-a[0])*t;z=a[1]+(b[1]-a[1])*t
        box(name+'_post',(x,height+.49,z),(.065,.98,.065),'iron',.008,True,'railing')
    for y in [height+.32,height+.96]:beam(name+'_rail',(a[0],y,a[1]),(b[0],y,b[1]),.045,.045,'iron')

# Ground floor follows authored wet voids, not 32x13 rule cells.
HOLES=[[9.5,2.5,13,.5],[19.7,3,1.1,1.0],[1,14.5,5.5,1.0]]
group('Floor_Ground','permanent');floor_region('main_work_floor',[0,0,26,20],0,HOLES)
for ident,r,bed in [('boss_race',HOLES[0],-1.05),('wheel_pit',HOLES[1],-1.45),('repair_flume',HOLES[2],-.9)]:
    MAN['holes'].append({'id':ident,'rect':r,'bed_height':bed,'water_generated':False})
    group('WetStructure_'+ident,'permanent');x,z,w,d=r
    box(ident+'_bed',(x+w/2,bed-.08,z+d/2),(w,.16,d),'dark',.01,True,'channel_bed')
    for cx,cz,sx,sz in [(x-.08,z+d/2,.16,d),(x+w+.08,z+d/2,.16,d)]:
        box(ident+'_cheek',(cx,bed/2,cz),(sx,-bed,sz),'stone',.01,True,'channel_wall')
    if ident=='boss_race':
        spans=[(x,19.7),(20.8,x+w)]
        for a,b in spans:box('race_front_open_to_wheel',((a+b)/2,bed/2,z+d+.06),(b-a,-bed,.12),'stone',.008,True,'channel_wall')
        box('race_back',(x+w/2,bed/2,z-.06),(w,-bed,.12),'stone',.008,True,'channel_wall')
    elif ident!='wheel_pit':
        for zz in [z-.06,z+d+.06]:box(ident+'_end',(x+w/2,bed/2,zz),(w,-bed,.12),'stone',.008,True,'channel_wall')

# Full exterior masonry divided by structural bays, with true apertures.
for i,(a,b) in enumerate([(0,7),(7,13),(13,19),(19,26)]):
    h=5.0 if i==0 else 6.6
    for side,z in [('North',-.25),('South',20.0)]:
        group('Wall_'+side+'_Bay%02d'%i,'foreground_wall')
        if side=='South' and i==1:wall_with_arch('SouthEntry','x',a,b,z,h,10,2,0,2.1,True)
        else:wall_with_arch(side+'Window%02d'%i,'x',a,b,z,h,(a+b)/2,2.1,2.95 if i==0 else 3.3,3.8 if i==0 else 4.65)
        if side=='South' and i==1:
            wall_piece(side+'_plinth_left','x',a,9,0,.22,z,.68,'dark')
            wall_piece(side+'_plinth_right','x',11,b,0,.22,z,.68,'dark')
        else:wall_piece(side+'_plinth','x',a,b,0,.22,z,.68,'dark')
        wall_piece(side+'_cornice','x',a,b,h-.12,h+.08,z,.67,'cut',False)
for side,x in [('West',-.25),('East',26.25)]:
    for i,(a,b) in enumerate([(0,5),(5,10),(10,15),(15,20)]):
        group('Wall_'+side+'_Bay%02d'%i,'foreground_wall');h=5 if side=='West' else 6.6
        if i==2:wall_with_arch(side+'GroundDoor','z',a,b,x,h,12,2,0,2.1,True)
        elif side=='West' and i==0:wall_with_arch('WestUpperDoor','z',a,b,x,h,3,1.8,2.4,3.65,True)
        else:wall_with_arch(side+'Window%02d'%i,'z',a,b,x,h,(a+b)/2,1.8,2.95 if side=='West' else 3.3,3.85 if side=='West' else 4.6)
        if i==2:
            wall_piece(side+'_base_a','z',a,11,0,.22,x,.68,'dark')
            wall_piece(side+'_base_b','z',13,b,0,.22,x,.68,'dark')
        else:wall_piece(side+'_base','z',a,b,0,.22,x,.68,'dark')
        wall_piece(side+'_eave','z',a,b,h-.1,h+.08,x,.7,'cut',False)
        # Pilasters remain outside the full clear north/east service aisles.
        box(side+'_pier',(x,(h-.2)/2,a),(.8,h-.2,.55),'cut',.025,True,'wall_pier')
# Solid end gables follow the complete roof section, not half-wall caps.
for side,z in [('North',-.25),('South',20.0)]:
    group('Gable_'+side,'foreground_wall')
    prism(side+'_main_gable',[(7,6.6),(16.5,9.2),(26,6.6)],'x',z,.5,'stone',.015)
    prism(side+'_west_lean_gable',[(0,5),(7,6.1),(7,5)],'x',z,.5,'stone',.012)

# Interior work-bay machine partition, plus original waterwheel-controlled opening.
for i,(a,b) in enumerate([(2,7),(7,12),(12,18)]):
    group('EquipmentPartition_X7_Bay%02d'%i,'equipment_partition')
    wall_piece('EquipmentStoneBase','z',a,b,0,.85,7,.34,'stone')
    wall_piece('EquipmentSolidIronPanels','z',a,b,.85,2.9,7,.14,'iron')
    for zz in [a,b]:box('EquipmentFrameUpright',(7,1.55,zz),(.24,3.1,.18),'wood_dark',.015,True,'equipment_wall')
    beam('EquipmentTopBeam',(7,3.1,a),(7,3.1,b),.22,.22,'wood')
group('EquipmentCrosswall_Z7','equipment_partition')
wall_with_arch('WheelControlledGate','x',.5,7,7,3.4,3.75,1.5,0,1.6,True)
group('WorkBay_NorthExit','equipment_partition')
wall_piece('NorthExit_Left','x',.5,3.1,0,2.1,2,.25,'stone')
wall_piece('NorthExit_Right','x',4.9,7,0,2.1,2,.25,'stone')
wall_piece('NorthExit_ActualLintel','x',3.1,4.9,2.0,2.12,2,.30,'cut')

# Upper galleries: actual supported floors and 1m rails. No posts on projectile line.
for ident,r in [('North',[0,0,26,2]),('East',[24,2,2,14]),('South',[0,16,26,2])]:
    group('Gallery_'+ident,'gallery');floor_region('upper_'+ident,r,2.4,(),mat='wood',tiles=False)
    x,z,w,d=r
    box('Gallery_'+ident+'_joist',(x+w/2,2.22,z+d/2),(w,.24,d),'wood_dark',.01,True,'gallery_support')
    if ident=='North':rails('NorthGuard',(.3,2.03),(23.8,2.03));railpoints=[(8,2.2),(14,2.2),(20,2.2)]
    elif ident=='East':rails('EastGuard',(23.88,2.2),(23.88,15.8));railpoints=[(23.6,7),(23.6,12)]
    else:rails('SouthGuard',(7.3,15.9),(23.8,15.9));railpoints=[(8,16.2),(14,16.2),(20,16.2)]
    for xx,zz in railpoints:
        box('GalleryBearingPost',(xx,1.05,zz),(.38,2.1,.38),'wood_dark',.018,True,'gallery_post')
        box('GalleryPostStoneFoot',(xx,.10,zz),(.50,.20,.50),'cut',.012,True,'post_base')
group('Gallery_WestDoorCorner','gallery')
floor_region('west_upper_door_corner',[0,2,2,2],2.4,(),mat='wood',tiles=False)
box('CornerLandingJoist',(1,2.22,3),(2,.24,2),'wood_dark',.01,True,'gallery_support')

# Real wheel socket supports the rule wheel at Y=0 while side water passages stay open.
group('WheelSocketBearing','permanent')
box('WheelSocketPier',(20.25,-.725,3.25),(.5,1.45,.5),'cut',.015,True,'socket_support')
MAN['surfaces'].append({'id':'wheel_socket_bearing','rect':[20,3,.5,.5],'height':0,'group':'WheelSocketBearing'})

# Short pressure exhaust header below actual north gallery slab. Root drives white steam.
group('SteamHeaderUnderNorthGallery','permanent')
beam('SteamHeader',(8.5,1.78,1.75),(23.1,1.78,1.75),.13,.13,'iron')
for x in [10.5,16.0,21.5]:
    beam('SteamGalleryBracket',(x,2.1,1.75),(x,1.78,1.75),.065,.065,'iron')
    beam('SteamShortElbow',(x,1.78,1.75),(x,1.58,2.1),.10,.10,'iron')
    box('SteamNozzleCollar',(x,1.58,2.1),(.18,.16,.13),'brass',.015)
MAN['steam_nozzles']=[{'id':'steam_'+str(i),'position':[x,1.58,2.17],'direction':[0,-.25,.97]} for i,x in enumerate([10.5,16.0,21.5])]
MAN['steam_geometry']={'original_equipment_rect':[8,1.5,16,6.5],
    'real_upper_cover':{'rect':[0,0,26,2],'underside_y':2.1,'top_y':2.4},
    'note':'Any source water/wheel entering equipment region is subject to original steam. No event immunity. Upper gallery has real slab cover; root implements height/occlusion. No pipe crosses z5.25 projectile line.'}

# Tall main structure: timber/iron trusses and lower west lean-to under one body.
for i,z in enumerate([0,5,10,15,20]):
    group('Roof_Truss_%02d'%i,'roof')
    beam('MainTie',(7,6.32,z),(26,6.32,z),.30,.34,'wood_dark')
    beam('MainRafterL',(7,6.6,z),(16.5,9.2,z),.28,.30,'wood')
    beam('MainRafterR',(16.5,9.2,z),(26,6.6,z),.28,.30,'wood')
    for x in [11.75,16.5,21.25]:
        top=6.6+(2.6*(1-abs(x-16.5)/9.5))
        beam('TrussKingWeb',(x,6.32,z),(x,top,z),.16,.16,'wood')
        beam('TrussDiagonal',(x,6.32,z),(16.5,9.05,z),.11,.13,'iron')
    for x in [7,26.25]:
        group('Structure_Column_%02d_%s'%(i,int(x)),'permanent')
        box('TallBearingPier',(x,3.0,z),(.55,6.0,.6),'cut',.025,True,'structural_pier')
        box('PierCapital',(x,6.10,z),(.8,.26,.8),'cut',.02)
for i,(a,b) in enumerate([(0,5),(5,10),(10,15),(15,20)]):
    group('Roof_Main_Bay%02d'%i,'roof')
    for side,pts in [('West',[(7,6.6,a),(16.5,9.2,a),(16.5,9.2,b),(7,6.6,b)]),('East',[(16.5,9.2,a),(26,6.6,a),(26,6.6,b),(16.5,9.2,b)])]:
        ob=solid_mesh('StandingSeam_'+side,pts,[(0,1,2,3)],'roof')
        sol=ob.modifiers.new('Roof physical thickness','SOLIDIFY');sol.thickness=.16
    for z in [a,a+1.25,a+2.5,a+3.75,b]:
        beam('RoofSeamL',(7,6.64,z),(16.5,9.24,z),.025,.035,'iron')
        beam('RoofSeamR',(16.5,9.24,z),(26,6.64,z),.025,.035,'iron')
    beam('RoofRidge',(16.5,9.25,a),(16.5,9.25,b),.18,.16,'iron')
    group('Roof_WorkWing_Bay%02d'%i,'roof')
    ob=solid_mesh('WestLeanRoof',[(0,5,a),(7,6.1,a),(7,6.1,b),(0,5,b)],[(0,1,2,3)],'roof')
    sol=ob.modifiers.new('Roof physical thickness','SOLIDIFY');sol.thickness=.16
    for z in [a,b]:beam('WestLeanRafter',(0,4.83,z),(7,5.93,z),.20,.22,'wood')
    # Clerestory supports transition into the tall main volume, not an isolated roof.
    beam('WestWallPlate',(0,4.83,a),(0,4.83,b),.24,.24,'wood_dark')
    group('Clerestory_Bay%02d'%i,'foreground_wall')
    wall_piece('ClerestoryMasonry','z',a,b,5.95,6.65,7,.28,'stone')

# S2, measured 2.4m -> 0m in two real eight-riser flights with landing.
STAIR=[[-2,2.4,3],[-2,1.2,6.2],[-2,1.2,7.4],[-2,0,10.6],[-2,0,11.8]]
MAN['stairs'].append({'id':'S2','path_xyz':STAIR,'width':2.0,'risers':16,'riser_m':.15,'tread_m':.4,'group':'Stair_S2','physics_hint':'Use path as continuous walk support; mesh retains real steps, do not treat all stair AABBs as infinite 2D walls'})
group('Stair_S2','permanent')
for j in [0,2]:
    a,b=STAIR[j],STAIR[j+1]
    for i in range(8):
        z=a[2]+(i+.5)*.4;y=a[1]-(i+1)*.15
        box('S2_actual_step',(-2,(y-.24)/2,z),(2,y+.24,.4),'stone',.012,True,'stair_step')
        box('S2_nosing',(-2,y+.008,z-.18),(2.04,.035,.065),'cut',.005)
floor_region('S2_middle_landing',[-3,6.2,2,1.2],1.2,(),tiles=False)
floor_region('S2_lower_landing',[-3,10.6,3,2.4],0,(),tiles=False)
floor_region('S2_upper_landing',[-3,2,3.5,1],2.4,(),tiles=False)
floor_region('S2_upper_door_apron',[-1,3,1.5,1],2.4,(),tiles=False)
for x in [-3.05,-.95]:
    for j in [0,2]:
        a,b=STAIR[j],STAIR[j+1];beam('S2_handrail',(x,a[1]+.95,a[2]),(x,b[1]+.95,b[2]),.065,.065,'iron')
    beam('S2_landing_handrail',(x,2.15,6.2),(x,2.15,7.4),.065,.065,'iron')
    for z,y in [(3,2.4),(6.2,1.2),(7.4,1.2),(10.6,0)]:box('S2_railpost',(x,y+.47,z),(.07,.94,.07),'iron',.008,True,'railing')
# The high landing is borne by real masonry, with clear lower doorway kept free.
box('S2_upper_landing_support',(-2,1.05,2.25),(2.0,2.1,.5),'stone',.02,True,'stair_support')
# Real retaining boundaries: lower landing only opens through the west ground door.
for ident,c,size in [('West',(-3.2,1.05,11.8),(.35,2.1,2.75)),
                     ('South',(-1.65,1.05,13.2),(3.45,2.1,.35)),
                     ('NorthReturn',(-.5,1.05,10.4),(1.0,2.1,.3))]:
    if ident=='South':group('Wall_S2Lower_South','foreground_wall')
    else:GROUP=GROUPS['Stair_S2'];ORIGIN=(0,0,0)
    box('S2_lower_retaining_'+ident,c,size,'stone',.02,True,'retaining_wall')
    box('S2_lower_coping_'+ident,(c[0],2.13,c[2]),(size[0]+.08,.10,size[2]+.08),'cut',.012)

# South bank, real empty tailrace, 4x3 public bridge and one side of the forecourt.
group('Floor_NorthTailraceBank','permanent');floor_region('north_tailrace_bank',[0,20,26,1.5])
group('TailraceStructure','permanent')
box('TailraceEmptyStoneBed',(13,-1.9,23),(26,.2,3),'dark',.01,True,'channel_bed')
for z in [21.5,24.5]:
    box('TailraceRetainingWall',(13,-.9,z),(26,1.8,.2),'stone',.015,True,'channel_wall')
    for a,b in [(0,12),(16,26)]:box('TailraceCoping',((a+b)/2,.05,z),(b-a,.16,.28),'cut',.012)
MAN['holes'].append({'id':'south_tailrace','rect':[0,21.5,26,3],'bed_height':-1.8,'water_generated':False})
group('Floor_SouthBankAndCourt','permanent');floor_region('south_bank',[0,24.5,26,1.5]);floor_region('forecourt_sample',[0,26,26,6])
group('BridgeDeck','dynamic_bridge',origin=(14,.04,24.5))
for i in range(8):box('BridgeOakPlank',(-1.75+i*.5,-.04,-1.5),(.48,.08,3.0),'wood',.008)
for x in [-1.5,1.5]:box('BridgeUnderBeam',(x,-.14,-1.5),(.18,.20,3.1),'wood_dark',.012)
for x in [-1.9,1.9]:
    beam('BridgeRail',(x,.95,-3),(x,.95,0),.065,.065,'iron')
    for z in [-2.85,-1.5,-.15]:box('BridgeRailPost',(x,.45,z),(.07,.9,.07),'iron',.008)
MAN['surfaces'].append({'id':'public_bridge','rect':[12,21.5,4,3],'height':.04,'group':'BridgeDeck','conditional':'bridge_down'})
MAN['colliders'].append({'id':'BridgeDeckSupport','center':[14,0,23],'size':[4,.08,3],'kind':'dynamic_bridge_support','group':'BridgeDeck','conditional':'bridge_down'})
group('BridgeAbutments','permanent')
for z in [21.28,24.72]:
    for x in [11.7,16.3]:
        box('BridgeHingeStone',(x,.15,z),(.45,.6,.5),'cut',.02,True,'bridge_abutment')
        box('BridgeHingePlate',(x,.30,z),(.32,.035,.40),'iron',.004)
MAN['anchors']={'west_ground_entry':[0,0,12],'west_upper_door':[0,2.4,3],
    'north_work_exit':[4,0,2],'wheel_gate_opening':{'plane_z':7,'x_range':[3,4.5],'floor_y':0},
    'south_entry':[10,0,20],'east_service_entry':[26,0,12],
    'boss':[20.25,0,5.25],'player_encounter_start':[10.25,0,5.25],
    'projectile_clear_line':[[10.25,.7,5.25],[20.25,.7,5.25]],
    'public_bridge_pivot':[14,.04,24.5],'bridge_rope_suggested':[14,1.025,18.7],
    'wheel_socket':[20.25,0,3.25],
    'bridge_rope_note':'V2 unchanged interior release fork. South standing point Z24.65 is 5.95m away, beyond420px/80. South facade remains actual blocking wall; root tests original range/input and true LOS.'}
group('BridgeReleaseFork','permanent')
for x in [13.78,14.22]:
    box('ReleaseForkUpright',(x,.7,18.7),(.09,1.4,.10),'iron',.01,True,'release_bracket')
beam('ReleaseForkTop',(13.73,1.4,18.7),(14.27,1.4,18.7),.10,.10,'iron')
# Fixed pulley route exits through the actual south doorway transom. The burnable
# rope itself and moving bridge cable must be supplied/bound by root, not faked here.
beam('FixedReleaseCable',(14,1.4,18.7),(10,2.7,19),.025,.025,'iron')
beam('FixedCableThroughDoor',(10,2.7,19),(10,2.7,21),.025,.025,'iron')
beam('FixedBridgeHeaderCable',(10,2.7,21),(14,2.7,21),.025,.025,'iron')
MAN['local_adjustments'] += ['S2 upper landing ends atZ3 where flight starts; east L-apron and interior2x2 corner connect real west upper door without covering stair steps',
    'S2 lower landing west/south/north return are actual retaining walls, not floor-region invisible boundaries',
    'Zero-height .5x.5 wheel bearing island stands from pit bed-1.45 toY0; root uses actual support, not fake ground',
    'Bridge release retains V2 Z18.7 instead of unsafe earlier20.3; pulley uses real south door aperture',
    'Facade pilaster bays align Z0/5/10/15/20 with roof trusses; three short steam nozzles are below north gallery slab']
MAN['structural_notes']=['Full main roof6.6/9.2 and full outer walls exist in GLB; never use permanent half-walls',
    'Roof panels/trusses/foreground wall bays are separate semantic groups; no cross-bay material batching',
    'No support post is placed on z5.25 between x10.25 and20.25',
    'Empty water courses and wheel pit are actual floor cuts with beds below; no water or wheel/boss proxies exported',
    'Manifest colliders include height and kind. Gallery slabs/stair steps are support volumes, NOT infinite 2D foot walls',
    'Roof and gallery coarse surfaces are not automatically gameplay access; only listed walk surfaces/stair path are intended']
MAN['material_revision']={'id':'v3','new_images':False,
    'changes':['reuse packed stone colour/normal PNGs in standard glTF-compatible Principled image nodes',
               'wall/cut/floor tinted texture factors; rough stone, reduced low-frequency normal strength; stone UV 3 repeats/m',
               'remove support slab top render faces covered by flags; uncovered grout caps retained; all vertices/colliders/height semantics unchanged',
               'S2 south retaining wall split into own foreground occlusion group; full2.1m wall height retained'],
    'not_fixed':['exterior stair lacks terrain/context; material cannot fill missing site',
                 'generic broad wall geometry/architectural composition still requires independent GPU review']}

# Save the complete editable building before any review-only cutaway or batching.
bpy.context.scene['editing']='All structural groups are editable; render cuts never remove exported walls/roof.'
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/waterhall.blend'))

# Export evaluated meshes; retain structural groups even when materials are shared.
all_meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in all_meshes:o.select_set(True)
bpy.context.view_layer.objects.active=all_meshes[0];bpy.ops.object.convert(target='MESH')
for root in GROUPS.values():
    batches={}
    for ob in list(root.children):
        if ob.type=='MESH':batches.setdefault(ob.data.materials[0].name,[]).append(ob)
    for mat,obs in batches.items():
        bpy.ops.object.select_all(action='DESELECT')
        for ob in obs:ob.select_set(True)
        bpy.context.view_layer.objects.active=obs[0]
        if len(obs)>1:bpy.ops.object.join()
        bpy.context.object.name=root.name+'__'+mat
    MAN['occlusion_groups'][root.name]['nodes']=[o.name for o in root.children if o.type=='MESH']
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/waterhall.glb'),export_format='GLB',export_yup=True,export_apply=True,export_extras=True)
triangles=0
for ob in bpy.context.scene.objects:
    if ob.type=='MESH':ob.data.calc_loop_triangles();triangles+=len(ob.data.loop_triangles)
MAN['counts']={'groups':len(GROUPS),'triangles':triangles,'colliders':len(MAN['colliders']),'surfaces':len(MAN['surfaces'])}
(ROOT/'art/waterhall_manifest.json').write_text(json.dumps(MAN,ensure_ascii=False,indent=2),encoding='utf-8')
print('WATERHALL_EXPORTED',MAN['counts'])

if OPT.render:
    scene=bpy.context.scene
    scene.render.engine='CYCLES';scene.cycles.samples=24
    try:scene.render.engine='BLENDER_EEVEE_NEXT'
    except TypeError:pass
    scene.render.resolution_x=1600;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    scene.world.use_nodes=True;bg=scene.world.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.23,.28,.36,1);bg.inputs['Strength'].default_value=.65
    def light(name,typ,point,energy,color,size=8):
        data=bpy.data.lights.new(name,typ);data.energy=energy;data.color=color
        if typ=='AREA':data.shape='DISK';data.size=size
        ob=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(ob);ob.location=P(point)
        ob.rotation_euler=(Vector(P((13,0,10)))-ob.location).to_track_quat('-Z','Y').to_euler();return ob
    key=light('Review sun','SUN',(8,15,20),2.0,(1,.87,.69));key.data.angle=.06
    light('North clerestory daylight','AREA',(13,10,-3),3500,(.64,.76,1),16)
    light('Court fill','AREA',(13,9,28),2800,(1,.78,.56),16)
    camera=bpy.data.objects.new('ReviewCamera',bpy.data.cameras.new('ReviewCamera'));bpy.context.collection.objects.link(camera);scene.camera=camera;camera.data.type='ORTHO'
    def capture(name,target,pos,scale,cut=False):
        for key,root in GROUPS.items():
            root.hide_render=False
            for ob in root.children:ob.hide_render=False
            if cut and (key.startswith('Roof_') or key.startswith('Wall_South') or key=='Gable_South'):
                for ob in root.children:ob.hide_render=True
        camera.location=P(pos);camera.rotation_euler=(Vector(P(target))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.ortho_scale=scale
        scene.render.filepath=str(REPORT/(REV+'-'+name+'.png'));bpy.ops.render.render(write_still=True)
    capture('exterior',(12,2,12),(42,34,50),48,False)
    capture('cutaway',(12,1.2,14),(12,29.87,34.08),48,True)
    capture('play-scale',(15,1.0,5.25),(15,20.66,19.02),18.4,True)
    print('WATERHALL_RENDERS',REV)
