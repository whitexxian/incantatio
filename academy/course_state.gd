extends LevelScene
## Reuse original objective/seal/stat handlers, replace the independent-level flow.
signal feedback(text: String)
signal completed(id: String)
signal player_lost
signal spell_effect(plan: Dictionary, caster: Wizard)

func configure(id: String, model: World) -> void:
	level_id = id
	lv = model.level
	world = model
	finished = Game.is_done(id)
	world.object_destroyed.connect(_on_destroyed)
	world.wizard_died.connect(_on_wizard_died)
	if world.enemy:
		world.enemy.cast_finished.connect(_on_enemy_cast)
		if lv.get("mode","") == "duel":
			ai = DuelAI.new()
			add_child(ai)
			ai.setup(world,world.enemy,world.player,lv.get("ai_tier",1))
		else:
			world.enemy.invincible = true
			world.enemy.display_name = "训练假人"
	active = false

func _input(_event: InputEvent) -> void: pass
func _unhandled_input(_event: InputEvent) -> void: pass
func _process(_delta: float) -> void: pass
func _physics_process(delta: float) -> void:
	if not active or finished:return
	stats.time += delta
	_check_objectives(delta)

func _toast(text: String) -> void: feedback.emit(text)
func _log(text: String) -> void:
	var tags:=RegEx.new();tags.compile("\\[/?[^\\]]+\\]")
	feedback.emit(tags.sub(text,"",true))

func _on_player_cast(wizard, text: String, plan: Dictionary) -> void:
	super._on_player_cast(wizard,text,plan)
	spell_effect.emit(plan,wizard)

func _on_enemy_cast(wizard, text: String, plan: Dictionary) -> void:
	feedback.emit(wizard.display_name + " · " + text)
	spell_effect.emit(plan,wizard)

func _on_wizard_died(wizard) -> void:
	if wizard == world.player:player_lost.emit()

func _finish(win: bool) -> void:
	if not win or finished:return
	finished = true
	obj_ok_t = 0
	if ai:ai.active = false
	var earned: Array = []
	for seal in lv.get("seals",[]):
		if seal_ok(seal.check):earned.append(seal.check)
	var used: Array[String] = []
	for cast in stats.casts:
		if not cast.text in used:used.append(cast.text)
	Game.complete(level_id,earned,{"time":stats.time,"casts":stats.casts.size(),"mana":stats.mana,"spells":used})
	world.player.invincible = true
	if lv.get("mode","") == "duel":world.mode = "lesson"
	Sfx.play("win")
	feedback.emit("研习完成 · "+lv.title+" · 相邻区域已开放")
	completed.emit(level_id)
