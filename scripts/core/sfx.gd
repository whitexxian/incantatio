extends Node
## Offline soft audio resources. No runtime oscillators or square-wave beeps.
var streams := {}
var players: Array[AudioStreamPlayer] = []
var cooldown := {}
var muted := false
const NAMES := ["chant","leva","trahe","iace","muta","crea","solve","impact","thud","fire","freeze","hurt","jump","plate","gate","ui","type","error","win","lose","seal"]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for name in NAMES:
		var file: String = "res://assets/audio/sfx/"+("thud" if name=="hurt" else name)+".wav"
		streams[name] = load(file)
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		player.volume_db = -6
		add_child(player)
		players.append(player)
func play(name: String) -> void:
	if muted or not streams.has(name):return
	var now := Time.get_ticks_msec()
	if now-int(cooldown.get(name,-1000))<65:return
	cooldown[name] = now
	for player in players:
		if not player.playing:
			player.stream=streams[name]
			player.pitch_scale=1
			player.play()
			return
func _exit_tree() -> void:
	for player in players:player.stop();player.stream=null
	streams.clear()
