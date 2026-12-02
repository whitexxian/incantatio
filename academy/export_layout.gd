extends Node
const Store=preload("res://academy/academy_store.gd")

func run(academy) -> void:
	DirAccess.make_dir_recursive_absolute("res://scenes/academy3d")
	DirAccess.make_dir_recursive_absolute("res://art/rooms")
	var ids: Array=["l1","l2","l3"] if academy.prototype else Levels.order()+["lab"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--export-ids="):ids=Array(arg.trim_prefix("--export-ids=").split(","))
	for id in ids:
		if not academy.views.has(id):continue
		academy._transfer(id,academy.models[id].player_spawn,false)
		for i in 5:await get_tree().process_frame
		academy._sync_player(1,true)
		var view=academy.views[id]
		for mesh in view.wall_meshes:mesh.visible=true;mesh.set_meta("academy_occluder",true)
		var excluded: Array=view.entity_views.values()+view.gates+view.plates+view.braziers
		if view.enemy_view!=null:excluded.append(view.enemy_view)
		var root:=Node3D.new();root.name="Scenery_"+id
		for child in view.get_children():
			if child in excluded or child.has_meta("live_mechanism"):continue
			var clone: Node=child.duplicate()
			root.add_child(clone)
			_strip_runtime(clone)
		_assign_owner(root,root)
		var packed:=PackedScene.new()
		var error:=packed.pack(root)
		if error!=OK:push_error("Room pack failed "+id);root.free();continue
		ResourceSaver.save(packed,"res://scenes/academy3d/"+id+".tscn")
		var data: Dictionary={"schema":1,"id":id,"extra_collisions":Store._encode(view.furniture_footprints),"bounds":Store._encode(academy.models[id].room_rect),"source":"academy/room_view.gd" if id!="l1" else "original sample + sample_room_view.gd"}
		var file:=FileAccess.open("res://art/rooms/"+id+"-layout.json",FileAccess.WRITE);file.store_string(JSON.stringify(data,"  "))
		_flatten_multimeshes(root)
		var camera: Camera3D=academy.camera.duplicate();camera.name="ReferenceCamera55";root.add_child(camera)
		camera.transform=academy.camera.global_transform;camera.position-=view.position
		var sun:=DirectionalLight3D.new();root.add_child(sun);sun.name="SharedWarmSun";sun.rotation_degrees=Vector3(-55,-30,0);sun.light_color=Color(1,.85,.64);sun.light_energy=.4;sun.shadow_enabled=true
		var document:=GLTFDocument.new();var state:=GLTFState.new()
		error=document.append_from_scene(root,state)
		if error==OK:error=document.write_to_filesystem(state,"res://art/rooms/"+id+"-layout.glb")
		print("LAYOUT_EXPORT ",id," code=",error)
		root.free()
		file.close();packed=null;state=null;document=null
		await get_tree().process_frame
	get_tree().quit()

func _strip_runtime(node: Node) -> void:
	if node.has_meta("entity"):node.remove_meta("entity")
	if node.get_script()!=null and not node is MultiMeshInstance3D:node.set_script(null)
	for child in node.get_children():
		if child is Area3D:node.remove_child(child);child.free()
		else:_strip_runtime(child)

func _assign_owner(node: Node, owner_: Node) -> void:
	for child in node.get_children():
		child.owner=owner_
		if child.scene_file_path.is_empty():_assign_owner(child,owner_)
		else:owner_.set_editable_instance(child,true)

func _flatten_multimeshes(node: Node) -> void:
	for child in node.get_children():
		if child is MultiMeshInstance3D:
			var output:=ArrayMesh.new()
			var instance_count: int=child.authored_transforms.size() if child.has_method("restore_instances") else child.multimesh.instance_count
			for surface in child.multimesh.mesh.get_surface_count():
				var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
				for i in instance_count:
					var transform_: Transform3D=child.authored_transforms[i] if child.has_method("restore_instances") else child.multimesh.get_instance_transform(i)
					st.append_from(child.multimesh.mesh,surface,transform_)
				st.set_material(child.material_override if child.material_override else child.multimesh.mesh.surface_get_material(surface));st.commit(output)
			var mesh:=MeshInstance3D.new();mesh.mesh=output;mesh.transform=child.transform
			node.add_child(mesh);node.remove_child(child);child.free()
		else:_flatten_multimeshes(child)

