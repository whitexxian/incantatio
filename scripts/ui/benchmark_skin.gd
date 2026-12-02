extends RefCounted
## Experimental single-border skin. Kept separate until the complete frame passes review.
static var mapping: Dictionary = {}
static func skin(kind := "panel",padding := 12.0) -> StyleBoxTexture:
	if mapping.is_empty():mapping=JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/benchmark/skin.json"))
	var r: Array=mapping.get(kind,mapping.panel)
	var texture:=AtlasTexture.new()
	texture.atlas=load("res://assets/ui/benchmark/skin.png")
	texture.region=Rect2(r[0],r[1],r[2],r[3])
	var box:=StyleBoxTexture.new();box.texture=texture
	for side in 4:
		box.set_texture_margin(side,8)
		box.set_content_margin(side,padding)
	box.axis_stretch_horizontal=StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical=StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return box
