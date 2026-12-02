extends Node2D
## Native-pixel collision/Y-sort verification. Original protagonist atlas is unchanged.
var player: CharacterBody2D
var sprite: Sprite2D
var automated := false
var phase := 0.0

func _ready() -> void:
	var camera := Camera2D.new()
	camera.position = Vector2(96,80)
	camera.zoom = Vector2(3,3)
	add_child(camera)
	camera.make_current()
	player = CharacterBody2D.new()
	player.name = "Player"
	player.position = Vector2(128,132)
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6
	collider.shape = circle
	player.add_child(collider)
	$Fixtures.add_child(player)
	sprite = Sprite2D.new()
	sprite.texture = Wizard.APPRENTICE_SHEET
	sprite.hframes = 10
	sprite.vframes = 4
	sprite.centered = false
	sprite.offset = -Wizard.APPRENTICE_FEET
	player.add_child(sprite)
	var ui := CanvasLayer.new()
	add_child(ui)
	var title := Label.new()
	title.position = Vector2(40,24)
	title.theme = Game.theme
	title.text = "室内建筑验证 · 12×10 / 16px 原始素材 / 3倍整数显示"
	ui.add_child(title)
	var hint := Label.new()
	hint.position = Vector2(40,670)
	hint.theme = Game.theme
	hint.text = "WASD / 方向键移动 · 绕过桌子检查前后遮挡 · 南侧为嵌入边界的开放门洞"
	ui.add_child(hint)
	if "--verify-room" in OS.get_cmdline_user_args():
		automated = true
		verify()

func _physics_process(delta: float) -> void:
	if not automated:
		var input := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		player.velocity = input.normalized()*80
		player.move_and_slide()
	animate(delta)

func animate(delta: float) -> void:
	phase += player.velocity.length()*delta
	var v := player.velocity
	var direction := (1 if v.x<0 else 2) if absf(v.x)>absf(v.y) else (3 if v.y<0 else 0)
	sprite.frame_coords = Vector2i(2+int(phase/10)%4 if v.length()>1 else 0,direction)
	sprite.position = player.position.round()-player.position

func move_to(point: Vector2) -> bool:
	for frame in range(300):
		await get_tree().physics_frame
		var offset := point-player.position
		if offset.length()<0.8:
			player.velocity = Vector2.ZERO
			return true
		player.velocity = offset.normalized()*70
		player.move_and_slide()
	return false

func shot(name: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://reports/semantic-audit/"+name+".png")

func verify() -> void:
	await shot("validation-12x10-front")
	var success := await move_to(Vector2(165,132))
	success = await move_to(Vector2(165,99)) and success
	success = await move_to(Vector2(128,99)) and success
	await shot("validation-12x10-behind")
	# Walk into the table from its front: the feet collider must stop before it.
	success = await move_to(Vector2(165,99)) and success
	success = await move_to(Vector2(165,132)) and success
	success = await move_to(Vector2(128,132)) and success
	for i in 30:
		await get_tree().physics_frame
		player.velocity = Vector2(0,-70)
		player.move_and_slide()
	var collision_ok := absf(player.position.y-123.0)<0.2
	player.velocity = Vector2.ZERO
	await shot("validation-12x10-contact")
	print("Semantic room: walking around table=",success," collision=",collision_ok," contact feet=",player.position)
	get_tree().quit(0 if success and collision_ok else 1)
