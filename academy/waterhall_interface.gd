extends "res://academy/academy_ui.gd"
## Shared production HUD, research and settings; sample-specific menu content.
func _process(delta: float) -> void:
	super._process(delta)
	if hud==null:return
	hud.prompt_cap.hide()
	for name_ in ["normal","hover","pressed","focus"]:hud.prompt.get_theme_stylebox(name_).content_margin_left=16

func open_map() -> void:
	show_dialogue("水工库结构",["西侧检修跨与主机房共用一座建筑。西外侧检修梯连接地面与高位检修廊，南门通向尾水岸。", "南岸小院与北岸之间的回程桥由室内释放索控制。路线依靠真实的门洞、楼梯和桥面连接。"])

func open_archive() -> void:
	show_dialogue("检修记录",["检修闸："+("已开启" if academy.model.event_done("w3") else "待检修"),"主机房："+("已停机" if academy.model.event_done("w7") else "仍在运转"),"当前为独立建筑样段，记录不会写入正式章节。"])

func open_menu() -> void:
	if overlay_kind=="menu":close_overlay();return
	var screen:=Control.new();screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new();panel.position=Vector2(96,120);panel.custom_minimum_size=Vector2(350,0)
	panel.add_theme_stylebox_override("panel",Kit.surface(24));screen.add_child(panel)
	var list:=VBoxContainer.new();list.add_theme_constant_override("separation",10);panel.add_child(list)
	list.add_child(Kit.label("旧水工库 · 建筑样段",26,Kit.GOLD,"title"))
	for item in [["继续探索",close_overlay],["保存样段进度",func():academy.save_progress()],["建筑路线",open_map],["检修记录",open_archive],["设置",open_settings],["返回检修入口",func():close_overlay();academy.return_to_entrance()]]:
		list.add_child(Kit.button(item[0],item[1]))
	_open("menu",screen)
