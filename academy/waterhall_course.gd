extends "res://academy/course_state.gd"
## Only study-local progress. Never mark the real chapter complete.
var observed := {}

func _physics_process(delta: float) -> void:
	if not active:return
	stats.time+=delta
	for id in ["w3","w7"]:
		if not observed.has(id) and world.event_done(id):
			observed[id]=true
			feedback.emit("检修闸已开启" if id=="w3" else "主机已停转 · 可继续探索回程")
	for i in lv.objectives.size():
		lv.objectives[i].done=observed.has("w3" if i==0 else "w7")
	finished=observed.has("w3") and observed.has("w7")

func _finish(_win: bool) -> void:pass
