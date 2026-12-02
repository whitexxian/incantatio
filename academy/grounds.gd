extends RefCounted
## Everything outside the teaching wings: lawn, the courts left between rooms and
## corridors, corridor end walls, the boundary rows and the approach to the porch.
## Presentation only. Walkable space is still decided by the hall's floor regions.
const Topology = preload("res://academy/topology.gd")
const KIT := "res://assets/models/academy_grounds.glb"
const EDGE := 18.0


static func build(academy: Node3D, parent: Node3D, prototype: bool) -> void:
	var source: Node3D = load(KIT).instantiate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2611
	var grass := _lawn_material()
	var rows := {}
	for room in Topology.rooms(prototype):
		if int(room.row) < 0:continue
		if not rows.has(room.row):rows[room.row] = {"front":float(room.front),"west":-2.0,"east":2.0}
		if room.origin.x < 0:rows[room.row].west = room.origin.x
		else:rows[room.row].east = room.origin.x+float(room.width)
	var last := 0
	for row in rows:last = maxi(last,row)
	var north := -11.0*last-8.0
	# Every bay between a teaching room and the outer wall is a real enclosed space:
	# a cloister garth where it is wide enough to light the rooms, a paved service
	# yard where it is not. Each has its own north wall; the corridor closes the south.
	for row in rows:
		var front: float = rows[row].front
		# Where the last row has no east room, its garth also closes the head of the spine.
		var east: float = -2.0 if row == last and rows[row].east <= 2.0 else rows[row].east
		for bay in [Rect2(-EDGE,front-8,rows[row].west+EDGE,8),Rect2(east,front-8,EDGE-east,8)]:
			if bay.size.x < .5:continue
			if row != last:_run(academy,Vector3(bay.position.x,0,bay.position.y),Vector3(bay.end.x,0,bay.position.y))
			_bay(source,parent,rng,grass,bay)
			if bay.size.x >= 12.0:
				# Dwarf wall of the cloister walk along the corridor side.
				for i in int(bay.size.x/4.0):_place(source,parent,"LowWall4",Vector3(bay.position.x+2.0+i*4.0,0,bay.end.y-.2))
	# Outer shell: full-height walls west, east and north; buttress at every bay.
	_run(academy,Vector3(-EDGE,0,3),Vector3(-EDGE,0,north))
	# The east wall stops short of the row-0 corridor: that end is the east wing door.
	_run(academy,Vector3(EDGE,0,0),Vector3(EDGE,0,north))
	var east_door: Node3D = academy.bank.instance("modules","DoorFrame")
	parent.add_child(east_door)
	east_door.position = Vector3(EDGE,0,1.5)
	east_door.rotation.y = PI/2
	_run(academy,Vector3(-EDGE,0,north),Vector3(rows[last].west if not rows.is_empty() else -2.0,0,north))
	_run(academy,Vector3(-2,0,north),Vector3(EDGE,0,north))
	var z := 1.0
	while z > north:
		for side in [-1.0,1.0]:
			if not (side > 0 and z > 0):_place(source,parent,"Buttress",Vector3(side*(EDGE+.62),0,z),-side*PI/2)
			_place(source,parent,"Eave4",Vector3(side*EDGE,3.6,z-2.0),PI/2)
		z -= 4.0
	var x := -EDGE+2.0
	while x < EDGE:
		_place(source,parent,"Eave4",Vector3(x,3.6,north))
		_place(source,parent,"Buttress",Vector3(x+2.0,0,north-.62),PI)
		x += 4.0
	for side in [-1.0,1.0]:
		_place(source,parent,"CornerTower",Vector3(side*(EDGE+.9),0,north-.9))
		# South towers are shown cut at the same level as the south walls.
		_place(source,parent,"TowerStump",Vector3(side*(EDGE+.9),0,13.9))
		for offset in [0.0,-33.0,-66.0]:
			if 3.0+offset-11.0 > north:_place(source,parent,"TowerStump",Vector3(side*(EDGE+1.6),0,-2.5+offset)).scale = Vector3(.7,1,.7)
	_place(source,parent,"Keep",Vector3(0,0,north-5.6))
	# Laboratory wing limits and the south front.
	for wx in [-16.0,-12.0,-8.0]:academy._hall_wall("SouthWall4",Vector3(wx,0,13),0,Vector3.ONE)
	academy._hall_wall("SouthWall2",Vector3(-5,0,13),0,Vector3.ONE)
	academy._hall_wall("FullWall2",Vector3(-EDGE,0,11.25),PI/2,Vector3(1.75,1,1))
	for rect in [Rect2(-160,north-150,320,150),Rect2(-160,north,160-EDGE,13.3-north),Rect2(66,north,94,13.3-north),Rect2(EDGE,north,48,-40-north),Rect2(EDGE,3.2,48,10.1),Rect2(EDGE,-40,8,40),Rect2(62,-8,4,11.2),Rect2(62,-40,4,18),Rect2(-160,13.3,160-4,3.7),Rect2(4,13.3,156,3.7),Rect2(-160,17,320,150)]:_grass(parent,grass,rect)
	_approach(source,parent,rng)
	z = 12.0
	while z > north-12.0:
		# West boundary row only: the waterworks block stands beyond the east wall.
		for side in [-1.0]:
			_place(source,parent,"Cypress",Vector3(side*(EDGE+6.0+rng.randf_range(-.3,.3)),0,z+rng.randf_range(-.6,.6)),rng.randf()*TAU,rng.randf_range(.9,1.12))
		z -= 5.5
	source.free()

## A straight run of full-height academy wall between two points, in 4 m modules.
static func _run(academy: Node3D, from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < .2:return
	var count := ceili(length/4.0)
	var angle := 0.0 if absf(from.z-to.z) < .01 else PI/2
	for i in count:
		academy._hall_wall("FullWall4",from.lerp(to,(i+.5)/count),angle,Vector3(length/count/4.0,1,1))

static func _bay(source: Node3D, parent: Node3D, rng: RandomNumberGenerator, grass: Material, bay: Rect2) -> void:
	var centre := bay.get_center()
	if bay.size.x >= 4.0:
		_grass(parent,grass,bay)
		# A flagged walk round the garth, lawn and one planted feature in the middle.
		for i in int(bay.size.x/2.0):
			for z in [bay.position.y+1.0,bay.end.y-1.3]:_place(source,parent,"Pavers2",Vector3(bay.position.x+1.0+i*2.0,-.03,z))
		if bay.size.x >= 12.0:
			_place(source,parent,"GardenFountain",Vector3(centre.x,0,centre.y))
			for x in [bay.position.x+2.6,bay.end.x-2.6]:_place(source,parent,"GardenTree",Vector3(x,0,centre.y-.4),rng.randf()*TAU,rng.randf_range(.92,1.05))
			for x in [centre.x-3.4,centre.x+3.4]:_lamp(source,parent,Vector3(x,0,bay.end.y-1.4))
		elif bay.size.x >= 5.5:
			_place(source,parent,"GardenTree",Vector3(centre.x,0,centre.y-.6),rng.randf()*TAU,rng.randf_range(.9,1.0))
			_place(source,parent,"Hedge2",Vector3(centre.x,0,bay.end.y-2.2)).scale.x = minf(1.0,(bay.size.x-2.0)/2.0)
			_lamp(source,parent,Vector3(bay.position.x+.9 if centre.x < 0 else bay.end.x-.9,0,bay.end.y-1.2))
		else:
			_place(source,parent,"Well",Vector3(centre.x,0,centre.y))
			_place(source,parent,"Hedge2",Vector3(centre.x,0,bay.position.y+1.6)).scale.x = (bay.size.x-1.2)/2.0
	else:
		var floor_: Node3D = source.find_child("Pavers2",true,false)
		for i in 4:
			var slab: Node3D = floor_.duplicate()
			parent.add_child(slab)
			slab.position = Vector3(centre.x,-.03,bay.position.y+1.0+i*2.0)
			slab.scale.x = bay.size.x/2.0
		_lamp(source,parent,Vector3(centre.x,0,centre.y))

static func _lawn_material() -> Material:
	var noise := FastNoiseLite.new()
	noise.frequency = .035
	noise.fractal_octaves = 4
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0,.5,1])
	ramp.colors = PackedColorArray([Color(.10,.16,.09),Color(.15,.22,.11),Color(.21,.27,.13)])
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.color_ramp = ramp
	texture.seamless = true
	texture.width = 256
	texture.height = 256
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3(.07,.07,.07)
	material.roughness = 1.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return material

## Grass is laid in pieces around the building; a single sheet would show through
## the open pits of the bridge and conjuration rooms.
static func _grass(parent: Node3D, material: Material, rect: Rect2) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:return
	var plane := PlaneMesh.new()
	plane.size = rect.size
	var lawn := MeshInstance3D.new()
	lawn.name = "Lawn"
	lawn.mesh = plane
	lawn.material_override = material
	lawn.position = Vector3(rect.get_center().x,-.05,rect.get_center().y)
	lawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(lawn)

static func _place(source: Node3D, parent: Node3D, module: String, point: Vector3, angle := 0.0, size_ := 1.0) -> Node3D:
	var item: Node3D = source.find_child(module,true,false).duplicate()
	item.name = module
	parent.add_child(item)
	item.position = point
	item.rotation.y = angle
	item.scale = Vector3.ONE*size_
	return item

static func _lamp(source: Node3D, parent: Node3D, point: Vector3) -> void:
	var post := _place(source,parent,"LampPost",point)
	var light := OmniLight3D.new()
	post.add_child(light)
	light.position.y = 2.1
	light.light_color = Color(1,.72,.42)
	light.light_energy = 1.4
	light.omni_range = 5.5
	light.shadow_enabled = false

static func _approach(source: Node3D, parent: Node3D, rng: RandomNumberGenerator) -> void:
	for i in 9:
		for x in [-1.0,1.0]:_place(source,parent,"Pavers2",Vector3(x,-.03,18.0+i*2.0),0 if (i+int(x))%2 == 0 else PI/2)
	for side in [-1.0,1.0]:
		_place(source,parent,"Pier",Vector3(side*4.3,0,17.3))
		for i in 4:_place(source,parent,"LowWall4",Vector3(side*(6.55+i*4.0),0,17.3))
		_place(source,parent,"Pier",Vector3(side*(8.8+3*4.0)-side*.25+side*2.0,0,17.3))
		for z in [20.5,26.5,32.5]:_lamp(source,parent,Vector3(side*2.7,0,z))
		for z in [23.5,29.5]:_place(source,parent,"Hedge2",Vector3(side*2.9,0,z),PI/2)
		for spot in [Vector2(7.5,22.0),Vector2(12.5,26.5),Vector2(6.8,31.0),Vector2(16.5,21.5)]:
			_place(source,parent,"GardenTree",Vector3(side*spot.x+rng.randf_range(-.5,.5),0,spot.y+rng.randf_range(-.5,.5)),rng.randf()*TAU,rng.randf_range(.95,1.15))
