extends RefCounted
## Cached, native-pixel resource dictionary. No runtime image generation.
const SHEET := preload("res://assets/interiors/academy/props.png")
const FIRE := preload("res://assets/interiors/retro/fire.png")
static var manifest: Dictionary = {}
static var cache := {}

static func texture(name: String) -> AtlasTexture:
	if cache.has(name): return cache[name]
	if manifest.is_empty(): manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/interiors/academy/manifest.json"))
	assert(manifest.frames.has(name),"Missing formal sprite: "+name)
	var r: Dictionary = manifest.frames[name]
	var value := AtlasTexture.new()
	value.atlas = SHEET
	value.region = Rect2(r.x,r.y,r.w,r.h)
	cache[name] = value
	return value

static func flame(time: float) -> AtlasTexture:
	var key := "fire_"+str(posmod(int(time*9),6))
	if cache.has(key): return cache[key]
	var value := AtlasTexture.new()
	value.atlas = FIRE
	value.region = Rect2(posmod(int(time*9),6)*16,0,16,32)
	cache[key] = value
	return value
