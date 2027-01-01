extends VBoxContainer
## A spread for every place the Ranger can visit. Each plate uses the real
## guardian, and the order of the index follows the route picker.
const Pages := preload("res://src/presentation/road_notes.gd")
const Plate := preload("res://src/presentation/field_plate.gd")
const Talk := preload("res://src/presentation/town_dialogue.gd")
const Ink := preload("res://src/presentation/spire/workshop_style.gd")
const UI := preload("res://src/presentation/ui_kit.gd")
const IO := preload("res://src/core/json_io.gd")
const ENTRIES := "res://content/presentation/field_notes.json"
signal page_selected(page: String)
signal patrol_requested


func present(notes: Pages, site: String) -> void:
	name = "FieldNotes"
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",13)
	var content := IO.read_object(ENTRIES)
	var record: Dictionary = content.get("immortal" if site=="altar" and notes.immortal else site,{})
	var person := String(record.get("speaker","iven"))
	var top := Ink.row(self,12)
	var place := Ink.label(top,notes.place(site),28,Ink.GOLD)
	place.name = "FieldLocation"
	_achievement(top,site,notes)
	Ink.rule(self,true)
	var sheet := Ink.row(self,28)
	sheet.size_flags_vertical = SIZE_EXPAND_FILL
	var scene := Plate.new(site)
	sheet.add_child(scene)
	scene.size_flags_stretch_ratio = 1.12
	var right := Ink.col(sheet,14)
	var witness := Ink.row(right,16)
	var portrait := UI.icon_node(Talk.portrait_for_line({"npc":person},""),Vector2(104,130),false,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	portrait.name = "FieldPortrait"
	portrait.size_flags_vertical = SIZE_SHRINK_CENTER
	portrait.texture_filter = TEXTURE_FILTER_NEAREST
	witness.add_child(portrait)
	var copy := Ink.col(witness,3)
	Ink.label(copy,tr(Talk.NPC_NAMES[person]),22,Ink.GOLD)
	var quote := Ink.label(copy,tr(record.get("line","")),22,Ink.PALE,true)
	quote.add_theme_constant_override("line_spacing",4)
	quote.name = "FieldVoice"
	Ink.rule(right)
	var info := Ink.col(right,6)
	var label := tr("On the road")
	if site in Pages.Trials.SITES:
		label = tr(Pages.Trials.SITES[site][1])
	elif site in Pages.Spire.ROUTES:
		label = tr(Pages.Spire.ROUTES[site][1])
	elif site=="altar":
		label = tr("Immortality")
	elif site=="home":
		label = tr("Outer heating restored")
	Ink.label(info,label,22,Ink.JADE)
	var tip := Ink.label(info,tr(record.get("hint","")),21,Ink.PALE,true)
	tip.name = "FieldTip"
	tip.add_theme_constant_override("line_spacing",4)
	var path := Ink.row(self,12)
	var position_text := tr("Page %d/%d  ·  PgUp / PgDn") % [notes.pages.find(site)+1,notes.pages.size()]
	var objective := Ink.label(path,position_text,18,Ink.DIM,true)
	objective.name = "FieldGuidance"
	objective.tooltip_text = notes.guidance()
	objective.mouse_filter = MOUSE_FILTER_PASS
	var action := UI.sized_button(tr("Patrol & Spire  [P]" if notes.immortal else "Patrol & Trials  [P]"),"FieldPatrol",18)
	action.custom_minimum_size = Vector2(196,44)
	action.pressed.connect(patrol_requested.emit)
	path.add_child(action)
	_index(notes,site)


func _achievement(top: Container, site: String, notes: Pages) -> void:
	var status := ""
	if site in Pages.Trials.SITES:
		var flags := int(notes.marks[site])
		status = tr("Trial marks  ·  %d/4") % Pages.Marks.count_marks(flags)
		var marks := Pages.Marks.new()
		top.add_child(marks)
		marks.present(flags)
	elif site in Pages.Spire.ROUTES:
		status = tr("Wins  ·  %d") % int(notes.wins.get(site,0)) if notes.wins.has(site) else tr("Open route")
	elif site=="altar":
		status = tr("Immortal" if notes.immortal else "All 16 marks collected")
	elif site=="patrol":
		status = notes.hunts_summary()
	elif site=="home":
		status = tr("Journey complete")
	var reading := Ink.label(top,status,19,Ink.JADE)
	reading.name = "FieldProgress"
	reading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reading.size_flags_horizontal = SIZE_SHRINK_END
	if site in Pages.Trials.SITES:
		reading.mouse_filter = MOUSE_FILTER_PASS
		reading.tooltip_text = tr("The crown records a defeated guardian. Each gem marks one eight-second interval.")


func _index(notes: Pages, site: String) -> void:
	var index := notes.pages.find(site)
	var row := Ink.row(self,4)
	row.name = "FieldIndex"
	var previous := UI.sized_button(tr("Previous"),"FieldPrevious",18)
	previous.tooltip_text = tr("Previous page  ·  PgUp")
	previous.custom_minimum_size = Vector2(108,54)
	UI.set_action_disabled(previous,index<=0)
	if not previous.disabled:
		previous.pressed.connect(page_selected.emit.bind(notes.pages[index-1]))
	row.add_child(previous)
	Ink.gap(row)
	for id in notes.pages:
		var button := Button.new()
		button.name = "Visit_"+id
		button.icon = Plate.stamp(id)
		button.texture_filter = TEXTURE_FILTER_NEAREST
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.custom_minimum_size = Vector2(52,54)
		button.toggle_mode = true
		button.set_pressed_no_signal(id==site)
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.tooltip_text = notes.place(id)
		button.accessibility_name = button.tooltip_text
		button.pressed.connect(page_selected.emit.bind(id))
		for mode in ["normal","hover","pressed","hover_pressed","focus"]:
			var frame := UI.flat_style(Color("223548") if mode!="normal" else Color("08111d"),Color("ebc376"),0,0,Vector4(3,3,3,3))
			if mode=="focus":
				frame.bg_color = Color.TRANSPARENT
				frame.set_border_width_all(2)
			elif mode!="normal":
				frame.border_width_bottom = 3
			button.add_theme_stylebox_override(mode,frame)
		row.add_child(button)
	Ink.gap(row)
	var next := UI.sized_button(tr("Next"),"FieldNext",18)
	next.tooltip_text = tr("Next page  ·  E / PgDn")
	next.custom_minimum_size = Vector2(108,54)
	UI.set_action_disabled(next,index+1>=notes.pages.size())
	if not next.disabled:
		next.pressed.connect(page_selected.emit.bind(notes.pages[index+1]))
	row.add_child(next)
