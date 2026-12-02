extends RefCounted
## Keep authored material/mesh resources shared; clone semantic module roots only.
var templates := {}
var paths := {}
var prefer_modules := true
var prop_manifest := {}
var material_cache := {}

func _init() -> void:
	prop_manifest=JSON.parse_string(FileAccess.get_file_as_string("res://art/academy_props_manifest.json")).modules
	for key in ["modules","props","furniture","decor","coffers"]:
		var path := "res://assets/models/academy_%s.glb" % key
		if key == "furniture":path="res://assets/models/furniture.glb"
		if key == "coffers":path="res://assets/models/coffer_assets.glb"
		paths[key]=path

func instance(bank_name: String, module_name: String) -> Node3D:
	var module_path: String="res://assets/modules/"+bank_name+"/"+module_name+".glb"
	if prefer_modules and ResourceLoader.exists(module_path):
		var module: Node3D=load(module_path).instantiate()
		module.set_meta("asset_bank",bank_name);module.set_meta("asset_module",module_name)
		return module
	if not templates.has(bank_name) and paths.has(bank_name) and ResourceLoader.exists(paths[bank_name]):
		templates[bank_name]=load(paths[bank_name]).instantiate()
	if not templates.has(bank_name):return Node3D.new()
	var found: Node = templates[bank_name].find_child(module_name,true,false)
	if found == null:
		push_warning("Missing authored module: "+bank_name+"/"+module_name)
		return Node3D.new()
	var result: Node3D = found.duplicate()
	result.transform=Transform3D.IDENTITY
	result.set_meta("asset_bank",bank_name);result.set_meta("asset_module",module_name)
	return result

func dimensions(module_name: String) -> Vector3:
	if module_name in ["WoodCoffer","IronCoffer"]:return Vector3(.5,.225,.5)
	if not prop_manifest.has(module_name):return Vector3.ONE
	var a: Array=prop_manifest[module_name].size_xyz
	return Vector3(a[0],a[2],a[1])

func material_for(substance: String) -> Material:
	if material_cache.has(substance):return material_cache[substance]
	var source: Array={"ferrum":["IronSphere","iron"],"lignum":["Crate","wood"],"lapis":["StoneCube","stone"],"glacies":["IceCube","ice"],"charta":["Book","paper"]}.get(substance,[])
	if source.is_empty():return null
	var root:=instance("props",source[0])
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var material: Material=mesh.mesh.surface_get_material(surface)
			if material!=null and material.resource_name.contains(source[1]):
				material_cache[substance]=material;root.free();return material
	root.free();return null

func apply_substance(root: Node3D, substance: String) -> void:
	var material:=material_for(substance)
	if material==null:return
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		if str(mesh.name).to_lower().contains("brass"):continue
		mesh.material_override=material

func dispose() -> void:
	for root in templates.values():root.free()
	templates.clear()
