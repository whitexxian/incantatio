extends SceneTree
## Packs the runtime files that live under the editor-ignored res://art folder into
## art.pck for exported builds. Run: godot --headless --path <project> --script res://tools/pack_art.gd -- <out.pck>
## Every JSON beside the Blender sources is small and several are read at runtime
## (the first lesson's furniture colliders among them), so all of them go in.
const FILES := ["art/elemental_sling.gd"]

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var files: Array = FILES.duplicate()
	for name in DirAccess.get_files_at("res://art"):
		if name.ends_with(".json"):files.append("art/"+name)
	for name in DirAccess.get_files_at("res://art/rooms"):
		if name.ends_with("-layout.json"):files.append("art/rooms/"+name)
	var packer := PCKPacker.new()
	var error := packer.pck_start(out)
	for file in files:
		if error == OK:error = packer.add_file("res://"+file,ProjectSettings.globalize_path("res://"+file))
	if error == OK:error = packer.flush()
	print("ART_PACK files=",files.size()," error=",error," out=",out)
	quit(0 if error == OK else 1)
