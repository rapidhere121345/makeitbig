extends RefCounted
## Controls over the side-view street. The town owns travel and progression.

signal stop_pressed(id: String)
signal walk_pressed(id: String)
signal prompt_pressed
signal character_requested
signal story_requested
signal news_toggled
signal settings_requested
signal title_requested

const ShellTheme := preload("res://src/presentation/shell_theme.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const GOLD := Color("e6bd86")
const COPPER_EDGE := Color("785c41")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const QUIET_FILL := Color("13171be6")
const DESIGN_WIDTH := 1280.0
const Glyph := preload("res://src/presentation/hud_glyph.gd")
const SIGN_Y := {"gate": 264, "contract": 285, "loadout": 275, "forge": 247, "training": 309, "proxy": 265}
const EDGE_INSET := 24.0

var stops: Dictionary = {}
var header_buttons: Dictionary = {}
var profile: Label
var objective: Label
var prompt: Button
var left: Glyph
var right: Glyph
var news: Control
var news_close: Button
var news_objective: Label
var news_status: Label
var news_story: Label
var news_settlement: Label
var news_progress: Label
var left_id := ""
var right_id := ""

func build(canvas: Control, stop_rows: Array) -> void:
	_build_header(canvas)
	_build_signs(canvas, stop_rows)
	_build_navigation(canvas)
	_build_news(canvas)


func _build_header(canvas: Control) -> void:
	Glyph.shade(canvas, 126)
	var header := HBoxContainer.new()
	header.name = "TownHeader"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(header)
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 30
	header.offset_right = -20
	header.offset_top = 15
	header.add_theme_constant_override("separation", 10)
	var identity := VBoxContainer.new()
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 0)
	header.add_child(identity)
	var town := _label("Hearthside", "TownIdentity", 24, GOLD)
	town.add_theme_font_override("font", ShellTheme.ui_font())
	identity.add_child(town)
	objective = _label("", "TownObjective", 19)
	objective.clip_text = true
	objective.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	objective.mouse_filter = Control.MOUSE_FILTER_PASS
	identity.add_child(objective)
	var chapter := _button("Farther Along  [P]", "FartherAlong")
	chapter.visible = false
	header_buttons.chapter = chapter
	header.add_child(chapter)
	for spec in [["depart", "Walk to the East Gate", "WalkToGate"], ["talents", "Talents C", "OpenCharacter"], ["journal", "Journal J", "OpenStory"], ["news", "News", "TownNews"], ["settings", "Settings F1", "StreetSettings"]]:
		var button := Glyph.new("gate" if spec[0] == "depart" else spec[0], spec[2])
		button.describe(spec[1])
		button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		header_buttons[spec[0]] = button
		header.add_child(button)
	header_buttons.talents.pressed.connect(func(): character_requested.emit())
	header_buttons.journal.pressed.connect(func(): story_requested.emit())
	header_buttons.news.pressed.connect(func(): news_toggled.emit())
	header_buttons.settings.pressed.connect(func(): settings_requested.emit())


func set_shortcuts(points: int, unread: int) -> void:
	header_buttons.talents.describe("Talents C", tr("Talents C · %d") % points if points > 0 else "", points > 0)
	header_buttons.journal.describe("Journal J", tr("Journal J · %d") % unread if unread > 0 else "", unread > 0)


func _build_signs(canvas: Control, rows: Array) -> void:
	for row: Dictionary in rows:
		var id := String(row.id)
		var sign := Glyph.new("talk" if id.begins_with("npc:") else id, "TownStop_" + id.replace(":", "_"))
		sign.pressed.connect(func(): stop_pressed.emit(id))
		canvas.add_child(sign)
		stops[id] = sign


func set_sign(id: String, title: String, tooltip: String, available: bool, active: bool, locked: bool) -> void:
	var sign: Glyph = stops[id]
	sign.disabled = not available
	sign.locked = locked
	sign.active = active
	sign.describe(title, tooltip)


func place_sign(id: String, screen_x: float) -> void:
	var sign: Glyph = stops[id]
	var y := int(SIGN_Y.get(id, 360))
	sign.position = Vector2(roundf(screen_x - 24), y)
	sign.size = Vector2(48, 48)
	sign.visible = not sign.disabled and sign.position.x >= EDGE_INSET and sign.position.x + sign.size.x <= DESIGN_WIDTH - EDGE_INSET


func sign_visible(id: String) -> bool:
	return stops.has(id) and (stops[id] as Button).visible


func _build_navigation(canvas: Control) -> void:
	prompt = _button("", "TownProximityPrompt")
	Glyph.clear_chrome(prompt)
	prompt.add_theme_font_size_override("font_size", 23)
	prompt.add_theme_color_override("font_color", Color("ffe0a5"))
	prompt.add_theme_color_override("font_disabled_color", ShellTheme.BONE)
	prompt.add_theme_color_override("font_outline_color", Color("070f1b"))
	prompt.add_theme_constant_override("outline_size", 5)
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.pressed.connect(func(): prompt_pressed.emit())
	canvas.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position = Vector2(380, 622)
	prompt.size = Vector2(520, 52)
	left = Glyph.new("left", "TownPreviousStop")
	right = Glyph.new("right", "TownNextStop")
	left.pressed.connect(func(): walk_pressed.emit(left_id))
	right.pressed.connect(func(): walk_pressed.emit(right_id))
	for edge: Glyph in [left, right]:
		edge.hide()
		canvas.add_child(edge)
		edge.position = Vector2(28 if edge == left else 1204, 624)


func set_edges(previous_id: String, previous_text: String, next_id: String, next_text: String) -> void:
	left_id = previous_id
	right_id = next_id
	left.visible = not previous_id.is_empty()
	right.visible = not next_id.is_empty()
	if left.caption != previous_text:
		left.describe(previous_text)
	if right.caption != next_text:
		right.describe(next_text)


func set_prompt(text: String, clickable: bool) -> void:
	prompt.text = text
	prompt.visible = not text.is_empty()
	prompt.disabled = not clickable
	prompt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW


func _build_news(canvas: Control) -> void:
	news = Control.new()
	news.name = "TownNewsOverlay"
	news.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	news.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(news)
	var shade := ColorRect.new()
	shade.color = Color("0b0f16a3")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	news.add_child(shade)

	var panel := Frame.folio()
	panel.position = Vector2(32, 98)
	panel.size = Vector2(672, 508)
	news.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var title := _label("Town News", "TownNewsTitle", 24, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	news_close = _button("Close", "TownNewsClose")
	news_close.pressed.connect(func(): news_toggled.emit())
	heading.add_child(news_close)

	var scroll := ScrollContainer.new()
	scroll.name = "TownNewsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	profile = _news_line(content, "TownProfile")
	news_objective = _news_line(content, "TownNewsObjective", GOLD)
	news_status = _news_line(content, "TownNewsStatus")
	news_story = _news_line(content, "TownNewsStory")
	news_settlement = _news_line(content, "TownNewsSettlement")
	news_progress = _news_line(content, "TownNewsProgress")
	var help := _news_line(content, "TownHelp", ShellTheme.NEUTRAL)
	help.text = "A / D or ← / → Move · Click Walk · Tab Select a Stop · E Interact Nearby"

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	column.add_child(actions)
	var settings := _button("Display and Sound F1", "TownSettings")
	settings.pressed.connect(func(): settings_requested.emit())
	actions.add_child(settings)
	var return_title := _button("Return to Title", "ReturnToTitle")
	return_title.pressed.connect(func(): title_requested.emit())
	actions.add_child(return_title)
	_link_focus([news_close, settings, return_title])
	news.hide()


static func _link_focus(buttons: Array[Button]) -> void:
	for index in buttons.size():
		var button := buttons[index]
		var previous := button.get_path_to(buttons[posmod(index - 1, buttons.size())])
		var next := button.get_path_to(buttons[(index + 1) % buttons.size()])
		button.focus_previous = previous
		button.focus_next = next
		button.focus_neighbor_top = previous
		button.focus_neighbor_bottom = next
		button.focus_neighbor_left = previous
		button.focus_neighbor_right = next


static func _news_line(parent: Control, node_name: String, color: Color = ShellTheme.BONE) -> Label:
	var label := _label("", node_name, 18, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


static func _label(text: String, node_name: String, font_size: int, color: Color = ShellTheme.BONE) -> Label:
	var label := UiKit.colored_label(text, font_size, color)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _button(text: String, node_name: String) -> Button:
	var button := UiKit.sized_button(text, node_name, 19)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_stylebox_override("normal", _surface(QUIET_FILL, COPPER_EDGE, Vector4(10, 4, 10, 4)))
	button.add_theme_stylebox_override("hover", _surface(Color("35291df5"), GOLD, Vector4(10, 4, 10, 4)))
	button.add_theme_stylebox_override("pressed", _surface(Color("302317"), GOLD, Vector4(10, 4, 10, 4)))
	button.add_theme_stylebox_override("disabled", _surface(QUIET_FILL, Color("4a4741"), Vector4(10, 4, 10, 4)))
	return button


static func _surface(fill: Color, border: Color, margins: Vector4) -> StyleBoxFlat:
	return UiKit.flat_style(fill, border, 1, 3, margins)
