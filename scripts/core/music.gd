extends AudioStreamPlayer
## One continuous academy cue across room changes; pause and dialogue duck gently.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus = "Music"
	var path := "res://assets/audio/music/academy.ogg"
	if ResourceLoader.exists(path):
		stream = load(path)
		if stream is AudioStreamOggVorbis:stream.loop=true
		volume_db = -28
		play()
func _process(delta: float) -> void:
	volume_db = move_toward(volume_db,-8 if get_tree().paused else -2,delta*20)
func _exit_tree() -> void:
	stop()
	stream=null
