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
const TO_GATE := "Walk to the East Gate"
const GOLD := Color("e6bd86")
const Patrol := preload("patrol_shortcut.gd")
const News := preload("town_news.gd")
const Signs := preload("shop_signs.gd")
const Glyph := preload("res://src/presentation/hud_glyph.gd")
const Prompt := preload("street_prompt.gd")

var stops: Dictionary = {}
var header_buttons: Dictionary = {}
var objective: Label
var prompt: Prompt
var left: Glyph
var right: Glyph
var news: News
var chapter: Patrol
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
	chapter = Patrol.new()
	header_buttons.chapter = chapter
	header.add_child(chapter)
	for spec in [["depart", TO_GATE, "WalkToGate"], ["talents", "Talents C", "OpenCharacter"], ["journal", "Journal J", "OpenStory"], ["news", "News", "TownNews"], ["settings", "Settings F1", "StreetSettings"]]:
		var button := Glyph.new("gate" if spec[0] == "depart" else spec[0], spec[2])
		button.describe(spec[1])
		button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		header_buttons[spec[0]] = button
		header.add_child(button)
	header_buttons.talents.pressed.connect(func(): character_requested.emit())
	header_buttons.journal.pressed.connect(func(): story_requested.emit())
	header_buttons.news.pressed.connect(func(): news_toggled.emit())
	header_buttons.settings.pressed.connect(func(): settings_requested.emit())


func set_at_gate(arrived: bool) -> void:
	header_buttons.depart.describe("Choose Contract" if arrived else TO_GATE)


func set_shortcuts(points: int, unread: int) -> void:
	header_buttons.talents.describe("Talents C", tr("Talents C · %d") % points if points > 0 else "", points > 0)
	header_buttons.journal.describe("Journal J", tr("Journal J · %d") % unread if unread > 0 else "", unread > 0)


func _build_signs(canvas: Control, rows: Array) -> void:
	for row: Dictionary in rows:
		var id := String(row.id)
		var sign := Glyph.new("talk" if id.begins_with("npc:") else id, "TownStop_" + id.replace(":", "_"))
		sign.street_sign = true
		sign.pressed.connect(func(): stop_pressed.emit(id))
		canvas.add_child(sign)
		stops[id] = sign


func set_sign(id: String, title: String, tooltip: String, available: bool, active: bool, locked: bool, unread: bool) -> void:
	var sign: Glyph = stops[id]
	sign.disabled = not available
	sign.locked = locked
	sign.active = active
	sign.describe(title, tooltip, unread)


func place_sign(id: String, screen_x: float) -> void:
	var sign: Glyph = stops[id]
	var y := int(Signs.HEIGHT.get(id, 344))
	sign.position = Vector2(roundf(screen_x - 24), y)
	sign.size = Vector2(48, 48)
	sign.visible = not sign.disabled and Signs.in_view(sign.position.x+24)


func sign_visible(id: String) -> bool:
	return stops.has(id) and (stops[id] as Button).visible


func _build_navigation(canvas: Control) -> void:
	prompt = Prompt.new()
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
	prompt.show_action(text, clickable)


func _build_news(canvas: Control) -> void:
	news = News.new()
	canvas.add_child(news)
	news.dismissed.connect(func(): news_toggled.emit())
	news.settings_requested.connect(func(): settings_requested.emit())
	news.title_requested.connect(func(): title_requested.emit())
	news.journal_requested.connect(func():
		news_toggled.emit()
		story_requested.emit())


static func _label(text: String, node_name: String, font_size: int, color: Color = ShellTheme.BONE) -> Label:
	var label := UiKit.colored_label(text, font_size, color)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
