extends SceneTree
const Bank=preload("res://academy/asset_bank.gd")
func _initialize() -> void:call_deferred("build")
func build() -> void:
	var bank:=Bank.new()
	bank.prefer_modules=false
	var names:={
		"modules":JSON.parse_string(FileAccess.get_file_as_string("res://art/academy_modules_manifest.json")).modules.keys(),
		"props":JSON.parse_string(FileAccess.get_file_as_string("res://art/academy_props_manifest.json")).modules.keys(),
		"decor":JSON.parse_string(FileAccess.get_file_as_string("res://art/academy_decor_manifest.json")).modules.keys(),
		"furniture":["Library_West_North","Library_West_South","Desk_Study_A","Desk_Study_A_chair","Desk_Study_B","Desk_Study_B_chair","Teacher_Lectern","Alchemy_Workbench"]}
	var count:=0
	for key in names:
		DirAccess.make_dir_recursive_absolute("res://assets/modules/"+key)
		for module in names[key]:
			var root:=bank.instance(key,module)
			var document:=GLTFDocument.new();var state:=GLTFState.new()
			var error:=document.append_from_scene(root,state)
			if error==OK:error=document.write_to_filesystem(state,"res://assets/modules/"+key+"/"+module+".glb")
			if error!=OK:push_error("MODULE EXPORT "+str(module)+" "+str(error))
			else:count+=1
			root.free()
	bank.dispose();print("MODULES_EXPORTED ",count);quit()
