extends RefCounted
## Original pixel UI authored with pixel-art UI's native backend; 2x nearest export.
static var mapping: Dictionary = {}
static var textures := {}
const SHEET := preload("res://assets/ui/academy/ui.png")

static func atlas(name: String) -> AtlasTexture:
	if textures.has(name): return textures[name]
	if mapping.is_empty(): mapping = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/academy/ui.json"))
	var r: Array = mapping.get(name,mapping.panel)
	var texture := AtlasTexture.new()
	texture.atlas = SHEET
	texture.region = Rect2(r[0],r[1],r[2],r[3])
	textures[name] = texture
	return texture

static func icon(name: String) -> AtlasTexture:
	var texture: AtlasTexture = atlas(name).duplicate()
	texture.region = Rect2(texture.region.position+Vector2(16,16),Vector2(32,32))
	return texture

static func skin(kind := "panel", pad := 14.0) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = atlas(kind)
	for side in 4:
		box.set_texture_margin(side,16)
		box.set_content_margin(side,pad)
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return box

static func frame(bright := false) -> StyleBoxTexture:
	return skin("selected" if bright else "panel")

static func meter(fill := "") -> StyleBoxTexture:
	var texture: AtlasTexture = atlas("meter" if fill.is_empty() else "fill_"+fill).duplicate()
	texture.region.size.y = 10
	var box := StyleBoxTexture.new()
	box.texture = texture
	for side in 4:
		box.set_texture_margin(side,4 if side in [SIDE_LEFT,SIDE_RIGHT] else 2)
		box.set_content_margin(side,0)
	return box

static func style_button(button: Button, selected := false) -> void:
	for state in ["normal","hover","pressed","focus","disabled"]:
		button.add_theme_stylebox_override(state,skin("selected" if selected and state=="normal" else "panel" if state=="normal" else state,10))

static func add_icon(parent: Node, name: String, at: Vector2, dimensions := Vector2(32,32)) -> TextureRect:
	var node := TextureRect.new()
	node.texture = icon(name)
	node.position = at
	node.size = dimensions
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.size = dimensions
	return node
