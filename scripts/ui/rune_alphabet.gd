extends RefCounted
const SHEET := preload("res://assets/ui/runes/alphabet.png")
static var dictionary: Dictionary = {}
static var cache := {}
static func glyph(word: String) -> AtlasTexture:
	if cache.has(word):return cache[word]
	if dictionary.is_empty():dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/runes/manifest.json"))
	assert(dictionary.words.has(word),"Missing rune letter for "+word)
	var entry: Dictionary = dictionary.words[word]
	var r: Dictionary = entry.frame
	var crop: Array = entry.crop
	var texture := AtlasTexture.new()
	texture.atlas = SHEET
	texture.region = Rect2(r.x+crop[0],r.y+crop[1],crop[2],crop[3])
	cache[word] = texture
	return texture
