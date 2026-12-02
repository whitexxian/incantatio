extends Node3D
const Academy=preload("res://academy/academy.gd")
const Composition=preload("res://academy/duel_room_decor.gd")
func _ready() -> void:
	Preferences.persist=false
	var academy=Academy.new();add_child(academy)
	academy.set_process(false);academy.set_physics_process(false)
	academy.ui.hide()
	Composition.decorate_hall(academy.hall_view,academy.bank)
	academy.player_view.position=Vector3(2,0,11.2)
	academy.camera.size=13.5
	var target:=Vector3(8,1.1,8.2)
	academy.camera.position=target+academy.camera.basis.z*19
	for frame in 14:await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("res://../../reports/academy/duel-hall-v2-render.png")
	academy.camera.size=17
	target=Vector3(7,1.3,9.8)
	academy.camera.position=target+academy.camera.basis.z*19
	for frame in 5:await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("res://../../reports/academy/duel-hall-wide-render.png")
	print("DUEL_HALL_CAPTURE additions=",academy.hall_view.get_child_count())
	get_tree().quit()
