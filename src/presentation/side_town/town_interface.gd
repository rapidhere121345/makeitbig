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
const PANEL_FILL := Color("14191cee")
const QUIET_FILL := Color("13171be6")
const DESIGN_WIDTH := 1280.0
const SIGN_WIDTH := 222.0
const SIGN_HEIGHT := 38.0
const FACILITY_SIGN_Y := 270.0
const RESIDENT_SIGN_Y := 365.0
const EDGE_INSET := 24.0

var stops: Dictionary = {}
var header_buttons: Dictionary = {}
var profile: Label
var objective: Label
var prompt: Button
var left: Button
var right: Button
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
	var header := PanelContainer.new()
	header.name = "TownHeader"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.position = Vector2(16, 12)
	header.size = Vector2(1248, 76)
	var style := _surface(PANEL_FILL, COPPER_EDGE, Vector4(14, 6, 14, 6))
	style.set_border_width_all(0)
	style.border_width_bottom = 1
	header.add_theme_stylebox_override("panel", style)
	canvas.add_child(header)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	header.add_child(row)
	var identity := VBoxContainer.new()
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.custom_minimum_size.x = 132.0
	identity.add_theme_constant_override("separation", -2)
	row.add_child(identity)
	var town := _label("Hearthside", "TownIdentity", 19, GOLD)
	town.theme_type_variation = "DisplayLabel"
	identity.add_child(town)
	profile = _label("", "TownProfile", 18, ShellTheme.NEUTRAL)
	identity.add_child(profile)

	objective = _label("", "TownObjective", 21)
	objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_constant_override("line_spacing", -6)
	objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(objective)

	for spec in [["talents", "Talents C", "OpenCharacter"], ["journal", "Journal J", "OpenStory"], ["news", "News", "TownNews"]]:
		var button := _button(spec[1], spec[2])
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header_buttons[spec[0]] = button
		row.add_child(button)
	header_buttons.talents.pressed.connect(func(): character_requested.emit())
	header_buttons.journal.pressed.connect(func(): story_requested.emit())
	header_buttons.news.pressed.connect(func(): news_toggled.emit())
	var settings_space := Control.new()
	settings_space.custom_minimum_size.x = 120
	settings_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(settings_space)


func _build_signs(canvas: Control, rows: Array) -> void:
	for row: Dictionary in rows:
		var id := String(row.id)
		var sign := _button("", "TownStop_" + id.replace(":", "_"))
		if not id.begins_with("npc:"):
			sign.add_theme_font_override("font", ShellTheme.ui_font())
			sign.add_theme_font_size_override("font_size", ShellTheme.MIN_FONT_SIZE)
		sign.size = Vector2(SIGN_WIDTH, SIGN_HEIGHT)
		sign.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		sign.pressed.connect(func(): stop_pressed.emit(id))
		canvas.add_child(sign)
		stops[id] = sign


func set_sign(id: String, text: String, tooltip: String, available: bool, active: bool) -> void:
	var sign: Button = stops[id]
	sign.text = text
	sign.tooltip_text = tooltip
	sign.disabled = not available
	sign.add_theme_stylebox_override("normal", _surface(QUIET_FILL, GOLD if active else COPPER_EDGE, Vector4(10, 4, 10, 4)))
	sign.add_theme_color_override("font_color", GOLD if active else ShellTheme.BONE)


func place_sign(id: String, screen_x: float) -> void:
	var sign: Button = stops[id]
	var resident := id.begins_with("npc:")
	var width := 136.0 if resident else SIGN_WIDTH
	sign.position = Vector2(roundf(screen_x - width * 0.5), RESIDENT_SIGN_Y if resident else FACILITY_SIGN_Y)
	sign.size = Vector2(width, SIGN_HEIGHT)
	sign.visible = sign.position.x >= EDGE_INSET and sign.position.x + width <= DESIGN_WIDTH - EDGE_INSET


func sign_visible(id: String) -> bool:
	return stops.has(id) and (stops[id] as Button).visible


func _build_navigation(canvas: Control) -> void:
	prompt = _button("", "TownProximityPrompt")
	prompt.position = Vector2(380, 651)
	prompt.size = Vector2(520, 42)
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.pressed.connect(func(): prompt_pressed.emit())
	canvas.add_child(prompt)

	left = _button("", "TownPreviousStop")
	left.position = Vector2(24, 651)
	left.size = Vector2(224, 42)
	left.hide()
	left.pressed.connect(func(): walk_pressed.emit(left_id))
	canvas.add_child(left)
	right = _button("", "TownNextStop")
	right.position = Vector2(1032, 651)
	right.size = Vector2(224, 42)
	right.hide()
	right.pressed.connect(func(): walk_pressed.emit(right_id))
	canvas.add_child(right)


func set_edges(previous_id: String, previous_text: String, next_id: String, next_text: String) -> void:
	left_id = previous_id
	right_id = next_id
	left.visible = not previous_id.is_empty()
	right.visible = not next_id.is_empty()
	left.text = previous_text
	right.text = next_text


func set_prompt(text: String, clickable: bool) -> void:
	prompt.text = text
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

	var panel := PanelContainer.new()
	panel.position = Vector2(24, 98)
	panel.size = Vector2(672, 508)
	panel.add_theme_stylebox_override("panel", _surface(PANEL_FILL, COPPER_EDGE, Vector4(18, 14, 18, 14)))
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
