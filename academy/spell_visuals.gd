extends RefCounted
## View-only adapter for the concrete Magic.plan dictionary. All positions are
## canonical rule pixels / 80 plus the resident world's descriptor origin.
## Hook update_preview after Academy._update_preview; emit only on cast_finished.
const SCALE := 80.0
const MAX_TARGETS := 16
const MAX_EVENTS := 4
const LIFETIME := .72
var preview_root: Node3D
var preview_items: Array = []

func dispose() -> void:
	if is_instance_valid(preview_root):preview_root.queue_free()
	preview_items.clear();preview_root=null

func update_preview(academy: Node3D) -> void:
	if not is_instance_valid(academy):dispose();return
	if is_instance_valid(preview_root) and preview_root.get_parent()!=academy:dispose()
	if not is_instance_valid(preview_root):
		preview_items.clear()
		preview_root=Node3D.new();preview_root.name="SpellTargetPreview"
		academy.add_child(preview_root)
	preview_root.visible=not academy.overlay and academy.wand_drawn and not academy.transitioning
	for item in preview_items:item.root.hide()
	var p: Dictionary=academy.preview
	if not preview_root.visible or not p.get("ok",false):return
	var caster=academy.player_model
	if not is_instance_valid(caster) or not caster.alive:return
	var origin:=_origin(academy,academy.model)
	var color_: Color=Magic.VERB_COLOR.get(p.verb,Color.WHITE)
	if p.get("cost",0.0)>caster.mana:color_=Color(.58,.34,.28)
	var targets: Array=p.targets
	var count:=mini(targets.size(),MAX_TARGETS)
	if p.verb=="crea":count=1
	while preview_items.size()<count:preview_items.append(_new_preview(preview_root))
	for i in count:
		var item: Dictionary=preview_items[i]
		var pos: Vector3
		var radius: float
		var direction:=Vector3.ZERO
		var blocked:=false
		if p.verb=="crea":
			pos=origin+Vector3(p.pos.x/SCALE,_creation_height(p,academy.model)/SCALE,p.pos.y/SCALE)
			var size_: Vector2=Lex.KIND_DATA[p.recipe.kind].size
			radius=maxf(size_.x,size_.y)/SCALE*.6+.08
			item.root.set_meta("plan_target",0)
		else:
			var target=targets[i]
			if not is_instance_valid(target) or not target.alive:continue
			pos=_entity_point(target,origin)
			radius=_radius(target)
			item.root.set_meta("plan_target",target.get_instance_id())
			if p.verb in ["leva","trahe","iace"]:
				blocked=not Magic.motion_obstruction(target).is_empty()
				if not blocked:direction=_direction(p,target,caster,i,targets.size())
		item.root.show();item.root.position=pos+Vector3(0,.025,0)
		item.root.set_meta("rule_height",pos.y-origin.y)
		item.ring.scale=Vector3(radius,.20,radius)
		var tint:=Color(.66,.27,.22) if blocked else color_
		_set_tint(item.material,tint,.65)
		var time_: float=Time.get_ticks_msec()/1000.0
		for k in item.dots.size():
			var dot: MeshInstance3D=item.dots[k]
			dot.visible=not direction.is_zero_approx() and not blocked
			var phase:=fposmod(time_*1.4+k*.3,1.0)
			dot.position=direction*(.13+phase*.58)+Vector3(0,.09,0)

static func emit_effect(academy: Node3D, plan: Dictionary, caster) -> void:
	# Invalid/replanned failures never reach an effect. Motion obstruction can
	# still occur in an otherwise valid plan, so filter exactly as execute does.
	if not is_instance_valid(academy) or not plan.get("ok",false) or not is_instance_valid(caster):return
	var verb: String=plan.get("verb","")
	if not verb in Magic.VERB_COLOR:return
	var origin:=_origin(academy,caster.world)
	var event:=FxEvent.new();event.name="Spell_"+verb
	event.lib=load("res://academy/spell_visuals.gd")
	event.academy_ref=weakref(academy);event.world_ref=weakref(caster.world)
	event.set_meta("spell_event",true)
	var targets: Array=plan.get("targets",[])
	if verb=="crea":
		if not plan.has("pos") or not plan.has("recipe"):event.free();return
		var point:=origin+Vector3(plan.pos.x/SCALE,_creation_height(plan,caster.world)/SCALE,plan.pos.y/SCALE)
		event.add_cue(point,.34,verb,_result_color(plan),Vector3.ZERO,null,origin)
	else:
		for i in mini(targets.size(),MAX_TARGETS):
			var target=targets[i]
			if not is_instance_valid(target):continue
			if verb in ["leva","trahe","iace"]:
				if not target.alive or not Magic.motion_obstruction(target).is_empty():continue
			var direction:=_direction(plan,target,caster,i,targets.size()) if verb in ["leva","trahe","iace"] else Vector3.ZERO
			var color_: Color=_result_color(plan)
			var mode:=verb
			if verb=="muta":mode=_mutation_mode(plan)
			event.add_cue(_entity_point(target,origin),_radius(target),mode,color_,direction,target if verb!="solve" else null,origin)
	if event.cues.is_empty():event.free();return
	# Bound even unusually rapid simultaneous player/opponent casts.
	var active: Array=[]
	for node in academy.get_children():
		if node.get_meta("spell_event",false) and not node.is_queued_for_deletion():active.append(node)
	while active.size()>=MAX_EVENTS:active.pop_front().queue_free()
	academy.add_child(event)

static func _origin(academy: Node3D, world) -> Vector3:
	if not is_instance_valid(world):return Vector3.ZERO
	var id: String=world.level.get("id","")
	return academy.descriptors.get(id,{}).get("origin",Vector3.ZERO)

static func _entity_point(target, origin: Vector3) -> Vector3:
	return origin+Vector3(target.global_position.x/SCALE,target.height/SCALE,target.global_position.y/SCALE)

static func _radius(target) -> float:
	var size_: Vector2=target.get_rect().size
	return clampf(maxf(size_.x,size_.y)/SCALE*.65+.07,.18,.65)

static func _direction(p: Dictionary, target, caster, i: int, n: int) -> Vector3:
	var goal: Vector2=Magic.goal_for(p,target,caster,i,n)
	var flat: Vector2=(goal-target.global_position).normalized()
	if p.verb=="leva":return Vector3(flat.x*.35,.8,flat.y*.35).normalized()
	if flat.is_zero_approx() and p.verb=="iace":flat=caster.heading
	return Vector3(flat.x,0,flat.y)

static func _creation_height(p: Dictionary, world) -> float:
	# Same altitude contract as Magic.execute, including frozen pit creations.
	var floor_: float=maxf(world.ground_height(p.pos),0.0)
	var anchor=p.anchor_ent
	if p.prep=="super":return maxf(floor_,anchor.height if is_instance_valid(anchor) else floor_)+67.0
	if world.ground_height(p.pos)<0 and "gelidus" in p.recipe.quals:return 9.0
	return floor_

static func _mutation_mode(p: Dictionary) -> String:
	for pred in p.ast.preds:
		if not pred.neg and pred.w in ["ardens","gelidus","magnes","gravis","levis"]:return pred.w
	return "muta"

static func _result_color(p: Dictionary) -> Color:
	var palette:={"ferrum":Color(.66,.78,.88),"lapis":Color(.69,.59,.43),"lignum":Color(.64,.39,.19),"glacies":Color(.38,.79,.96),"charta":Color(.87,.77,.55),"ardens":Color(1,.35,.10),"gelidus":Color(.30,.72,.98),"magnes":Color(.67,.43,.95),"gravis":Color(.56,.44,.70),"levis":Color(.61,.91,.76)}
	var color_: Color=Magic.VERB_COLOR.get(p.verb,Color.WHITE)
	if p.verb=="muta":
		for pred in p.ast.preds:
			if not pred.neg and palette.has(pred.w):color_=palette[pred.w]
	elif p.verb=="crea":
		color_=palette.get(p.recipe.material,color_)
		for qual in p.recipe.quals:
			if palette.has(qual):color_=palette[qual]
	return color_

static func _material(color_: Color, alpha: float) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test=false;mat.emission_enabled=true;mat.emission_energy_multiplier=.45
	_set_tint(mat,color_,alpha);return mat

static func _set_tint(mat: StandardMaterial3D, color_: Color, alpha: float) -> void:
	mat.albedo_color=Color(color_,alpha);mat.emission=color_

static func _ring(parent: Node3D, mat: Material) -> MeshInstance3D:
	var mesh:=TorusMesh.new();mesh.inner_radius=.91;mesh.outer_radius=1.0
	mesh.rings=24;mesh.ring_segments=5
	var item:=MeshInstance3D.new();item.mesh=mesh;item.material_override=mat
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(item);return item

static func _dot(parent: Node3D, mat: Material) -> MeshInstance3D:
	var mesh:=SphereMesh.new();mesh.radius=.025;mesh.height=.05;mesh.radial_segments=6;mesh.rings=3
	var item:=MeshInstance3D.new();item.mesh=mesh;item.material_override=mat
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(item);return item

static func _new_preview(parent: Node3D) -> Dictionary:
	var root:=Node3D.new();parent.add_child(root)
	var mat:=_material(Color.WHITE,.65)
	var ring:=_ring(root,mat);ring.scale.y=.20
	var dots: Array=[]
	for i in 3:dots.append(_dot(root,mat))
	return {"root":root,"ring":ring,"dots":dots,"material":mat}

class FxEvent extends Node3D:
	var lib: Script
	var academy_ref: WeakRef
	var world_ref: WeakRef
	var cues: Array=[]
	var age:=0.0
	func add_cue(point: Vector3, radius: float, mode: String, color_: Color, direction: Vector3, target, origin: Vector3) -> void:
		var root:=Node3D.new();add_child(root);root.position=point+Vector3(0,.035,0)
		var mat=lib._material(color_,.85)
		var ring=lib._ring(root,mat);ring.scale=Vector3(radius,.22,radius)
		var dots: Array=[]
		for i in 4:dots.append(lib._dot(root,mat))
		cues.append({"root":root,"ring":ring,"material":mat,"dots":dots,"mode":mode,"color":color_,"radius":radius,"direction":direction,"target":weakref(target) if is_instance_valid(target) else null,"origin":origin,"point":point})
	func _process(delta: float) -> void:
		age+=delta
		var academy=academy_ref.get_ref()
		if age>=LIFETIME or not is_instance_valid(academy) or academy.model!=world_ref.get_ref():queue_free();return
		var t:=clampf(age/LIFETIME,0,1)
		for cue in cues:
			var target=cue.target.get_ref() if cue.target!=null else null
			if is_instance_valid(target) and target.alive:cue.root.position=lib._entity_point(target,cue.origin)+Vector3(0,.035,0)
			var mode: String=cue.mode
			lib._set_tint(cue.material,cue.color,(1.0-t)*.8)
			var radius: float=cue.radius
			var expansion:=1.0+t*.9
			if mode in ["crea","gravis"]:expansion=1.65-t*.65
			cue.ring.scale=Vector3(radius*expansion,.22,radius*expansion)
			cue.ring.position.y=radius if mode=="magnes" else t*.32 if mode in ["leva","levis"] else 0.0
			if mode=="magnes":cue.ring.rotation=Vector3(PI/2,age*3,0)
			elif mode=="solve":cue.ring.rotation.z=t*.35
			for i in cue.dots.size():
				var dot: MeshInstance3D=cue.dots[i]
				var phase:=fposmod(t*1.4+i*.21,1.0)
				var angle: float=i*TAU/4+age*1.4
				if mode in ["trahe","iace","leva"]:
					dot.position=cue.direction*(.10+phase*(.70 if mode=="iace" else .48))+Vector3(0,.10,0)
				elif mode=="crea":dot.position=Vector3(cos(angle),.4,sin(angle))*(1.0-t)*radius*1.6
				elif mode in ["ardens","levis"]:dot.position=Vector3(cos(angle)*radius*.6,phase*.55,sin(angle)*radius*.6)
				elif mode=="gravis":dot.position=Vector3(cos(angle)*radius*.8,(1-phase)*.35,sin(angle)*radius*.8)
				else:dot.position=Vector3(cos(angle)*radius*expansion,.12+sin(angle+age*2)*.06,sin(angle)*radius*expansion)
