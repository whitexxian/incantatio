extends RefCounted
## Explicit, versioned snapshots of the unchanged rule model. No user save path is implied.
## Call restore_room after World.build; wait a physics frame before resuming simulation.

const OBJECT_FIELDS := [
	"kind", "substance", "base_kind", "base_material", "base_quals", "quals", "anchored",
	"conjured", "life", "hp_threshold", "facing", "lev_time", "lev_goal", "lev_speed",
	"glide_time", "glide_goal", "glide_speed", "thrown_time", "burn_t", "heat", "melt",
	"thaw", "prev_vel", "has_way", "path", "stuck_t", "cast_age", "harmless", "launch_vel",
	"height", "vertical_speed", "lev_height", "glide_height", "falling_spell", "flash", "anim_t"
]
const WIZARD_FIELDS := [
	"alive", "is_player", "display_name", "substance", "hp", "max_hp", "mana", "max_mana",
	"mana_regen", "mat_time", "quals", "lev_time", "lev_goal", "lev_guided", "lev_height",
	"lev_strength", "glide_time", "glide_goal", "glide_height", "glide_strength", "thrown_time",
	"launch_velocity", "launch_height", "height", "vertical_speed", "heading", "ext_force",
	"chant", "chant_dmg", "flash", "hurt_flash", "anim_t", "spawn_pos", "burn_tick",
	"walk_phase", "invincible", "impact_cd", "cast_recovery"
]
const OBJECT_REFERENCES := ["holds", "held_by", "conj_owner", "last_caster"]
const UID_META := "academy_store_uid"
const SEQUENCE_META := "academy_store_sequence"
const TYPE_TAG := "__academy_type"


static func capture_room(world: World, stats: Dictionary, finished: bool) -> Dictionary:
	# Allocate every live object's identity before serializing any cross-reference.
	for object in world.objects:
		if is_instance_valid(object) and object.alive:
			_object_id(world, object)
	var objects: Array = []
	for object in world.objects:
		if not is_instance_valid(object) or not object.alive:
			continue
		var item := _capture_fields(object, OBJECT_FIELDS)
		item["id"] = _object_id(world, object)
		item["position"] = _encode(object.global_position)
		item["linear_velocity"] = _encode(object.linear_velocity)
		item["sleeping"] = object.sleeping
		var references := {}
		for field in OBJECT_REFERENCES:
			references[field] = _entity_id(world, object.get(field))
		item["references"] = references
		# Collision cooldowns are keyed by runtime instance ID; persist stable IDs.
		var contacts := {}
		for id in object.hit_cd:
			var other = instance_from_id(int(id))
			var stable := _entity_id(world, other)
			if not stable.is_empty(): contacts[stable] = object.hit_cd[id]
		item["hit_cd"] = contacts
		objects.append(item)
	var plates: Array = []
	for plate in world.plates:
		plates.append({"rect": _encode(plate.rect), "weight": plate.weight, "pressed": plate.pressed, "need": plate.need})
	var gates: Array = []
	for gate in world.gates:
		gates.append({"rect": _encode(gate.rect), "open": gate.open, "timer": gate.timer})
	var braziers: Array = []
	for brazier in world.braziers:
		braziers.append({"rect": _encode(brazier.rect), "lit": brazier.lit})
	return {
		"schema": 1, "room_id": str(world.level.get("id", "")), "finished": finished,
		"stats": _encode(stats), "objects": objects,
		"enemy": capture_wizard(world.enemy) if is_instance_valid(world.enemy) else {},
		"plates": plates, "gates": gates, "braziers": braziers,
		"spawn_timer": world.spawn_timer, "world_time": world.t,
		"object_sequence": int(world.get_meta(SEQUENCE_META, 0)),
		"special": {"practice_stone": _entity_id(world, world.practice_stone), "mounted_stone": _entity_id(world, world.mounted_stone)}
	}


static func restore_room(world: World, data: Dictionary) -> void:
	if int(data.get("schema", 0)) != 1:
		return
	# Recreate the complete saved live set. Default World.build objects not present
	# in the snapshot MUST disappear, including destroyed ropes/obstacles/targets.
	# Do not call destroy_object here: load must not emit new destruction/seal events.
	var previous: Array = world.objects.duplicate()
	world.objects.clear()
	for object in previous:
		if not is_instance_valid(object): continue
		object.alive = false
		object.process_mode = Node.PROCESS_MODE_DISABLED
		object.hide()
		object.set_deferred("collision_layer", 0)
		object.set_deferred("collision_mask", 0)
		object.queue_free()
	world.set_meta(SEQUENCE_META, int(data.get("object_sequence", 0)))
	var entities := {}
	if is_instance_valid(world.player): entities["player"] = world.player
	var enemy_data: Dictionary = data.get("enemy", {})
	if not enemy_data.is_empty():
		if not is_instance_valid(world.enemy):
			var enemy_position: Vector2 = _decode(enemy_data.get("position", _encode(Vector2.ZERO)))
			world.enemy = world._make_wizard(enemy_position, false)
		restore_wizard(world.enemy, enemy_data)
		entities["enemy"] = world.enemy
	elif is_instance_valid(world.enemy):
		world.wizards.erase(world.enemy)
		world.enemy.queue_free()
		world.enemy = null
	var created: Array = []
	for raw in data.get("objects", []):
		var item: Dictionary = raw
		var position: Vector2 = _decode(item.get("position", _encode(Vector2.ZERO)))
		# Owner is deliberately unset during spawn, avoiding the conjure quota's
		# destructive side effects while the saved population is being reconstructed.
		var options := {"anchored": item.get("anchored", false), "conjured": item.get("conjured", false), "permanent": true, "height": item.get("height", 0.0), "hp": item.get("hp_threshold", 0.0)}
		var object: MagicObject = world.spawn_object(str(item.get("kind", "liber")), str(item.get("substance", "charta")), position, options)
		_assign_fields(object, item, OBJECT_FIELDS)
		object.global_position = position
		object.linear_velocity = _decode(item.get("linear_velocity", _encode(Vector2.ZERO)))
		object.set_meta(UID_META, str(item.get("id", "")))
		object.hit_cd.clear()
		entities[str(item.get("id", ""))] = object
		created.append({"object": object, "data": item})
	# All referenced nodes now exist. Resolve two-way rope/weight links and caster
	# ownership before deriving freeze/collision state from the original rules.
	for entry in created:
		var object: MagicObject = entry.object
		var item: Dictionary = entry.data
		var references: Dictionary = item.get("references", {})
		for field in OBJECT_REFERENCES:
			object.set(field, entities.get(str(references.get(field, "")), null))
		for stable in item.get("hit_cd", {}):
			var other = entities.get(str(stable))
			if is_instance_valid(other): object.hit_cd[other.get_instance_id()] = float(item.hit_cd[stable])
		object._update_physics()
		object.sleeping = bool(item.get("sleeping", false))
	_restore_mechanisms(world.plates, data.get("plates", []), ["rect", "weight", "pressed", "need"])
	_restore_mechanisms(world.gates, data.get("gates", []), ["rect", "open", "timer"])
	_restore_mechanisms(world.braziers, data.get("braziers", []), ["rect", "lit"])
	for gate in world.gates:
		if is_instance_valid(gate.get("shape")):
			gate.shape.set_deferred("disabled", float(gate.open) > 0.7)
	world.spawn_timer = float(data.get("spawn_timer", 0.0))
	world.t = float(data.get("world_time", 0.0))
	var special: Dictionary = data.get("special", {})
	world.practice_stone = entities.get(str(special.get("practice_stone", "")), null)
	world.mounted_stone = entities.get(str(special.get("mounted_stone", "")), null)
	# `stats` and `finished` belong to the course controller, never the World.


static func capture_wizard(w) -> Dictionary:
	if not is_instance_valid(w): return {}
	var data := _capture_fields(w, WIZARD_FIELDS)
	data["position"] = _encode(w.global_position)
	data["velocity"] = _encode(w.velocity)
	return data


static func restore_wizard(w, data: Dictionary) -> void:
	if not is_instance_valid(w) or data.is_empty(): return
	_assign_fields(w, data, WIZARD_FIELDS)
	w.global_position = _decode(data.get("position", _encode(w.global_position)))
	w.velocity = _decode(data.get("velocity", _encode(Vector2.ZERO)))
	# Never resurrect held keys on loading. Gameplay status/chant timers are kept.
	w.move_input = Vector2.ZERO
	w.jump_buffer = 0.0
	if w.apprentice_sprite != null:
		w.apprentice_sprite.visible = w.alive
		w._update_apprentice_art()


static func save_file(path: String, payload: Dictionary) -> Error:
	if path.is_empty(): return ERR_INVALID_PARAMETER
	var absolute := ProjectSettings.globalize_path(path)
	var directory := absolute.get_base_dir()
	if not DirAccess.dir_exists_absolute(directory):
		var mkdir_error := DirAccess.make_dir_recursive_absolute(directory)
		if mkdir_error != OK: return mkdir_error
	var temporary := absolute + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	# Full precision retains floating-point positions and timers; native vectors,
	# colors and rectangles have explicit tagged numeric arrays, never strings.
	file.store_string(JSON.stringify(_encode(payload), "\t", true, true))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK: return write_error
	if _read_dictionary(temporary).is_empty() and not payload.is_empty(): return ERR_FILE_CORRUPT
	# Keep the current valid file in place until the final same-directory rename.
	# Godot rename overwrites an existing destination; on Windows this uses the
	# engine's native replace path. A failed replacement leaves the old file intact.
	if FileAccess.file_exists(absolute) and not _read_dictionary(absolute).is_empty():
		var backup_temporary := absolute + ".bak.tmp"
		var backup_error := DirAccess.copy_absolute(absolute, backup_temporary)
		if backup_error != OK: return backup_error
		backup_error = DirAccess.rename_absolute(backup_temporary, absolute + ".bak")
		if backup_error != OK: return backup_error
	return DirAccess.rename_absolute(temporary, absolute)


static func load_file(path: String) -> Dictionary:
	var absolute := ProjectSettings.globalize_path(path)
	var data := _read_dictionary(absolute)
	if data.is_empty(): data = _read_dictionary(absolute + ".bak")
	return _decode(data)


static func _read_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return {}
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK or not parser.data is Dictionary: return {}
	return parser.data


static func _capture_fields(object: Object, fields: Array) -> Dictionary:
	var data := {}
	for field in fields: data[field] = _encode(object.get(field))
	return data


static func _assign_fields(object: Object, data: Dictionary, fields: Array) -> void:
	for field in fields:
		if not data.has(field): continue
		var value = _decode(data[field])
		if field == "facing": value = int(value)
		object.set(field, value)


static func _object_id(world: World, object) -> String:
	if object.has_meta(UID_META) and not str(object.get_meta(UID_META)).is_empty():
		return str(object.get_meta(UID_META))
	var next := int(world.get_meta(SEQUENCE_META, 0))
	var uid := "object_%08d" % next
	world.set_meta(SEQUENCE_META, next + 1)
	object.set_meta(UID_META, uid)
	return uid


static func _entity_id(world: World, entity) -> String:
	if not is_instance_valid(entity): return ""
	if entity == world.player: return "player"
	if entity == world.enemy: return "enemy"
	if entity is MagicObject: return _object_id(world, entity)
	return ""


static func _restore_mechanisms(target: Array, saved: Array, fields: Array) -> void:
	for index in mini(target.size(), saved.size()):
		for field in fields:
			if saved[index].has(field): target[index][field] = _decode(saved[index][field])


static func _encode(value):
	match typeof(value):
		TYPE_VECTOR2: return {TYPE_TAG: "Vector2", "value": [value.x, value.y]}
		TYPE_VECTOR2I: return {TYPE_TAG: "Vector2i", "value": [value.x, value.y]}
		TYPE_RECT2: return {TYPE_TAG: "Rect2", "value": [value.position.x, value.position.y, value.size.x, value.size.y]}
		TYPE_COLOR: return {TYPE_TAG: "Color", "value": [value.r, value.g, value.b, value.a]}
		TYPE_DICTIONARY:
			var out := {}
			for key in value: out[str(key)] = _encode(value[key])
			return out
		TYPE_ARRAY:
			var out: Array = []
			for item in value: out.append(_encode(item))
			return out
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING: return value
		_: return null


static func _decode(value):
	if value is Dictionary:
		if value.has(TYPE_TAG) and value.get("value") is Array:
			var parts: Array = value.value
			match str(value[TYPE_TAG]):
				"Vector2": return Vector2(float(parts[0]), float(parts[1]))
				"Vector2i": return Vector2i(int(parts[0]), int(parts[1]))
				"Rect2": return Rect2(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
				"Color": return Color(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
		var out := {}
		for key in value: out[key] = _decode(value[key])
		return out
	if value is Array:
		var out: Array = []
		for item in value: out.append(_decode(item))
		return out
	return value
