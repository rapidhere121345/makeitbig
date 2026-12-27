extends "res://src/presentation/route_book.gd"
## The loadout is edited in town. Only the game shell can commit a change.
signal back
signal choice(key: String, value: String)
signal depart(id: String)
const Path := preload("res://src/systems/spire_path.gd")
var _data := {}
var _site := ""
var _message := ""
var _prayer := false
var _focus := "Site"

func present(data: Dictionary, message: String) -> void:
	_data = data
	_message = message
	if _site == "":
		_site = "zero"
		for road in Path.ROADS:
			if not data.wins.has(road):
				_site = road
				break
		if not data.last.is_empty() and not data.last.won:
			_site = data.last.id
	_rebuild()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _data.is_empty() and is_inside_tree():
		_rebuild()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _prayer:
			_prayer = false
			_rebuild()
		else:
			back.emit()

func _rebuild() -> void:
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	if _message != "":
		_line(_page, tr(_message), 18, GOLD)
	if _data.ending > 0 and _data.ending <= Path.SCENES.size():
		_ending(int(_data.ending)-1)
		return
	var head := _row(_page)
	_line(head, tr("The Silent Spire"), 32, GOLD)
	_line(head, tr("Best hit  %s") % Path.reading(_data.best,_data.best_half), 22, JADE)
	if _data.wins.has("archive"):
		_button(head,"Endless Prayer",func(): _prayer = not _prayer; _rebuild())
	if _data.ending > 0:
		_button(head,"Replay ending",func(): choice.emit("recall",""))
	_button(head,"Back",func(): back.emit())
	var spread := _row(_page)
	spread.size_flags_vertical = SIZE_EXPAND_FILL
	_bench(_column(spread,0.53,true))
	_road(_column(spread,0.47,false))
	var focus_node := _page.find_child(_focus,true,false) as Control
	if not _prayer and focus_node != null:
		focus_node.grab_focus()

func _bench(col: VBoxContainer) -> void:
	col.add_theme_constant_override("separation",4)
	var top := _row(col)
	var slot := int(_data.active)
	_line(top,tr("Sequence  %s") % ("A" if slot == 0 else "B"),24,GOLD)
	_button(top,"Switch kit",func(): _change("kit","")).name = "kit"
	var kit: Array = _data.kits[slot]
	for i in kit.size():
		var row := _row(col)
		_line(row,tr(Path.SOCKETS[i]),19,JADE)
		var menu := _menu(row,"Part"+str(i))
		for part in Path.PARTS[i]:
			if part not in _data.owned:
				continue
			menu.add_item(tr(Path.NAMES[part][0]))
			menu.set_item_metadata(menu.item_count-1,part)
			menu.get_popup().set_item_tooltip(menu.item_count-1,tr(Path.NAMES[part][1]))
			if kit[i] == part:
				menu.select(menu.item_count-1)
		menu.item_selected.connect(func(index): _change("equip",menu.get_item_metadata(index),menu.name))
		_line(col,tr(Path.NAMES[kit[i]][1]),17)
	_space(col)
	var part := Path.discovery(_data)
	if part != "":
		var study := _button(col,"Study",func(): _change("study",""))
		study.text = tr("Study  %s   ·   %d / 2") % [tr(Path.NAMES[part][0]),_data.study]
		study.disabled = _data.study < 2
		study.tooltip_text = tr("Win a hunt or a Spire fight to earn one study point.")
	else:
		_line(col,tr("Win a hunt or a Spire fight to earn one study point."),17,GOLD)

func _menu(parent: Control, key: String) -> OptionButton:
	var menu := OptionButton.new()
	menu.name = key
	menu.custom_minimum_size = Vector2(264,36)
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		var style := theme.get_stylebox(state,"OptionButton").duplicate() as StyleBox
		style.content_margin_top = 3
		style.content_margin_bottom = 3
		menu.add_theme_stylebox_override(state,style)
	menu.add_theme_font_size_override("font_size",20)
	parent.add_child(menu)
	return menu

func _change(key: String, value: String, origin := "") -> void:
	_focus = origin if origin != "" else key
	choice.emit(key,value)

func _road(col: VBoxContainer) -> void:
	col.add_theme_constant_override("separation",8)
	var info: Array = Path.ROUTES[_site]
	var menu := _menu(col,"Site")
	for road in Path.ROADS:
		var index := menu.item_count
		var marker := "◆" if _data.wins.has(road) else "◇"
		menu.add_item("%s   %02d    %s" % [marker,index+1,tr(Path.ROUTES[road][0])])
		menu.set_item_disabled(index,not Path.available(_data,road))
		if road == _site:
			menu.select(index)
	menu.item_selected.connect(func(index):
		_site = Path.ROADS[index]
		_focus = "Site"
		_prayer = false
		_rebuild())
	_scene(col,info[2],72)
	if _prayer:
		_line(col,tr("Endless Prayer"),24,GOLD)
		_line(col,"1 + 1/2 + 1/3 + 1/4 + …",24,JADE)
		_line(col,tr("For some unknown reason, this thing no longer works."),20)
		_button(col,"Back",func(): _prayer = false; _rebuild()).grab_focus()
		return
	_line(col,"%s    ·    %s    ·    %ds" % [tr(info[1]),Path.goal(_site).label(),info[3]/30],22,GOLD)
	_line(col,tr(info[4]),20)
	if _site == "zero":
		_line(col,tr("Graham’s number  ·  g1 = 3 ↑↑↑↑ 3. Each result sets the arrow count for the next."),17,JADE)
	elif not _data.wins.has(_site):
		var names := PackedStringArray()
		for part in Path.REWARDS[_site]:
			names.append(tr(Path.NAMES[part][0]))
		_line(col,tr("First clear  ·  %s") % "  +  ".join(names),18,JADE)
	var last: Dictionary = _data.last
	if not last.is_empty() and last.tick > 0:
		_line(col,tr("Last run  ·  %s    Peak  %s    Returns  %d    Breaks  %d") % [tr(Path.ROUTES[last.id][0]),Path.reading(last.peak,last.half),last.loops,last.breaks],17,GOLD)
		if last.first != "":
			var steps := PackedStringArray()
			for i in [1,2,4]:
				steps.append(tr(Path.NAMES[last.kit[i]][0]))
			_line(col,"%s   ·   %s → %s" % ["  /  ".join(steps),last.first,Path.reading(last.peak,last.half)],16,JADE)
		if last.won:
			_line(col,tr("Equipment +1  ·  Study +1  ·  XP +%d") % (400 if int(_data.wins.get(last.id,0)) == 1 else 180),17,JADE)
		_line(col,tr(Path.LINES[last.id] if last.won else last.note),18)
	_space(col)
	_line(col,tr("Hold Space + Q + E. Dodge the violet pulses with Shift.") if not _data.auto else tr("Auto uses your sequence and dodges incoming pulses."),17)
	var row := _row(col)
	_button(row,"Auto" if _data.auto else "Manual",func(): _change("auto","")).name = "auto"
	var start := _button(row,"Challenge",func(): depart.emit(_site))
	start.name = "Challenge"
	start.size_flags_horizontal = SIZE_EXPAND_FILL
	Shell.apply_primary_button(start)

func _space(parent: Control) -> void:
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	parent.add_child(space)

func _scene(parent: Control, location: String, height: int) -> void:
	var art := TextureRect.new()
	art.texture = preload("res://art/production/p1/side_world_v01/hearth_hall.png") if location == "hearth_hall" else Art.PLATES[location][0]
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size.y = height
	art.size_flags_vertical = SIZE_EXPAND_FILL
	art.size_flags_stretch_ratio = 5
	parent.add_child(art)

func _ending(i: int) -> void:
	var scene: Array = Path.SCENES[i]
	var location := "colossus_approach" if i < 2 else ("town" if i == 2 else "hearth_hall")
	_scene(_page,location,192)
	var panel := _column(_page,1.0,i >= 2)
	panel.get_parent().custom_minimum_size.y = 220
	var top := _row(panel)
	_line(top,tr(scene[0]),32,GOLD)
	_line(panel,tr(scene[1]),22)
	_line(panel,tr(scene[2]),23,JADE)
	var next := _button(top,scene[3],func(): choice.emit("advance",""))
	next.name = "ContinueEnding"
	next.custom_minimum_size.x = 266
	Shell.apply_primary_button(next)
	next.grab_focus()
