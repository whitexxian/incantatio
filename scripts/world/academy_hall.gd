extends Node2D
## A transit scene. Archive state stays alive while the player explores the hall.

signal returned
signal next_lesson

var avatar: CharacterBody2D
var sprite: Sprite2D
var prompt: Label
var step := 0.0
var direction := 0
var course
var guide: AnimatedSprite2D

func _ready() -> void:
	course = get_parent()
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position.y = -80
	add_child(camera)
	camera.make_current()
	avatar = CharacterBody2D.new()
	avatar.position = Vector2(240,440)
	avatar.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	avatar.collision_mask = 1
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12
	collider.shape = circle
	avatar.add_child(collider)
	$Fixtures.add_child(avatar)
	sprite = Sprite2D.new()
	sprite.texture = Wizard.APPRENTICE_SHEET
	sprite.hframes = 10
	sprite.vframes = 4
	sprite.centered = false
	sprite.offset = -Wizard.APPRENTICE_FEET
	sprite.scale = Vector2(2, 2)
	var appearance := ShaderMaterial.new()
	appearance.shader = Wizard.STATE_SHADER
	sprite.material = appearance
	avatar.add_child(sprite)
	guide = preload("res://scripts/ui/guide_arrow.gd").new()
	add_child(guide)
	var layer := CanvasLayer.new()
	add_child(layer)
	var heading := Label.new()
	heading.text = "星穹学院 · 东翼回廊"
	heading.position = Vector2(400,16)
	heading.size = Vector2(480,60)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_stylebox_override("normal",preload("res://scripts/ui/academy_ui.gd").skin("book_frame",12))
	heading.theme = Game.theme
	heading.add_theme_font_override("font", Game.font_title)
	heading.add_theme_font_size_override("font_size", 26)
	layer.add_child(heading)
	prompt = Label.new()
	prompt.position = Vector2(24, 628)
	prompt.size = Vector2(320, 48)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.theme = Game.theme
	prompt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prompt.add_theme_stylebox_override("normal",preload("res://scripts/ui/academy_ui.gd").frame())
	prompt.add_theme_font_size_override("font_size",16)
	layer.add_child(prompt)

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("game_left","game_right","game_up","game_down")
	if course.composer.visible:
		input = Vector2.ZERO
	avatar.velocity = avatar.velocity.move_toward(input.normalized() * Wizard.RUN, 2100 * delta)
	avatar.move_and_slide()
	step += avatar.velocity.length() * delta
	if not input.is_zero_approx():
		direction = (1 if input.x < 0 else 2) if absf(input.x) > absf(input.y) else (3 if input.y < 0 else 0)
	sprite.frame_coords = Vector2i(2 + int(step / 24) % 4 if avatar.velocity.length() > 10 else 0, direction)
	sprite.position = avatar.position.snapped(Vector2(2, 2)) - avatar.position
	if avatar.position.distance_to($Fixtures/ArchiveEntrance.global_position) < 78:
		prompt.text = "返回档案室"
	elif avatar.position.distance_to($Fixtures/ClassroomEntrance.global_position) < 78:
		prompt.text = "进入夹层教室"
	else:
		prompt.text = ""
	prompt.visible = not prompt.text.is_empty() and not course.composer.visible
	guide.point_at($Fixtures/ClassroomEntrance.global_position,not course.composer.visible)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if Preferences.matches(event,"interact") and not prompt.text.is_empty() and not course.composer.visible:
			if avatar.position.x < 640:
				returned.emit()
			else:
				next_lesson.emit()
		else:
			return
		get_viewport().set_input_as_handled()
