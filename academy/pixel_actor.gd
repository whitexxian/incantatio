extends CharacterBody3D

var sprite: AnimatedSprite3D
var facing := 0
var casting := 0.0
var controllable := true
var speed := 2.35
var camera: Camera3D
var blocked := false
var cell_size := Vector2i(36, 38)
var foot_offset_m := 0.64
var visual_profile: Dictionary = {}

func setup(texture: Texture2D, columns: int, is_player: bool, profile: Dictionary = {}) -> void:
	controllable = is_player
	visual_profile = profile.duplicate()
	cell_size = Vector2i(texture.get_width() / columns, texture.get_height() / 4)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.21
	capsule.height = 1.10
	shape.shape = capsule
	shape.position.y = 0.55
	add_child(shape)
	sprite = AnimatedSprite3D.new()
	sprite.name = "PixelActor"
	# Both atlas sizes occupy the original 1.52m plane height. Physics is independent.
	sprite.pixel_size = profile.get("pixel_size", 1.52 / float(cell_size.y))
	foot_offset_m = profile.get("foot_offset_m", (50.0 - cell_size.y / 2.0) * sprite.pixel_size if cell_size.y == 52 else 0.64)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.3
	sprite.shaded = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Full billboard raises its bottom toward the eye; vertical center compensates,
	# keeping the visible paw pixels at the physical foot for all camera angles.
	sprite.offset = Vector2(0, 0)
	sprite.position.y = 0.68
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in 4:
		for state in ["idle", "walk", "cast"]:
			var key: String = state + str(row)
			frames.add_animation(key)
			var timing: Dictionary = visual_profile.get("timing", {})
			frames.set_animation_speed(key, timing.get(state + "_fps", 9.0 if state == "walk" else 7.0))
			var indices: Array = [0, 1] if columns == 2 else ([2, 3, 4, 5] if state == "walk" else ([6, 7, 8] if state == "cast" else [0]))
			for index in indices:
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = Rect2(index * cell_size.x, row * cell_size.y, cell_size.x, cell_size.y)
				frames.add_frame(key, atlas)
	sprite.sprite_frames = frames
	add_child(sprite)
	sprite.play("idle0")
	# Real shadow caster, invisible to the color pass. Approximate soft footprint.
	var proxy := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.30
	proxy.mesh = mesh
	proxy.position.y = 0.16
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(proxy)

func _physics_process(delta: float) -> void:
	if sprite == null:
		return
	casting = maxf(0, casting - delta)
	var input := Vector2.ZERO
	if controllable and not blocked:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var motion := Vector3.ZERO
	if input.length() > 0 and camera:
		var right := camera.global_basis.x
		var forward := -camera.global_basis.z
		right.y = 0
		forward.y = 0
		motion = (right.normalized() * input.x - forward.normalized() * input.y).normalized()
		facing = (1 if input.x < 0 else 2) if absf(input.x) > absf(input.y) else (3 if input.y < 0 else 0)
	velocity.x = motion.x * speed
	velocity.z = motion.z * speed
	velocity.y -= 12 * delta
	move_and_slide()
	sprite.play(("cast" if casting > 0 else ("walk" if motion.length() > 0 else "idle")) + str(facing))

func cast() -> void:
	casting = 0.42
