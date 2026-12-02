extends RefCounted

func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Environment"
	var models := Node3D.new()
	models.name = "Models"
	root.add_child(models)
	for part in ["architecture", "furniture", "props"]:
		var path: String = "res://assets/models/" + part + ".glb"
		if ResourceLoader.exists(path):
			var model: Node3D = load(path).instantiate()
			model.name = part
			models.add_child(model)
	var env_node := WorldEnvironment.new()
	env_node.name = "TwilightAtmosphere"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("111721")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8998bb")
	env.ambient_light_energy = 0.25
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("35445d")
	sky_material.sky_horizon_color = Color("9d8f7b")
	sky_material.ground_horizon_color = Color("9d8f7b")
	sky_material.ground_bottom_color = Color("292735")
	sky.sky_material = sky_material
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.25
	env.ssao_intensity = 1.3
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_bloom = 0.02
	env_node.environment = env
	root.add_child(env_node)
	var key := DirectionalLight3D.new()
	key.name = "WarmLateSun"
	key.rotation_degrees = Vector3(-54, -25, 0)
	key.light_color = Color("ffe0b0")
	key.light_energy = 0.40
	key.light_angular_distance = 0.0
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 35
	root.add_child(key)
	omni(root, "ChandelierWarmth", Vector3(.2, 2.9, -2.1), Color("ffba70"), 2.1, 5.5, true)
	omni(root, "WestPierSconce", Vector3(-1.35, 2.38, -3.1), Color("ffc987"), 1.35, 3.2, true)
	omni(root, "EastPierSconce", Vector3(1.35, 2.38, -3.1), Color("ffd09a"), 1.35, 2.7, false)
	omni(root, "CrystalLight", Vector3(0, 1.55, 0), Color("60dedb"), 1.1, 2.5, false)
	omni(root, "ReadingLamp", Vector3(-3.85, 1.45, -1.55), Color("ffd09c"), 0.8, 2.7, false)
	for x in [-2.7, 0.0, 2.7]:
		var light := SpotLight3D.new()
		light.name = "WindowLight"
		light.position = Vector3(x, 2.65, -3.7)
		root.add_child(light)
		light.look_at_from_position(light.position, Vector3(x - .8, 0, .5))
		light.light_color = Color("9d9bef")
		light.light_energy = 3.0
		light.spot_range = 7
		light.spot_angle = 39
		light.spot_attenuation = 1.0
		light.shadow_enabled = true
	var solids := Node3D.new()
	solids.name = "CollisionTopology"
	root.add_child(solids)
	collider(solids, "Floor", Vector3(0, -.16, 0), Vector3(10.5, .3, 8.5))
	collider(solids, "EntranceStep", Vector3(0, -.18, 4.42), Vector3(2.18, .22, .62))
	for part in ["architecture", "furniture", "props"]:
		var path: String = "res://art/" + part + "_colliders.json"
		if not FileAccess.file_exists(path): continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		var entries: Array = parsed if parsed is Array else parsed.get("colliders", [])
		for entry in entries:
			var p: Array = entry.center
			var s: Array = entry.size
			collider(solids, entry.name, Vector3(p[0], p[2], -p[1]), Vector3(s[0], s[2], s[1]))
	return root

func omni(root: Node, title: String, point: Vector3, color: Color, energy: float, radius: float, shadows: bool) -> void:
	var light := OmniLight3D.new()
	light.name = title
	light.position = point
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.omni_attenuation = 1.7
	light.shadow_enabled = shadows
	light.light_size = 0.0
	root.add_child(light)

func collider(root: Node, title: String, point: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = title.validate_node_name()
	body.position = point
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	root.add_child(body)
