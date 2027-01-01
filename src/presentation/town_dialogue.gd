extends Control
## A voluntary conversation stays in the town and preserves the avatar/camera.
## Only finishing the last line emits a read receipt; closing early is not read.

signal finished(entry_id: String)
signal dismissed

const Prose := preload("res://src/presentation/chronicle_prose.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const ShellTheme = preload("res://src/presentation/shell_theme.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const ArtSets := preload("res://src/presentation/art/art_sets.gd")
const PORTRAIT_ROOT := ArtSets.NORTHSTAR_V01 + "/voices/"
const NPC_ROLES := {"mira":"Winter Tower Keeper", "iven":"Chronicler", "taren":"Traveling Merchant", "leia":"Keeper's Apprentice", "oren":"Mender"}
const NPC_NAMES := {"mira":"Mira", "iven":"Iven", "taren":"Taren", "leia":"Leia", "oren":"Oren"}

const INK_STEEL_WELL := Color("0a131cd8")
const INK_STEEL_BUTTON := Color("13202de0")
const INK_STEEL_HOVER := Color("1b2c3df0")
const INK_STEEL_SELECTED := Color("203244f2")
const INK_STEEL_DISABLED := Color("09101788")
const CANDLE_GOLD := Color("e6ba73")
const CANDLE_GOLD_EDGE := Color("b88b4aa6")
const IVORY_BODY := Color("f0e6d2")
const IVORY_BRIGHT := Color("fff2d6")
const WANDERER_SPEAKER := Color("d6e3ee")
const SLATE_SECONDARY := Color("a8bccd")
const SLATE_RULE := Color("5a738a7a")

var above_street := false
var guest_id := ""
var _spot: ShaderMaterial
var _entry: Dictionary = {}
var _page := 0
var _panel: PanelContainer
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _divider: ColorRect
var _speaker: Label
var _role: Label
var _speech: Prose
var _count: Label
var _next: Button
var _previous: Button
var _close: Button
var _return_focus: WeakRef


func _ready() -> void:
	name = "TownDialogue"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = ShellTheme.create()
	var shade := ColorRect.new()
	shade.name = "DialogueShade"
	shade.color = Color(0.02, 0.035, 0.06, 0.09 if above_street else 0.34)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if above_street:
		_spot = ShaderMaterial.new()
		_spot.shader = preload("res://src/presentation/side_town/conversation.gdshader")
		shade.material = _spot
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_panel = Frame.folio(false)
	_panel.name = "DialoguePanel"
	_panel.anchor_left = 0.12
	_panel.anchor_right = 0.88
	if above_street:
		_panel.offset_top = 48
		_panel.offset_bottom = 342
	else:
		_panel.anchor_top = 1.0
		_panel.anchor_bottom = 1.0
		_panel.offset_top = -396
		_panel.offset_bottom = -102
	add_child(_panel)

	var inner := MarginContainer.new()
	inner.name = "DialogueInnerMargins"
	inner.add_theme_constant_override("margin_left", 10)
	inner.add_theme_constant_override("margin_right", 10)
	inner.add_theme_constant_override("margin_top", 6)
	inner.add_theme_constant_override("margin_bottom", 6)
	_panel.add_child(inner)

	var row := HBoxContainer.new()
	row.name = "DialogueRow"
	row.add_theme_constant_override("separation", 24)
	inner.add_child(row)

	var portrait_col := VBoxContainer.new()
	portrait_col.name = "DialoguePortraitColumn"
	portrait_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait_col.add_theme_constant_override("separation", 6)
	row.add_child(portrait_col)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.name = "DialoguePortraitFrame"
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_theme_stylebox_override("panel", _portrait_well_style(true))
	portrait_col.add_child(_portrait_frame)

	_portrait = TextureRect.new()
	_portrait.name = "DialoguePortrait"
	_portrait.custom_minimum_size = Vector2(128, 160)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)

	var column := VBoxContainer.new()
	column.name = "DialogueContentColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	row.add_child(column)

	var heading := HBoxContainer.new()
	heading.name = "DialogueHeading"
	heading.add_theme_constant_override("separation", 14)
	column.add_child(heading)

	var identity := VBoxContainer.new()
	identity.name = "DialogueIdentity"
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 2)
	heading.add_child(identity)

	_speaker = UiKit.colored_label("", 28, IVORY_BRIGHT)
	_speaker.theme_type_variation = "DisplayLabel"
	_speaker.name = "DialogueSpeaker"
	identity.add_child(_speaker)

	_role = UiKit.colored_label("", 18, SLATE_SECONDARY)
	_role.name = "DialogueRole"
	_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(_role)

	_close = Button.new()
	_close.name = "CloseDialogue"
	_close.text = "Close Esc"
	_close.add_theme_font_size_override("font_size", 18)
	_close.custom_minimum_size = Vector2(114, 38)
	_close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_style_secondary_button(_close)
	## The advertised Esc must work while a dialogue button holds focus: GUI
	## focus consumes the key before the hub's unhandled handler sees it, so
	## the close action rides a real shortcut.
	var close_shortcut := Shortcut.new()
	var close_key := InputEventKey.new()
	close_key.keycode = KEY_ESCAPE
	close_key.physical_keycode = KEY_ESCAPE
	close_shortcut.events = [close_key]
	_close.shortcut = close_shortcut
	_close.pressed.connect(close_dialogue)
	heading.add_child(_close)

	_divider = ColorRect.new()
	_divider.name = "DialogueRule"
	_divider.color = CANDLE_GOLD_EDGE
	_divider.custom_minimum_size = Vector2(0, 1)
	_divider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_divider)

	var speech_pad := MarginContainer.new()
	speech_pad.name = "DialogueSpeechPad"
	speech_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speech_pad.add_theme_constant_override("margin_top", 4)
	speech_pad.add_theme_constant_override("margin_bottom", 4)
	speech_pad.add_theme_constant_override("margin_right", 8)
	column.add_child(speech_pad)

	_speech = Prose.new()
	_speech.add_theme_font_size_override("font_size", 22)
	_speech.add_theme_color_override("font_color", IVORY_BODY)
	_speech.name = "DialogueSpeech"
	_speech.add_theme_constant_override("line_spacing", 8)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_speech.custom_minimum_size.y = 74
	speech_pad.add_child(_speech)

	var controls := HBoxContainer.new()
	controls.name = "DialogueControls"
	controls.add_theme_constant_override("separation", 12)
	column.add_child(controls)

	_count = UiKit.colored_label("", 18, SLATE_SECONDARY)
	_count.name = "DialoguePageCount"
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(_count)

	_previous = Button.new()
	_previous.name = "DialoguePrevious"
	_previous.text = "Previous Line"
	_previous.disabled = true
	_previous.add_theme_font_size_override("font_size", 20)
	_previous.custom_minimum_size = Vector2(132, 42)
	_style_secondary_button(_previous)
	_previous.pressed.connect(previous_line)
	controls.add_child(_previous)

	_next = Button.new()
	_next.name = "DialogueNext"
	_next.add_theme_font_size_override("font_size", 20)
	_next.custom_minimum_size = Vector2(192, 42)
	ShellTheme.apply_primary_button(_next)
	_next.add_theme_stylebox_override("focus", _focus_box())
	_next.add_theme_color_override("font_color", IVORY_BRIGHT)
	_next.add_theme_color_override("font_hover_color", IVORY_BRIGHT)
	_next.add_theme_color_override("font_pressed_color", CANDLE_GOLD)
	_next.pressed.connect(advance)
	controls.add_child(_next)

	for button: Button in [_close, _previous, _next]:
		button.focus_mode = Control.FOCUS_ALL
	_update_focus_order()
	hide()


func frame_street(center_x: float) -> void:
	if _spot != null:
		_spot.set_shader_parameter("centre", center_x)


func open_conversation(entry: Dictionary) -> bool:
	if _panel == null or not entry.get("pages") is Array or entry.pages.is_empty():
		return false
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and not is_ancestor_of(owner):
		_return_focus = weakref(owner)
	else:
		_return_focus = null
	_entry = entry.duplicate(true)
	if above_street:
		guest_id = visiting_resident(entry)
		_panel.offset_top = 80 if _entry.pages.size()==1 else 48
		_panel.offset_bottom = 336 if _entry.pages.size()==1 else 342
		_speech.custom_minimum_size.y = 42 if _entry.pages.size()==1 else 74
	_page = 0
	show()
	_render_line()
	_next.grab_focus()
	return true


func is_open() -> bool:
	return visible and not _entry.is_empty()


func advance() -> void:
	if not is_open(): return
	if _page < _entry.pages.size() - 1:
		_page += 1
		_render_line()
		return
	var id := String(_entry.id)
	close_dialogue()
	finished.emit(id)


func previous_line() -> void:
	if not is_open(): return
	_page = maxi(0, _page - 1)
	_render_line()


func close_dialogue() -> void:
	if not is_open(): return
	hide()
	_entry.clear()
	guest_id = ""
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and is_ancestor_of(focus): focus.release_focus()
	var previous = _return_focus.get_ref() if _return_focus != null else null
	if is_instance_valid(previous) and previous.is_inside_tree() and previous.is_visible_in_tree():
		previous.grab_focus()
	_return_focus = null
	dismissed.emit()


func dialogue_report() -> Dictionary:
	return {"open":is_open(), "entry_id":String(_entry.get("id", "")), "page":_page,
		"pages":(_entry.get("pages",[]) as Array).size(), "speaker":_speaker.text if _speaker != null else "",
		"portrait":_portrait.texture.resource_path if _portrait != null and _portrait.texture != null else ""}


func _render_line() -> void:
	var previous_had_focus := get_viewport().gui_get_focus_owner() == _previous
	var line := String(_entry.pages[_page])
	var parts := speaker_line(_entry, line)
	var name_value := String(parts.speaker)
	_speaker.text = name_value
	_speech.text = String(parts.speech)
	_speech.balance()
	var portrait_id := portrait_id_for_line(_entry, line)
	var active_npc := portrait_id in NPC_NAMES
	_speaker.add_theme_color_override("font_color", IVORY_BRIGHT if active_npc else WANDERER_SPEAKER)
	if _portrait_frame != null:
		_portrait_frame.add_theme_stylebox_override("panel", _portrait_well_style(active_npc))
	if _divider != null:
		_divider.color = CANDLE_GOLD_EDGE if active_npc else SLATE_RULE
	# A visitor can join a conversation. Keep speaker, portrait and role together.
	var role := String(NPC_ROLES.get(portrait_id, "Ranger"))
	_role.text = role + " · " + String(_entry.get("title", ""))
	_portrait.texture = portrait_for_line(_entry, line)
	# Speaker changes keep the same reading origin and panel size.
	_portrait.visible = true
	_count.text = "Line %d / %d" % [_page + 1, _entry.pages.size()]
	_previous.visible = _entry.pages.size() > 1
	if not _previous.visible: _count.text = ""
	_previous.disabled = _page == 0
	_next.text = "Finish E / Enter" if _page == _entry.pages.size() - 1 else "Continue E / Enter"
	_update_focus_order()
	if previous_had_focus and _previous.disabled:
		_next.grab_focus()


func _update_focus_order() -> void:
	var buttons: Array[Button] = [_close]
	if not _previous.disabled: buttons.append(_previous)
	buttons.append(_next)
	for index in range(buttons.size()):
		var button := buttons[index]
		var before := button.get_path_to(buttons[posmod(index - 1, buttons.size())])
		var after := button.get_path_to(buttons[(index + 1) % buttons.size()])
		button.focus_previous = before
		button.focus_next = after
		button.focus_neighbor_left = before
		button.focus_neighbor_right = after
		button.focus_neighbor_top = before
		button.focus_neighbor_bottom = after


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if key == KEY_E: advance()
	elif key in [KEY_ENTER, KEY_SPACE]:
		var owner := get_viewport().gui_get_focus_owner() as Button
		if owner != null and is_ancestor_of(owner) and not owner.disabled:
			owner.pressed.emit()
		else:
			advance()
	elif key == KEY_ESCAPE: close_dialogue()
	else: return
	get_viewport().set_input_as_handled()


func _portrait_well_style(active_npc: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = INK_STEEL_WELL
	box.border_color = CANDLE_GOLD_EDGE if active_npc else SLATE_RULE
	box.set_border_width_all(1)
	if active_npc:
		box.border_width_top = 2
	box.set_corner_radius_all(2)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _focus_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color.TRANSPARENT
	box.border_color = CANDLE_GOLD
	box.set_border_width_all(1)
	box.border_width_left = 4
	box.set_corner_radius_all(2)
	return box


func _button_style(fill: Color, left_accent: Color, left_width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = left_accent
	box.set_border_width_all(0)
	box.border_width_left = left_width
	box.set_corner_radius_all(2)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _style_secondary_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _button_style(INK_STEEL_BUTTON, SLATE_RULE, 1))
	button.add_theme_stylebox_override("hover", _button_style(INK_STEEL_HOVER, CANDLE_GOLD, 3))
	button.add_theme_stylebox_override("pressed", _button_style(INK_STEEL_SELECTED, CANDLE_GOLD, 4))
	button.add_theme_stylebox_override("disabled", _button_style(INK_STEEL_DISABLED, SLATE_RULE, 1))
	button.add_theme_stylebox_override("focus", _focus_box())
	button.add_theme_color_override("font_color", IVORY_BODY)
	button.add_theme_color_override("font_hover_color", IVORY_BRIGHT)
	button.add_theme_color_override("font_pressed_color", CANDLE_GOLD)
	button.add_theme_color_override("font_disabled_color", SLATE_SECONDARY)


# A resident can join a neighbour's conversation. Keep the visitor in
# the shot throughout the exchange, including replies by the host.
static func visiting_resident(entry: Dictionary) -> String:
	for line: String in entry.get("pages", []):
		var id := portrait_id_for_line(entry, line)
		if id in NPC_NAMES and id != entry.get("npc", ""):
			return id
	return ""


static func portrait_id_for_line(entry: Dictionary, line: String) -> String:
	var speaker := String(speaker_line(entry, line).speaker)
	if speaker == "Wanderer": return "ranger"
	for id: String in NPC_NAMES:
		if speaker == NPC_NAMES[id]: return id
	return String(entry.get("npc", ""))


static func speaker_line(entry: Dictionary, line: String) -> Dictionary:
	# Split only recognized speakers, not ordinary prose that happens to use a colon.
	for delimiter: String in [":", "\uff1a"]:
		var split := line.find(delimiter)
		if split < 0:
			continue
		var speaker := line.substr(0, split).strip_edges()
		if speaker == "Wanderer" or speaker in NPC_NAMES.values():
			return {"speaker": speaker, "speech": line.substr(split + 1).strip_edges()}
	return {"speaker": String(entry.get("npc_name", "")), "speech": line}


static func portrait_for_line(entry: Dictionary, line: String) -> Texture2D:
	var id := portrait_id_for_line(entry, line)
	if id != "ranger" and id not in NPC_NAMES: return null
	var path := PORTRAIT_ROOT.path_join(id + ".png")
	return load(path) as Texture2D if ResourceLoader.exists(path) else null
