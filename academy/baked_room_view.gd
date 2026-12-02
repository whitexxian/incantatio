extends "res://academy/room_view.gd"
const Store=preload("res://academy/academy_store.gd")
var beacons: Array=[]
var records: Array=[]
var crystal_pivot: Node3D

func configure(description: Dictionary, world: World, assets: RefCounted) -> void:
	desc=description;model=world;bank=assets;position=desc.origin
	var scenery: Node3D=load("res://scenes/academy3d/"+str(desc.id)+".tscn").instantiate()
	add_child(scenery)
	for mesh in scenery.find_children("*","MeshInstance3D",true,false):
		if mesh.has_meta("academy_occluder"):wall_meshes.append(mesh)
	for item in scenery.find_children("*","Node3D",true,false):
		if item.has_meta("goal_beacon"):beacons.append(item)
		if item.has_meta("goal_recorded"):records.append(item)
	crystal_pivot=scenery.find_child("CrystalPivot",true,false)
	connection_left=scenery.find_child("DoorLeafL",true,false);connection_right=scenery.find_child("DoorLeafR",true,false)
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/rooms/"+str(desc.id)+"-layout.json"))
	var footprints: Array=Store._decode(data.get("extra_collisions",[]))
	for footprint in footprints:
		var body:=StaticBody2D.new();model.obj_layer.add_child(body);body.collision_layer=1
		model._add_rect(body,footprint);furniture_footprints.append(footprint)
	_build_live_mechanisms()
	Elemental.build_live(self)

func sync() -> void:
	super.sync()
	for beacon in beacons:beacon.visible=not Game.is_done(str(desc.id))
	for record in records:record.visible=Game.is_done(str(desc.id))
	if crystal_pivot:crystal_pivot.rotation.y=sin(model.t*.35)*.16
