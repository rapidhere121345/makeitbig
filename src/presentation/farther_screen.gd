extends Control
## A patrol continues after this screen closes. All decisions return to the
## game shell so the screen never owns a simulation or mutates the save.
signal back
signal patrol_requested(road: String, limit: int, seek: bool)
signal stop_requested
signal proof_requested(site: String, auto: bool)
signal confirmed

const Roads := preload("res://src/systems/farther_along.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Art := preload("res://src/presentation/side_art.gd")
const GOLD := Color("f4cd8b")
const JADE := Color("82ead5")
const FAMILY := {"piercing_continuation":"Piercing Arrow Continuation Chance","carrier_power":"Base Carrier Power","projectile_lifetime":"Projectile Lifetime","turn_response":"Turn Response","critical_chance":"Critical Chance"}
var _page: VBoxContainer
var _profile := {}
var _state := {}
var _status: Label
var _confirming := false
var _auto := false
var _selection := ""
var _count := 1
var _seek := false
var _message := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Shell.create()
	Shell.add_backdrop(self, "contract_screen")
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for edge in ["left","right","bottom","top"]:
		margin.add_theme_constant_override("margin_" + edge, 32 if edge in ["left","right"] else 20)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 14)
	margin.add_child(_page)

func present(profile: Dictionary, state: Dictionary, message: String) -> void:
	_profile = profile
	_state = state
	if state.active or (_selection.is_empty() and state.road != ""):
		_selection = state.road
		_count = state.limit
		_seek = state.seek
	_message = message
	_rebuild()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _profile.is_empty():
		_rebuild()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()

func _cancel() -> void:
	if _confirming:
		_confirming = false
		_rebuild()
	else:
		back.emit()

func _rebuild() -> void:
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	_status = null
	var header := _row(_page)
	var title := _line(header, tr("Everlife Altar" if _confirming else "Farther Along"), 34, GOLD)
	title.add_theme_font_override("font", Shell.ui_font())
	_button(header, "Cancel" if _confirming else "Hearthside", _cancel).grab_focus()
	if _confirming:
		_altar()
		return
	var spread := _row(_page)
	spread.size_flags_vertical = SIZE_EXPAND_FILL
	var controls := _column(spread, 0.39, false)
	var proofs := _column(spread, 0.61, true)
	_patrol(controls)
	_proofs(proofs)
	var story := tr("Iven  ·  I can run the road again. What should I look for?")
	if _profile.immortality.unlocked:
		story = tr("Mira returns your medicine to the shared cabinet. Your old pouch holds nuts now.")
	elif Roads.ready(_profile.immortality.proofs):
		story = tr("Iven  ·  All four records are here. The choice is yours.")
	if _state.active:
		story = tr("Return to Hearthside to work on your build. Stop the patrol before a new fight.")
	elif not _message.is_empty():
		story = tr(_message)
	_line(_page, story, 20, GOLD)

func _patrol(box: VBoxContainer) -> void:
	_line(box, tr("Auto patrol"), 26, JADE)
	_line(box, tr("Clear a road once to send your proxy back. Keep playing in town while it hunts."), 20)
	var select := OptionButton.new()
	select.name = "PatrolRoad"
	box.add_child(select)
	var first := -1
	for id in Roads.PATROLS:
		var available := Roads.can_patrol(_profile, id)
		var index := select.item_count
		select.add_item(tr(Roads.PATROLS[id]) if available else tr("%s · Clear first") % tr(Roads.PATROLS[id]))
		select.set_item_metadata(index, id)
		select.set_item_disabled(index, not available)
		if available and (first < 0 or id == _selection):
			first = index
	if first < 0:
		select.add_item(tr("Clear a side contract first"))
		select.select(select.item_count - 1)
	else:
		select.select(first)
	if first >= 0:
		_selection = select.get_item_metadata(first)
	select.disabled = _state.active or first < 0
	select.item_selected.connect(func(i): _selection = select.get_item_metadata(i))
	var repeat := OptionButton.new()
	box.add_child(repeat)
	for name_key in ["One hunt","Three hunts","Repeat until stopped"]:
		repeat.add_item(tr(name_key))
	repeat.select([1,3,0].find(_count))
	repeat.disabled = _state.active
	repeat.item_selected.connect(func(i): _count = [1,3,0][i])
	var seek := _button(box, "Stop on tier III+ continuation", func(): pass)
	seek.toggle_mode = true
	seek.button_pressed = _seek
	seek.disabled = _state.active
	var show_seek := func(on: bool):
		seek.text = ("◆   " if on else "◇   ") + tr("Stop on tier III+ continuation")
		seek.add_theme_color_override("font_color", JADE if on else Shell.BONE)
		_seek = on
	show_seek.call(_seek)
	seek.toggled.connect(show_seek)
	_line(box, tr("New gear takes effect next hunt. Closing the game ends the patrol."), 19, GOLD)
	_status = _line(box, "", 20, JADE)
	_status.size_flags_vertical = SIZE_EXPAND_FILL
	update_status(_state)
	if _state.active:
		_button(box, "Stop patrol", func(): stop_requested.emit())
	else:
		var send := _button(box, "Start patrol", func(): patrol_requested.emit(_selection, _count, _seek))
		send.name = "StartPatrol"
		send.disabled = first < 0
		Shell.apply_primary_button(send)

func update_status(data: Dictionary) -> void:
	_state = data
	if _status == null:
		return
	var heading := tr(data.reason) if data.reason != "" else ""
	if data.active:
		heading = tr("%s  ·  %d / %d packs") % [tr(Roads.PATROLS[data.road]), data.packs, data.total]
	_status.text = heading
	if data.road != "":
		_status.text += "\n" + tr("%d clears  ·  %d items  ·  Peak %d") % [data.cleared, data.items, data.peak]

func _proofs(box: VBoxContainer) -> void:
	var record: Dictionary = _profile.immortality
	var header := _row(box)
	_line(header, tr("Four proofs"), 26, GOLD)
	var mode := _button(header, "Mode  ·  Auto" if _auto else "Mode  ·  Manual", func():
		_auto = not _auto
		_rebuild())
	mode.disabled = _state.active
	_line(box, tr("Defeat each guardian and survive three 8-second intervals. Each diamond is saved separately."), 20)
	for site in Roads.SITES:
		var data: Array = Roads.SITES[site]
		var row := _row(box)
		row.size_flags_vertical = SIZE_EXPAND_FILL
		var view := TextureRect.new()
		view.texture = Art.PLATES[data[2]][0]
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		view.custom_minimum_size = Vector2(86, 58)
		row.add_child(view)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 0)
		row.add_child(info)
		var marks := ""
		for part in 4:
			marks += "◆" if site + str(part) in record.proofs else "◇"
		_line(info, tr(data[0]) + "   " + marks, 21, JADE if Roads.complete(record.proofs,site) else GOLD)
		_line(info, tr(data[3]), 18)
		var go := _button(row, "Retry" if Roads.complete(record.proofs,site) else "Enter", _enter.bind(site))
		go.name = site
		go.disabled = _state.active
		go.tooltip_text = tr(data[1])
		go.size_flags_vertical = SIZE_SHRINK_CENTER
	if record.unlocked:
		_line(box, tr("Immortal  ·  Leia still saves you breakfast."), 21, JADE)
	else:
		var altar := _button(box, "Review Everlife", func():
			_confirming = true
			_rebuild())
		altar.name = "ReviewEverlife"
		altar.disabled = not Roads.ready(record.proofs) or _state.active
		if not altar.disabled:
			Shell.apply_primary_button(altar)

func _enter(site: String) -> void:
	proof_requested.emit(site, _auto)

func _altar() -> void:
	var spread := _row(_page)
	spread.size_flags_vertical = SIZE_EXPAND_FILL
	var scene := TextureRect.new()
	scene.texture = Art.PLATES.town[0]
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.size_flags_horizontal = SIZE_EXPAND_FILL
	scene.size_flags_stretch_ratio = 0.38
	spread.add_child(scene)
	var text := _column(spread, 0.62, true)
	_line(text, tr("Mira  ·  All checked?"), 26, GOLD)
	_line(text, tr("This choice is permanent. Health can never kill you again. Impacts can still move you or interrupt your sequence."), 22)
	_line(text, tr("All Maximum Health rolls convert at full tier on the same item, including future finds. No tallies are spent."), 22)
	var tally := Roads.retire_health(_profile.inventory.equipment.duplicate(true))
	if tally.is_empty():
		_line(text, tr("No health rolls to convert."), 21, JADE)
	for family in tally:
		_line(text, tr("%s  ·  Rolls converted  %d") % [tr(FAMILY[family]), tally[family]], 20, JADE)
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	text.add_child(space)
	var accept := _button(text, "Accept permanent Immortality", func(): confirmed.emit())
	accept.name = "ConfirmEverlife"
	Shell.apply_primary_button(accept)

func _column(parent: Control, ratio: float, warm: bool) -> VBoxContainer:
	var panel := Frame.folio(warm)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	return col

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	return row

func _line(parent: Control, value: String, pixels: int, ink := Shell.BONE) -> Label:
	var line := Label.new()
	line.text = value
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if parent is VBoxContainer else TextServer.AUTOWRAP_OFF
	line.add_theme_font_size_override("font_size", pixels)
	line.add_theme_color_override("font_color", ink)
	line.size_flags_horizontal = SIZE_EXPAND_FILL
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(line)
	return line

func _button(parent: Control, key: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = tr(key)
	button.custom_minimum_size = Vector2(96, 44)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
