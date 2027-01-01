class_name TitleScreen
extends Control
## Look down the mountain toward Hearthside. The menu fits the shadow of
## the near pines and leaves the moon, the path and the Ranger uncovered.

signal new_game_requested(initial_class: String)
signal continue_requested
signal settings_requested
signal quit_requested

const Shell := preload("res://src/presentation/shell_theme.gd")
const Vintage := preload("res://src/presentation/title_art_helper.gd")
const Vista := preload("res://src/presentation/winter_vista.gd")
const WarningDialog := preload("res://src/presentation/journey_warning.gd")
const Hearth := preload("res://src/presentation/hearth_journey.gd")
const Trim := preload("res://src/presentation/northstar_trim.gd")
const GILT := preload("res://src/presentation/gilt_title.gdshader")
const Status := preload("res://src/presentation/player_facing_status.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")

const DESIGN_SIZE := Vector2(1280, 720)
const COLUMN_WIDTH := 488
const CLASS_ID := "ranger"
const IDENTITY_TEXT := "Ranger · Wandering Archer"
const TITLE_TEXT := "MAKE IT BIG"
const PREMISE_TEXT: String = Hearth.LEGENDS[0]
const NEW_GAME_TEXT := "New Journey"
const CONTINUE_TEXT := "Continue Journey"
const KICKER_TEXT := "Beneath the Sacred Law"
const Hints := preload("res://src/presentation/keyboard_hints.gd")
const SHORTCUTS := [[["↑","↓"],"Select"],[["Enter"],"Confirm"],[["F1"],"Settings"]]
const KICKER_FONT_SIZE := 20
const BODY_FONT_SIZE := 22
const CONTROL_FONT_SIZE := 18
const ACTION_FONT_SIZE := 22
const TITLE_FONT_SIZE := 68
const COOL_GREY := Color("bdd0e0")
const COPPER := Color("ffda91")

var classic_art := false
var _replace: WarningDialog
var _premise: Label
var _warmth := 0
var _built := false
var _can_continue := false
var _status_message := ""
var _level := 0
var _backdrop: Control
var _identity: Label
var _new_game_button: Button
var _continue_button: Button
var _status_label: Label
var _actions: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Shell.create()
	_add_backdrop()
	_add_menu_column()
	_built = true
	_apply_presentation()


func present(can_continue: bool, status_message: String = "", level := 0, warmth := 0) -> void:
	_can_continue = can_continue
	_status_message = status_message
	_level = level
	_warmth = clampi(warmth,0,Hearth.LEGENDS.size()-1) if can_continue else 0
	if _built:
		_apply_presentation()


func _add_backdrop() -> void:
	var background := ColorRect.new()
	background.name = "SlateBackground"
	background.color = Color("071429")
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	background.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(background)
	if not classic_art:
		var scene := Vista.new()
		if scene.load_default_assets():
			_backdrop = scene
			_backdrop.name = "TitleVista"
			add_child(_backdrop)
			return
		scene.free()
	var village := Vintage.new()
	_backdrop = village
	_backdrop.name = "TitleBackdrop"
	add_child(_backdrop)
	village.load_default_assets()
	# The old plate has a bright campfire behind the menu.
	var veil := ColorRect.new()
	veil.color = Color("041025b8")
	veil.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	veil.offset_right = 540
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(veil)


func _add_menu_column() -> void:
	var column := Control.new()
	column.name = "TitleColumn"
	column.position = Vector2(34, 32)
	column.size = Vector2(COLUMN_WIDTH, 656)
	add_child(column)
	var crest := Trim.new(106)
	crest.name = "Northstar"
	crest.position = Vector2(54, 8)
	crest.size = Vector2(COLUMN_WIDTH - 108, 106)
	column.add_child(crest)
	var wordmark := _label(column, "Wordmark", TITLE_TEXT, TITLE_FONT_SIZE, Color.WHITE, 104, 94)
	wordmark.add_theme_font_override("font", Shell.ui_font())
	wordmark.add_theme_color_override("font_shadow_color", Color("1d0e11"))
	wordmark.add_theme_constant_override("shadow_offset_y", 3)
	var foil := ShaderMaterial.new()
	foil.shader = GILT
	wordmark.material = foil
	var kicker := _label(column, "Subtitle", KICKER_TEXT, KICKER_FONT_SIZE, COPPER, 191, 35)
	kicker.add_theme_font_override("font", Shell.ui_font())
	_premise = _label(column, "Premise", PREMISE_TEXT, BODY_FONT_SIZE, Shell.BONE, 250, 62)
	_premise.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_identity = _label(column, "RangerIdentity", IDENTITY_TEXT, CONTROL_FONT_SIZE, COOL_GREY, 319, 26)
	_actions = VBoxContainer.new()
	_actions.name = "JourneyActions"
	_actions.position = Vector2(46, 367)
	_actions.size = Vector2(COLUMN_WIDTH - 92, 1)
	_actions.add_theme_constant_override("separation", 3)
	column.add_child(_actions)
	_continue_button = _action("ContinueButton", CONTINUE_TEXT, _on_continue_pressed)
	_new_game_button = _action("NewGameButton", NEW_GAME_TEXT, _on_new_game_pressed)
	_action("TitleSettings", "Game Settings", settings_requested.emit)
	_action("TitleQuit", "Quit to Desktop", quit_requested.emit)
	_status_label = _label(column, "StatusLabel", "", CONTROL_FONT_SIZE, Color("ffb28b"), 590, 50)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var keys := Hints.new(SHORTCUTS,true)
	keys.name = "KeyboardHints"
	keys.position = Vector2(0,640)
	keys.size = Vector2(COLUMN_WIDTH,32)
	column.add_child(keys)


func _label(host: Control, key: String, value: String, pixels: int, ink: Color, y: int, h: int) -> Label:
	var label := UiKit.colored_label(value, pixels, ink)
	label.name = key
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(0, y)
	label.size = Vector2(COLUMN_WIDTH, h)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	host.add_child(label)
	return label


func _action(key: String, value: String, callback: Callable) -> Button:
	var button := UiKit.sized_button(value, key, ACTION_FONT_SIZE)
	button.custom_minimum_size.y = 48
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	_actions.add_child(button)
	_plain_action(button)
	return button


func _plain_action(button: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color.TRANSPARENT if state in ["normal", "disabled"] else Color("264b6499")
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", Color("d0dfec"))
	button.add_theme_color_override("font_hover_color", COPPER)


func _apply_presentation() -> void:
	_premise.text = Hearth.LEGENDS[_warmth]
	if _backdrop is Vista:
		_backdrop.warmth = _warmth
	_continue_button.disabled = not _can_continue
	_continue_button.visible = _can_continue
	_identity.text = "Ranger · Level %d" % _level if _can_continue and _level > 0 else IDENTITY_TEXT
	_status_label.text = Status.message(_status_message)
	_status_label.visible = not _status_message.is_empty()
	# Order, visibility, focus and emphasis all agree about the first action.
	var primary := _continue_button if _can_continue else _new_game_button
	var secondary := _new_game_button if _can_continue else _continue_button
	_plain_action(secondary)
	Shell.apply_primary_button(primary)
	primary.add_theme_color_override("font_color", Shell.BONE)
	primary.grab_focus()


func _on_new_game_pressed() -> void:
	if not _can_continue:
		new_game_requested.emit(CLASS_ID)
		return
	if _replace==null:
		_replace = WarningDialog.new()
		_replace.confirmed.connect(func(): new_game_requested.emit(CLASS_ID))
		_replace.canceled.connect(_continue_button.grab_focus)
		add_child(_replace)
	_replace.open_for(_identity.text)


func _on_continue_pressed() -> void:
	if _can_continue:
		continue_requested.emit()


func get_backdrop() -> Control:
	return _backdrop


func get_selected_class() -> String:
	return CLASS_ID
