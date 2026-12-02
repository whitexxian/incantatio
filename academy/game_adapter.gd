extends "res://scripts/core/game.gd"
## Legacy journal/UI API; the AcademyStore owns the single versioned disk file.
const ART_PACK := "art.pck"

func _init() -> void:
	# res://art is kept out of the editor import (it holds the Blender sources).
	# Exported builds carry the few runtime files from it in a side pack next to the exe.
	if not OS.has_feature("editor"):
		var pack := OS.get_executable_path().get_base_dir().path_join(ART_PACK)
		if FileAccess.file_exists(pack):ProjectSettings.load_resource_pack(pack)

func _ready() -> void:
	save_to_disk = false
	super._ready()

func load_game(_path := SAVE_PATH) -> void:
	pass

func is_unlocked(id: String) -> bool:
	var chapter=load("res://academy/chapter1.gd")
	return chapter.unlocked(id) if id in chapter.ORDER else super.is_unlocked(id)
