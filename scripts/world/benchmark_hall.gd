extends "res://scripts/world/academy_hall.gd"
## Reuses the normal transit controls and destination signals with the candidate presentation.
var prompt_panel: Panel
var location_panel: Panel
func _ready() -> void:
	super._ready()
	avatar.position=$Layout/Spawn.global_position
	var camera:=get_viewport().get_camera_2d()
	camera.zoom=Vector2(1.5,1.5);camera.position=Vector2(214,30)
	var contact:=Sprite2D.new()
	contact.texture=preload("res://scripts/world/academy_art.gd").texture("shadow")
	contact.scale=Vector2(2,2);contact.z_index=-1;contact.modulate.a=0.35
	avatar.add_child(contact)
	var frame_skin=preload("res://scripts/ui/benchmark_skin.gd")
	for layer in get_children():
		if layer is CanvasLayer:
			layer.layer=1
			var heading: Label=layer.get_child(0)
			heading.name="HallLocation"
			location_panel=Panel.new();location_panel.name="LocationPanel";location_panel.position=Vector2(936,16);location_panel.size=Vector2(328,56);location_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
			location_panel.add_theme_stylebox_override("panel",frame_skin.skin());layer.add_child(location_panel)
			heading.reparent(location_panel)
			heading.add_theme_font_size_override("font_size",22)
			heading.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			heading.grow_horizontal=Control.GROW_DIRECTION_END;heading.grow_vertical=Control.GROW_DIRECTION_END
			heading.position=Vector2(12,4);heading.size=Vector2(304,48);heading.mouse_filter=Control.MOUSE_FILTER_IGNORE
			prompt_panel=Panel.new();prompt_panel.name="PromptPanel";prompt_panel.position=Vector2(16,652);prompt_panel.size=Vector2(320,48);prompt_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
			prompt_panel.add_theme_stylebox_override("panel",frame_skin.skin());layer.add_child(prompt_panel)
			prompt.reparent(prompt_panel);prompt.add_theme_stylebox_override("normal",StyleBoxEmpty.new());prompt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			prompt.grow_horizontal=Control.GROW_DIRECTION_END;prompt.grow_vertical=Control.GROW_DIRECTION_END
			prompt.position=Vector2(12,4);prompt.size=Vector2(296,40);prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if prompt_panel!=null:prompt_panel.visible=prompt.visible
	if location_panel!=null:location_panel.visible=not course.composer.visible
