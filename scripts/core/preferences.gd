extends Node
## Presentation and controls are independent of course progress.
const PATH := "user://incantatio_preferences.json"
const DEFAULT_KEYS := {"left":KEY_A,"right":KEY_D,"up":KEY_W,"down":KEY_S,"research":KEY_ENTER,"jump":KEY_SPACE,"interact":KEY_E,"holster":KEY_Q,"grimoire":KEY_TAB,"menu":KEY_ESCAPE,"hint":KEY_H,"slot1":KEY_1,"slot2":KEY_2,"slot3":KEY_3,"slot4":KEY_4}
const ACTION_NAMES := {"left":"向左移动","right":"向右移动","up":"向上移动","down":"向下移动","research":"打开或收起研究","jump":"跳跃","interact":"交互与交谈","holster":"收起或取出魔杖","grimoire":"打开或合上魔典","menu":"暂停菜单","hint":"课程提示","slot1":"装备记忆槽一","slot2":"装备记忆槽二","slot3":"装备记忆槽三","slot4":"装备记忆槽四","cast":"施法","remember1":"记忆到槽一","remember2":"记忆到槽二","remember3":"记忆到槽三","remember4":"记忆到槽四","autocomplete":"补全单词","restart":"重新开始"}
var volumes := {"Master":0.8,"Music":0.55,"SFX":0.65}
var bindings := {}
var persist := true
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music","SFX"]:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	reset_bindings()
	load_preferences()
	apply_audio()
func key(code: int,ctrl := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.ctrl_pressed = ctrl
	return event
func reset_bindings() -> void:
	bindings.clear()
	for action in DEFAULT_KEYS:bindings[action]=key(DEFAULT_KEYS[action])
	for i in 4:bindings["remember"+str(i+1)]=key(KEY_1+i,true)
	bindings.autocomplete = key(KEY_TAB)
	bindings.restart = key(KEY_R,true)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	bindings.cast = mouse
	apply_bindings()
func apply_bindings() -> void:
	for action in bindings:
		var name: String = "game_"+action
		if not InputMap.has_action(name):InputMap.add_action(name)
		InputMap.action_erase_events(name)
		InputMap.action_add_event(name,bindings[action])
	for pair in [["left",KEY_LEFT],["right",KEY_RIGHT],["up",KEY_UP],["down",KEY_DOWN]]:
		InputMap.action_add_event("game_"+pair[0],key(pair[1]))
func matches(event: InputEvent,action: String) -> bool:
	return event.is_action_pressed("game_"+action,false,true)
func slot_for(event: InputEvent,prefix := "slot") -> int:
	for i in 4:
		if matches(event,prefix+str(i+1)):return i
	return -1
func rebind(action: String,event: InputEvent) -> String:
	if event is InputEventKey and event.keycode in [KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META]:return "请按完整组合键"
	for other in bindings:
		if other==action:continue
		# Autocomplete is a text-entry context; the book action is exploration only.
		if [action,other] in [["autocomplete","grimoire"],["grimoire","autocomplete"]]:continue
		if bindings[other].is_match(event,true):return "已用于："+ACTION_NAMES[other]
	var binding := event.duplicate()
	binding.pressed = false
	bindings[action] = binding
	apply_bindings()
	save_preferences()
	return ""
func set_volume(bus: String,value: float) -> void:
	volumes[bus]=clampf(value,0,1)
	apply_audio()
	save_preferences()
func apply_audio() -> void:
	for bus in volumes:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index,volumes[bus]<=0)
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(0.0001,volumes[bus])))
func save_preferences(path := PATH) -> void:
	if not persist:return
	var data := {"volumes":volumes,"bindings":{}}
	for action in bindings:
		var event: InputEvent = bindings[action]
		data.bindings[action] = {"key":event.keycode,"ctrl":event.ctrl_pressed,"shift":event.shift_pressed,"alt":event.alt_pressed} if event is InputEventKey else {"mouse":event.button_index}
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(data))
func load_preferences(path := PATH) -> void:
	if not FileAccess.file_exists(path):return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:return
	for bus in volumes:volumes[bus]=clampf(float(data.get("volumes",{}).get(bus,volumes[bus])),0,1)
	for action in data.get("bindings",{}):
		if not ACTION_NAMES.has(action):continue
		var value: Dictionary = data.bindings[action]
		if value.has("key"):
			var event := key(int(value.key),value.get("ctrl",false))
			event.shift_pressed = value.get("shift",false)
			event.alt_pressed = value.get("alt",false)
			bindings[action] = event
		elif value.has("mouse"):
			var event := InputEventMouseButton.new()
			event.button_index = int(value.mouse)
			bindings[action] = event
	apply_bindings()
