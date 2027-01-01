extends HBoxContainer
## One index for both the East Gate and Loadout. Text and figures remain
## available with a keyboard, including the skills that have yet to unlock.
const Modal := preload("res://src/presentation/modal_frame.gd")
const Branch := preload("res://src/presentation/contract/arrow_branch.gd")
const Readings := preload("res://src/presentation/contract/guide_readings.gd")
const Example := preload("res://src/presentation/contract/technique_preview.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Icons := preload("res://src/presentation/combat_skill_icons.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Dispatch := preload("res://src/presentation/contract/dispatch_art.gd")
const ART := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const BOW := preload(ART + "/chronicle/bow.png")
const GOLD := Color("ffcf83")
const AMBER := Color("ffdaa0")
const LIGHT := Color("fff5dd")
const MUTED := Color("b9cde0")
const JADE := Color("79ddd1")
var readings := Readings.new()
var _buttons := {}
var _index := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _page := VBoxContainer.new()
var _selected := ""
var _immortal := false


func _init() -> void:
	name = "RangerGuide"
	texture_filter = TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation", 22)
	_index.name = "GuideIndex"
	_index.custom_minimum_size.x = 242
	_index.add_theme_constant_override("separation", 5)
	add_child(_index)
	var divider := ColorRect.new()
	divider.custom_minimum_size.x = 1
	divider.color = Color("3e505f")
	add_child(divider)
	_scroll.name = "GuideScroll"
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_page.name = "GuidePage"
	_page.size_flags_horizontal = SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 12)
	_scroll.add_child(_page)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _selected.is_empty():
		_refresh_language.call_deferred()


func _refresh_language() -> void:
	# Unit suffixes and the equipped rune/law names are assembled from
	# several translations. Refresh the right page in place, keeping the
	# selected technique, keyboard focus and scroll offset.
	if not is_inside_tree() or not is_visible_in_tree() or not _buttons.has(_selected):
		return
	var page := _selected
	var offset := _scroll.scroll_vertical
	_selected = ""
	_select(page)
	_scroll.scroll_vertical = offset


func show_guide(snapshot: Dictionary, level: int, registry: EarlySkillRegistry,
		readable: PlayerReadableBuild, first := "build", immortal := false) -> void:
	_immortal = immortal
	readings.configure(snapshot, level, registry, readable)
	_buttons.clear()
	_clear(_index)
	_selected = ""
	for id: String in Readings.ORDER:
		_entry(id)
	if first not in _buttons:
		first = "build"
	_select(first)
	var dialog := get_parent() as AcceptDialog
	var available := dialog.get_parent().get_viewport().get_visible_rect().size
	var extent := Vector2i(minf(982,available.x-46), minf(598,available.y-76))
	Modal.present(dialog,extent)
	Modal.focus_next_frame((_buttons[first] as Button))


func _entry(id: String) -> void:
	var button := Button.new()
	button.name = "Guide_" + id
	button.custom_minimum_size.y = 46
	button.size_flags_vertical = SIZE_EXPAND_FILL
	button.icon = Enamel.get_icon("loadout") if id == "build" else Icons.emblem(id,32)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.toggle_mode = true
	button.text = readings.titles[id]
	button.add_theme_font_size_override("font_size",18)
	button.add_theme_constant_override("h_separation", 9)
	button.add_theme_color_override("font_color", MUTED if id in readings.unlocks else LIGHT)
	button.add_theme_color_override("font_pressed_color", AMBER)
	button.add_theme_color_override("font_hover_pressed_color", GOLD)
	for state in ["normal","pressed","hover_pressed","hover"]:
		var skin := StyleBoxFlat.new()
		var lit: bool = state.contains("pressed")
		skin.bg_color = Color("20354a") if lit else (Color("16293c") if state=="hover" else Color("0c1928"))
		skin.set_content_margin_all(6)
		skin.content_margin_left = 10
		skin.content_margin_right = 48
		if lit:
			skin.border_width_left = 4
			skin.border_color = GOLD
		button.add_theme_stylebox_override(state,skin)
	_index.add_child(button)
	if id != "build":
		if id in readings.unlocks:
			var lock := TextureRect.new()
			lock.texture = Dispatch.stamp(Dispatch.LOCKED)
			lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock.mouse_filter = MOUSE_FILTER_IGNORE
			button.add_child(lock)
			lock.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
			lock.position = Vector2(button.size.x-38,button.size.y/2.0-14)
			lock.size = Vector2(28,28)
			button.tooltip_text = readings.unlocks[id]
		else:
			var key := _label(button,readings.keys[id],18,GOLD)
			key.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			key.offset_right = -18
			key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.pressed.connect(_select.bind(id))
	button.gui_input.connect(_navigate.bind(id))
	_buttons[id] = button


func _navigate(event: InputEvent, id: String) -> void:
	if event.is_action_pressed("ui_page_up") or event.is_action_pressed("ui_page_down"):
		_scroll.scroll_vertical += -180 if event.is_action_pressed("ui_page_up") else 180
		accept_event()
		return
	var delta := int(event.is_action_pressed("ui_down")) - int(event.is_action_pressed("ui_up"))
	if delta == 0:
		return
	accept_event()
	var i := posmod(Readings.ORDER.find(id)+delta, Readings.ORDER.size())
	var next: String = Readings.ORDER[i]
	(_buttons[next] as Button).grab_focus()
	_select(next)


func _select(id: String) -> void:
	for key in _buttons:
		(_buttons[key] as Button).set_pressed_no_signal(key == id)
	if _selected == id:
		return
	_selected = id
	_clear(_page)
	_scroll.scroll_vertical = 0
	if id == "build":
		_overview()
		return
	var example := Example.new()
	example.action = id
	_page.add_child(example)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",12)
	_page.add_child(header)
	var title := _label(header, readings.titles[id], 28, LIGHT)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	var tag: String = readings.unlocks.get(id,readings.keys[id])
	var condition := _label(header,tag,18,GOLD if id in readings.unlocks else JADE)
	condition.name = "SkillCondition"
	condition.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_grid(readings.figures(id))
	var notes := readings.guidance(id)
	_paragraph(notes[0],LIGHT,22)
	_paragraph(notes[1],MUTED,18)


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _label(parent: Control, copy: String, pixels: int, tone: Color) -> Label:
	var label := Label.new()
	label.text = copy
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.theme_type_variation = "DisplayLabel" if pixels >= 28 else "Label"
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",tone)
	parent.add_child(label)
	return label


func _paragraph(copy: String, tone: Color, pixels: int) -> void:
	var line := _label(_page,copy,pixels,tone)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_constant_override("line_spacing",3)


func _grid(values: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.name = "Readings"
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",8)
	_page.add_child(grid)
	for caption: String in values:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation",0)
		grid.add_child(col)
		_label(col,caption,18,MUTED)
		var entry: String = values[caption]
		if entry.ends_with(" s"):
			entry = tr("%s s") % entry.trim_suffix(" s")
		var value := _label(col,entry,22,JADE if entry == "Immortal" or (caption=="Arrow growth" and entry!="Untested") else GOLD)
		value.theme_type_variation = "DataLabel"


func _overview() -> void:
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation",16)
	_page.add_child(heading)
	var icon := TextureRect.new()
	icon.texture = BOW
	icon.custom_minimum_size = Vector2(200,100)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(icon)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.add_child(names)
	_label(names,"Ranger   ·   Lv.%d" % readings.level,28,LIGHT)
	for key: String in readings.names:
		var pieces := PackedStringArray()
		for title: String in readings.names[key]:
			pieces.append(tr(title))
		var nameplate := _label(names, tr(key) + "   ·   " + ", ".join(pieces),18,AMBER)
		nameplate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := ColorRect.new()
	row.color = Color("60482f")
	row.custom_minimum_size.y = 1
	_page.add_child(row)
	var items := {}
	for code: String in Readings.STATS:
		if _immortal and code == "max_health":
			items["Life"] = "Immortal"
		else:
			items[Readings.STATS[code]] = readings.readings[code]
	items["Arrow growth"] = PlayerReadableBuild.growth_title(readings.report)
	_grid(items)
	var sample := HBoxContainer.new()
	sample.name = "ArrowGrowth"
	sample.add_theme_constant_override("separation",16)
	_page.add_child(sample)
	sample.add_child(Branch.new(readings.successors==2))
	var details := VBoxContainer.new()
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	sample.add_child(details)
	var success := "A chain sends one arrow onward." if readings.successors==1 else "A chain sends two arrows onward."
	var copy := _label(details, success,22,LIGHT)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not readings.ratio.is_empty():
		var average := tr("%s × %d = %s new arrows per hit, on average") % [readings.readings.p,readings.successors,readings.ratio]
		var total := _label(details, average,18,JADE)
		total.name = "ExpectedSuccessors"
		total.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		var hint := _label(details,"Every arrow in the chain expires at the same time.",18,MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if readings.report == "Unverified":
		_paragraph("Test your gear at Iven’s Range. Swap one piece and compare the results.",MUTED,18)
	else:
		_paragraph("Iven’s Range estimates your hits. The Battle Report counts the ones that landed.",MUTED,18)
