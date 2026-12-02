extends "res://academy/room_view.gd"
const Factory=preload("res://academy/scene_factory.gd")
var source_environment: Node3D
var crystal_pivot: Node3D
var return_beacon: Node3D

func configure(description: Dictionary, world: World, assets: RefCounted) -> void:
	desc=description;model=world;bank=assets;position=desc.origin
	source_environment=Factory.new().build();add_child(source_environment)
	source_environment.position=Vector3(5,0,4)
	# A continuous academy has one global atmosphere and sun, local lamps stay authored.
	for node in source_environment.get_children():
		if node is WorldEnvironment or node is DirectionalLight3D:node.queue_free()
	var old_book:=source_environment.find_child("PracticeBook",true,false)
	if old_book:old_book.hide()
	crystal_pivot=source_environment.find_child("CrystalPivot",true,false)
	var tray: Node3D=bank.instance("props","ReturnTray");add_child(tray)
	tray.position=_point(model.zones.Z.get_center())
	tray.scale=Vector3(1.0,1,.8)
	return_beacon=bank.instance("props","Crystal");add_child(return_beacon)
	return_beacon.set_meta("goal_beacon",true)
	return_beacon.scale=Vector3.ONE*.2
	sync()

func sync() -> void:
	super.sync()
	if crystal_pivot:
		crystal_pivot.rotation.y=sin(model.t*.35)*.16
	if return_beacon:
		return_beacon.position=_point(model.zones.Z.get_center())+Vector3(0,.5+sin(model.t*2)*.06,0)
		return_beacon.visible=not Game.is_done("l1")

func update_occlusion(_camera: Camera3D, _player_pos: Vector3, _npc_pos:=Vector3.INF) -> void:
	# Original sample uses real low south cutaways; keep its authored north windows.
	pass
