extends Node2D
## Godot light falloff only. Does not generate or replace terrain/sprite art.
var ambient := Color("#a3a4ba")
var positions: Array[Vector2]=[]
var colors: Array[Color]=[]
var energies := PackedFloat32Array()
var radii := PackedInt32Array()
const Art=preload("res://scripts/world/academy_art.gd")
func _ready() -> void:
	if not has_node("Ambient"):build_lights()
	make_contacts()
func build_lights() -> void:
	var tone:=CanvasModulate.new();tone.name="Ambient";tone.color=ambient;add_child(tone)
	tone.owner=get_parent()
	for i in positions.size():
		var light:=PointLight2D.new();light.name="Pool"+str(i);light.position=positions[i]
		light.texture=falloff(radii[i]);light.texture_scale=2
		light.color=colors[i];light.energy=energies[i];light.shadow_enabled=false
		add_child(light)
		light.owner=get_parent()
func make_contacts() -> void:
	var fixtures: Node2D=get_parent().get_node("Fixtures")
	for object in fixtures.get_children():
		if object is Sprite2D and (object.has_node("Footprint") or object.name=="Mentor") and not object.has_node("ContactShadow"):
			var shadow:=Sprite2D.new();shadow.name="ContactShadow"
			shadow.texture=load("res://assets/interiors/academy/lighting/shadow_small.png") if object.get_meta("module_id","") in ["chair","plant_round"] else Art.texture("shadow")
			shadow.set_meta("module_id","contact_shadow_small" if object.get_meta("module_id","") in ["chair","plant_round"] else "contact_shadow");shadow.set_meta("pack","academy_native")
			shadow.z_index=-1;shadow.modulate.a=0.35 if object.name=="Mentor" else 0.24
			object.add_child(shadow)
			shadow.owner=get_parent()
		if object.name=="ReadingHearth" and not object.has_node("FireboxOpening"):add_hearth_fire(object)
func falloff(radius: int) -> GradientTexture2D:
	var gradient:=Gradient.new();gradient.offsets=PackedFloat32Array([0.0,0.35,1.0]);gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0.55),Color(1,1,1,0)])
	var texture:=GradientTexture2D.new();texture.width=radius;texture.height=radius;texture.gradient=gradient
	texture.fill=GradientTexture2D.FILL_RADIAL;texture.fill_from=Vector2(0.5,0.5);texture.fill_to=Vector2(1,0.5)
	return texture
func add_hearth_fire(hearth: Sprite2D) -> void:
	# Keep complete source frames. The masonry opening clips the effect in the world,
	# instead of cutting a moving component in half inside its sprite-sheet region.
	var opening:=Control.new();opening.name="FireboxOpening";opening.position=Vector2(-8,-12);opening.size=Vector2(16,9);opening.clip_contents=true;opening.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hearth.add_child(opening)
	opening.owner=get_parent()
	var flame:=AnimatedSprite2D.new();flame.name="OriginalFlame";flame.position=Vector2(8,16)
	flame.set_meta("module_id","hearth_flame");flame.set_meta("pack","retro")
	flame.centered=false;flame.offset=Vector2(-8,-32)
	var frames:=SpriteFrames.new();frames.set_animation_speed("default",7)
	for i in 6:
		var image:=AtlasTexture.new();image.atlas=Art.FIRE
		image.region=Rect2(i*16,0,16,32);frames.add_frame("default",image)
	flame.sprite_frames=frames
	var emission:=CanvasItemMaterial.new();emission.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED;flame.material=emission
	opening.add_child(flame);flame.owner=get_parent();flame.autoplay="default";flame.play()
