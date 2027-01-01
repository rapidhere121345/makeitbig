class_name SessionMenu
extends CanvasLayer
## Root-window menu. The host freezes only its current route; this layer never
## changes simulation speed, rewards, or the player's frozen contract mode.

signal opened
signal resumed
signal abandon_requested
signal quit_requested
signal display_requested(resolution: Vector2i, fullscreen: bool)
signal music_volume_changed(value: float)
signal effects_volume_changed(value: float)
signal language_requested(locale_code: String)
signal menu_scale_requested(value: float)
signal system_cursor_requested(use_system: bool)
signal render_quality_requested(value: String)

const UiKit := preload("res://src/presentation/ui_kit.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Locale = preload("res://src/localization/game_locale.gd")
const Shell = preload("res://src/presentation/shell_theme.gd")
const DisplayPolicyScript = preload("res://src/presentation/display_policy.gd")
const PixelStageScript = preload("res://src/presentation/pixel_stage.gd")

const RENDER_QUALITIES: Array[String] = ["balanced", "native", "fast"]
const MENU_SCALES: Array[float] = [1.0, 1.15, 1.25]

const INK_RAIL := Color("0c1520c8")
const Hints := preload("res://src/presentation/keyboard_hints.gd")
const INK_DANGER := Color("2b1416eb")
const INK_DANGER_HOVER := Color("3b1b1ef2")
const CANDLE_GOLD := Color("e6ba73")
const IVORY_BODY := Color("f0e6d2")
const IVORY_BRIGHT := Color("fff2d6")
const SLATE_SECONDARY := Color("a8bccd")
const SLATE_RULE := Color("5a738a7a")
const AMBER_DANGER := Color("e67867")

const KeyGuide := preload("res://src/presentation/session_controls.gd")
const Repose := preload("res://src/presentation/session_repose.gd")
const Designs := preload("res://src/presentation/art/enamel_icons.gd")


var _system_cursor: CheckButton
var _quality: OptionButton
var _language: OptionButton
var _menu_scale: OptionButton
var _preferred_scale := 1.0
var _scroll: ScrollContainer
var _root: Control
var _shade: ColorRect
var _panel: PanelContainer
var _launcher: Button
var _heading: Label
var _note: Label
var _resume: Button
var _abandon: Button
var _controls_jump: Button
var _quit: Button
var _cancel_quit: Button
var _quit_warning: Label
var _confirm_quit := false
var _resolution: OptionButton
var _fullscreen: CheckButton
var _display_hint: Label
var _options: Array[Vector2i] = DisplayPolicyScript.PRESETS.duplicate()
var _controls_section: KeyGuide
var _preferences: VBoxContainer
var _music: HSlider
var _music_label: Label
var _volume: HSlider
var _volume_label: Label
var _open := false
var _arena := false
var _in_world_controls := false
var _confirm_abandon := false
var _return_focus: WeakRef


func _ready() -> void:
	layer = 90
	_root = Control.new()
	_root.name = "SessionMenuRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Shell.create()
	add_child(_root)

	_launcher = Button.new()
	_launcher.name = "SessionMenuButton"
	_launcher.pressed.connect(open_menu)
	_root.add_child(_launcher)

	_shade = ColorRect.new()
	_shade.name = "SessionMenuShade"
	_shade.color = Color(0.02, 0.035, 0.055, 0.80)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	_root.add_child(_shade)

	_panel = Frame.folio(false)
	_panel.name = "SessionMenuPanel"
	_panel.visible = false
	_panel.minimum_size_changed.connect(_fit_if_open,CONNECT_DEFERRED)
	_root.add_child(_panel)

	var margin := MarginContainer.new()
	margin.name = "SessionMenuMargins"
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_panel.add_child(margin)

	var outer := VBoxContainer.new()
	outer.name = "SessionOuterColumn"
	outer.add_theme_constant_override("separation", 10)
	margin.add_child(outer)

	var columns := HBoxContainer.new()
	columns.name = "SessionColumns"
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 20)
	outer.add_child(columns)

	_build_left_column(columns)
	_build_right_column(columns)
	_build_quit_footer(outer)

	get_viewport().size_changed.connect(_fit)
	set_route("title")
	_fit()
	_fit.call_deferred()


func _build_left_column(parent: Node) -> void:
	var rail := PanelContainer.new()
	rail.name = "SessionLeftRail"
	rail.custom_minimum_size.x = 344
	rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail.add_theme_stylebox_override("panel", _rail_style())
	parent.add_child(rail)

	var left := VBoxContainer.new()
	left.name = "SessionLeftColumn"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	rail.add_child(left)

	_heading = _label("", 28, IVORY_BRIGHT)
	_heading.name = "SessionHeading"
	_heading.theme_type_variation = "DisplayLabel"
	_heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	left.add_child(_heading)

	_note = _label("", 18, SLATE_SECONDARY)
	_note.name = "SessionNote"
	_note.custom_minimum_size.x = 292
	left.add_child(_note)

	left.add_child(_rule())

	_resume = _button("Resume", "ResumeButton", left)
	_resume.custom_minimum_size.y = 44
	Shell.apply_primary_button(_resume)
	_resume.add_theme_color_override("font_color", IVORY_BRIGHT)
	_resume.pressed.connect(close_menu)

	_abandon = _button("Abandon Contract", "AbandonButton", left)
	_abandon.autowrap_mode = TextServer.AUTOWRAP_OFF
	_abandon.pressed.connect(_request_abandon)

	_controls_jump = _button("Controls", "ControlsJumpButton", left)
	_controls_jump.pressed.connect(_toggle_reference)

	left.add_child(Repose.new())

	_build_audio_section(left)


func _build_right_column(parent: Node) -> void:
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.name = "SettingsScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	parent.add_child(scroll)

	var pad := MarginContainer.new()
	pad.name = "SettingsScrollPadding"
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_bottom", 8)
	scroll.add_child(pad)

	var column := VBoxContainer.new()
	column.name = "SettingsColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 18)
	pad.add_child(column)

	_preferences = VBoxContainer.new()
	_preferences.name = "SettingsPage"
	_preferences.add_theme_constant_override("separation",16)
	column.add_child(_preferences)
	_build_interface_section(_preferences)
	_build_display_section(_preferences)
	_controls_section = KeyGuide.new()
	_controls_section.hide()
	column.add_child(_controls_section)


func _build_interface_section(parent: Node) -> void:
	var section := _section_box(parent, "InterfaceSection", "Interface")

	var language_row := _setting_row(section, "Language")
	_language = UiKit.picker()
	_language.name = "LanguageChoice"
	_language.custom_minimum_size = Vector2(204, 40)
	_language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for code: String in Locale.SUPPORTED:
		_language.add_item(Locale.language_name(code))
	_language.item_selected.connect(func(index: int): language_requested.emit(Locale.SUPPORTED[index]))
	language_row.add_child(_language)

	var scale_row := _setting_row(section, "Menu Scale")
	_menu_scale = UiKit.picker()
	_menu_scale.name = "MenuScale"
	_menu_scale.custom_minimum_size = Vector2(204, 40)
	for caption: String in ["Standard · 100%", "Comfortable · 115%", "Large · 125%"]:
		_menu_scale.add_item(caption)
	_menu_scale.item_selected.connect(func(index: int): menu_scale_requested.emit(MENU_SCALES[index]))
	scale_row.add_child(_menu_scale)


func _build_display_section(parent: Node) -> void:
	var section := _section_box(parent, "DisplaySection", "Display")

	var display := HBoxContainer.new()
	display.add_theme_constant_override("separation", 12)
	section.add_child(display)
	_resolution = UiKit.picker()
	_resolution.name = "WindowResolution"
	_resolution.tooltip_text = "Window resolution"
	_resolution.custom_minimum_size.y = 40
	_resolution.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resolution.item_selected.connect(func(_index: int): _refresh_hint())
	display.add_child(_resolution)
	_fullscreen = CheckButton.new()
	_fullscreen.name = "FullscreenToggle"
	_fullscreen.text = "Fullscreen"
	_fullscreen.toggled.connect(func(_on: bool): _refresh_hint())
	display.add_child(_fullscreen)

	_display_hint = _label("", 18, SLATE_SECONDARY)
	_display_hint.name = "DisplayHint"
	section.add_child(_display_hint)
	_rebuild_options(Vector2i.ZERO)

	var quality_row := _setting_row(section, "Game Rendering")
	_quality = UiKit.picker()
	_quality.name = "RenderQuality"
	_quality.custom_minimum_size = Vector2(204, 40)
	for caption: String in ["Balanced", "Native Resolution", "Performance"]:
		_quality.add_item(caption)
	_quality.item_selected.connect(func(index: int): render_quality_requested.emit(RENDER_QUALITIES[index]))
	quality_row.add_child(_quality)

	section.add_child(_label(
		"Balanced helps at 4K. Native keeps fine details. Menus stay sharp in all modes.",
		18,
		SLATE_SECONDARY
	))

	var apply_row := HBoxContainer.new()
	section.add_child(apply_row)
	var apply_spacer := Control.new()
	apply_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_row.add_child(apply_spacer)
	var apply := _button("Apply Display Settings", "ApplyDisplay", apply_row)
	apply.custom_minimum_size = Vector2(224, 42)
	apply.pressed.connect(func(): display_requested.emit(selected_resolution(), _fullscreen.button_pressed))


func _build_audio_section(parent: Node) -> void:
	var section := _section_box(parent, "AudioSection", "Audio")

	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 14)
	section.add_child(volume_row)
	_volume_label = _label("Sound 45%", 20, IVORY_BODY)
	_volume_label.custom_minimum_size.x = 110
	_volume_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	volume_row.add_child(_volume_label)
	_volume = HSlider.new()
	_volume.name = "EffectsVolume"
	_volume.min_value = 0
	_volume.max_value = 100
	_volume.step = 1
	_volume.value = 45
	_volume.custom_minimum_size = Vector2(143, 32)
	_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume.value_changed.connect(func(value: float):
		_volume_label.text = "Sound %d%%" % int(value)
		effects_volume_changed.emit(value / 100.0))
	volume_row.add_child(_volume)

	var music_row := HBoxContainer.new()
	music_row.add_theme_constant_override("separation", 14)
	section.add_child(music_row)
	_music_label = _label("Music 30%", 20, IVORY_BODY)
	_music_label.custom_minimum_size.x = 110
	_music_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	music_row.add_child(_music_label)
	_music = HSlider.new()
	_music.name = "MusicVolume"
	_music.max_value = 100
	_music.step = 1
	_music.value = 30
	_music.custom_minimum_size = Vector2(143, 32)
	_music.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music.value_changed.connect(func(value: float):
		_music_label.text = "Music %d%%" % int(value)
		music_volume_changed.emit(value / 100.0))
	music_row.add_child(_music)


func set_controls_context(info: Dictionary) -> void:
	_controls_section.show_for(_in_world_controls,info)


func _build_quit_footer(parent: Node) -> void:
	var footer := VBoxContainer.new()
	footer.name = "QuitFooter"
	footer.add_theme_constant_override("separation", 8)
	parent.add_child(footer)

	footer.add_child(_rule())

	_quit_warning = _label("Quitting will lose the active contract. Saved progress remains.", 18, AMBER_DANGER)
	# This short pinned warning must not calculate a wrapped minimum height at
	# zero width when it first becomes visible.
	_quit_warning.autowrap_mode = TextServer.AUTOWRAP_OFF
	_quit_warning.name = "QuitWarning"
	_quit_warning.visible = false
	footer.add_child(_quit_warning)

	var row := HBoxContainer.new()
	row.name = "QuitActionRow"
	row.add_theme_constant_override("separation", 12)
	footer.add_child(row)

	var keys := Hints.new([[["Esc","F1"],"Close"],[["F11"],"Fullscreen"]])
	keys.name = "SessionShortcutHint"
	row.add_child(keys)

	_cancel_quit = _button("Cancel Quit", "CancelQuitButton", row)
	_cancel_quit.custom_minimum_size = Vector2(156, 42)
	_cancel_quit.visible = false
	_cancel_quit.pressed.connect(_cancel_quit_request)

	_quit = _button("Quit to Desktop", "QuitButton", row)
	_quit.custom_minimum_size = Vector2(236, 42)
	_quit.pressed.connect(_request_quit)


func _toggle_reference() -> void:
	_cancel_abandon()
	if _confirm_quit:
		_cancel_quit_request()
		_controls_jump.grab_focus()
	_show_reference(not _controls_section.visible)


func _show_reference(on: bool) -> void:
	_preferences.visible = not on
	_controls_section.visible = on
	_controls_jump.text = "Settings" if on else "Controls"
	_scroll.scroll_vertical = 0


func _section_box(parent: Node, node_name: String, title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = node_name
	box.add_theme_constant_override("separation", 10)
	parent.add_child(box)
	box.add_child(_section_breadcrumb(title))
	box.add_child(_rule())
	return box


func _section_breadcrumb(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	var mark := TextureRect.new()
	mark.texture = Designs.get_icon({"Interface":"settings","Display":"light","Audio":"news"}[title])
	mark.custom_minimum_size = Vector2(32,32)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	var heading := _label(title, 20, CANDLE_GOLD)
	heading.theme_type_variation = "DisplayLabel"
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(heading)
	if title=="Interface":
		_system_cursor = CheckButton.new()
		_system_cursor.name = "SystemCursor"
		_system_cursor.text = "System cursor"
		_system_cursor.add_theme_font_size_override("font_size",18)
		_system_cursor.toggled.connect(system_cursor_requested.emit)
		row.add_child(_system_cursor)
	return row


func _setting_row(parent: Node, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var caption := _label(title, 20, IVORY_BODY)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(caption)
	return row


func _label(text: String, font_size: int, color: Color = IVORY_BODY) -> Label:
	var node := Label.new()
	node.text = text
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	return node


func _button(text: String, node_name: String, parent: Node) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size.y = 42
	button.focus_mode = Control.FOCUS_ALL
	parent.add_child(button)
	return button


func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = SLATE_RULE
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _rail_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = INK_RAIL
	box.border_color = SLATE_RULE
	box.set_border_width_all(0)
	box.border_width_right = 1
	box.content_margin_left = 14
	box.content_margin_right = 16
	box.content_margin_top = 12
	box.content_margin_bottom = 10
	return box


func _danger_style(fill: Color, left_width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = AMBER_DANGER
	box.set_border_width_all(1)
	box.border_width_left = left_width
	box.set_corner_radius_all(2)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _style_caution_button(button: Button, armed: bool) -> void:
	if button == null:
		return
	if armed:
		button.add_theme_stylebox_override("normal", _danger_style(INK_DANGER, 4))
		button.add_theme_stylebox_override("hover", _danger_style(INK_DANGER_HOVER, 4))
		button.add_theme_stylebox_override("pressed", _danger_style(INK_DANGER_HOVER, 4))
		button.add_theme_color_override("font_color", IVORY_BRIGHT)
	else:
		for key in ["normal", "hover", "pressed"]:
			button.remove_theme_stylebox_override(key)
		button.remove_theme_color_override("font_color")


func set_route(route: String, in_world_controls := false) -> void:
	_in_world_controls = in_world_controls
	set_controls_context({})
	_show_reference(false)
	_arena = route == "arena"
	# Title now carries dedicated settings and quit controls; keep F1 active everywhere.
	_launcher.visible = not in_world_controls and route in ["base", "arena"]
	_launcher.text = "Pause Esc" if _arena else "Settings F1"
	if _arena:
		preload("res://src/presentation/arena_hud/hud_style.gd").utility_button(_launcher)
	else:
		_launcher.remove_theme_font_override("font")
		for key in ["normal", "hover", "pressed"]:
			_launcher.remove_theme_stylebox_override(key)
		for key in ["font_color", "font_hover_color"]:
			_launcher.remove_theme_color_override(key)
	_heading.text = "Combat Paused" if _arena else "Game Settings"
	_resume.text = "Return" if route == "title" else "Resume"
	_note.text = "Abandoning this hunt forfeits its rewards." if _arena else "Language and menu size save as you change them."
	_abandon.visible = _arena
	_fit()


func sync_cursor(use_system: bool) -> void:
	_system_cursor.set_pressed_no_signal(use_system)


func sync_accessibility(locale_code: String, menu_scale: float, quality: String = "balanced") -> void:
	_quality.select(maxi(0, RENDER_QUALITIES.find(quality)))
	_language.select(Locale.SUPPORTED.find(Locale.normalize(locale_code)))
	_preferred_scale = menu_scale
	var index := MENU_SCALES.find(menu_scale)
	_menu_scale.select(index if index >= 0 else 0)
	_fit()
	_fit.call_deferred()


func sync_settings(resolution: Vector2i, fullscreen: bool, volume: float, music := 0.30) -> void:
	if resolution not in _options:
		_options = DisplayPolicyScript.with_entry(_options, resolution)
	_rebuild_options(resolution)
	_fullscreen.set_pressed_no_signal(fullscreen)
	_music.set_value_no_signal(clampf(music, 0, 1) * 100)
	_music_label.text = "Music %d%%" % int(_music.value)
	_volume.set_value_no_signal(clampf(volume, 0, 1) * 100)
	_volume_label.text = "Sound %d%%" % int(_volume.value)
	_refresh_hint()


## Replaces the offered window sizes; the current one is kept selected and listed.
func set_resolution_options(options: Array[Vector2i], current: Vector2i) -> void:
	_options = DisplayPolicyScript.with_entry(options, current)
	_rebuild_options(current)


func selected_resolution() -> Vector2i:
	return _options[clampi(_resolution.selected, 0, _options.size() - 1)]


func _rebuild_options(select: Vector2i) -> void:
	var keep := select if select != Vector2i.ZERO else (selected_resolution() if _resolution.item_count > 0 else DisplayPolicyScript.DEFAULT_WINDOW)
	_resolution.clear()
	for value in _options:
		_resolution.add_item("%d × %d" % [value.x, value.y])
	var index := _options.find(keep)
	_resolution.select(index if index >= 0 else 0)
	_refresh_hint()


func _refresh_hint() -> void:
	if _display_hint != null and _fullscreen != null and _resolution.item_count > 0:
		_display_hint.text = DisplayPolicyScript.hint(selected_resolution(), _fullscreen.button_pressed)
		_display_hint.visible = not _display_hint.text.is_empty()


func open_menu() -> void:
	if _open:
		return
	var focus := get_viewport().gui_get_focus_owner()
	_return_focus = weakref(focus) if focus != null else null
	_cancel_abandon()
	_cancel_quit_request()
	_open = true
	_show_reference(false)
	_shade.show()
	_panel.show()
	_fit()
	opened.emit()
	_resume.grab_focus()
	_fit.call_deferred()


func close_menu() -> void:
	if not _open:
		return
	_open = false
	_shade.hide()
	_panel.hide()
	resumed.emit()
	var focus = _return_focus.get_ref() if _return_focus != null else null
	if is_instance_valid(focus) and focus is Control and focus.is_visible_in_tree():
		focus.grab_focus()
	_return_focus = null


func is_open() -> bool:
	return _open


func _request_quit() -> void:
	_cancel_abandon()
	if _arena and not _confirm_quit:
		_confirm_quit = true
		_quit_warning.show()
		_cancel_quit.show()
		_quit.text = "Confirm Quit to Desktop"
		_style_caution_button(_quit, true)
		_fit.call_deferred()
		_cancel_quit.grab_focus()
		return
	quit_requested.emit()


func _cancel_quit_request() -> void:
	_confirm_quit = false
	_quit_warning.hide()
	_cancel_quit.hide()
	_quit.text = "Quit to Desktop"
	_style_caution_button(_quit, false)
	if _open:
		_quit.grab_focus()
	_fit()


func _cancel_abandon() -> void:
	_confirm_abandon = false
	_abandon.text = "Abandon Contract"
	_style_caution_button(_abandon,false)


func _request_abandon() -> void:
	if _confirm_quit:
		_cancel_quit_request()
		_abandon.grab_focus()
	if not _confirm_abandon:
		_confirm_abandon = true
		_abandon.text = "Confirm Abandon · Forfeit Rewards"
		_style_caution_button(_abandon, true)
		return
	close_menu()
	abandon_requested.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1 or (event.keycode == KEY_ESCAPE and (_open or _arena)):
			if _open: close_menu()
			else: open_menu()
			get_viewport().set_input_as_handled()
		elif _open and _controls_section.visible and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
			var direction := -1 if event.keycode==KEY_PAGEUP else 1
			_scroll.scroll_vertical += direction*roundi(_scroll.size.y*.8)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F11:
			_fullscreen.set_pressed_no_signal(not _fullscreen.button_pressed)
			display_requested.emit(selected_resolution(), _fullscreen.button_pressed)
			get_viewport().set_input_as_handled()


# A route change can show a previously hidden label with no assigned
# width. Refit once the containers report their true minimum after layout.
func _fit_if_open() -> void:
	if _open:
		_fit()


func _fit() -> void:
	if _panel == null or not is_inside_tree() or get_viewport() == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var ui_scale := maxf(0.75, minf(viewport_size.x / 1600.0, viewport_size.y / 900.0)) * _preferred_scale
	# A scrollable right column keeps every setting reachable on compact screens
	# (including 1024x576 at 1.25 scale) while keeping actions and quit pinned.
	var inner := viewport_size - Vector2(32, 32)
	var panel_scale := minf(maxf(1.0, ui_scale), minf(inner.x / 1008.0, inner.y / 632.0))
	panel_scale = maxf(panel_scale, 0.1)
	var available := inner / panel_scale
	_panel.scale = Vector2.ONE * panel_scale
	_panel.size = Vector2(minf(1120.0, available.x), minf(710.0, available.y))
	_panel.position = ((viewport_size - _panel.size * panel_scale) * 0.5).floor()
	_launcher.size = Vector2(144, 42)
	if _arena:
		# This root-window control follows the same physical stage as the HUD.
		# Side/top borders must remain empty, and the pause cue scales with the HUD.
		var layout: Dictionary = PixelStageScript.layout_for_window(Vector2i(viewport_size))
		ui_scale = float(layout.ui_scale)
		_launcher.scale = Vector2.ONE * ui_scale
		_launcher.position = Vector2(layout.origin) + Vector2(12.0 * ui_scale,
			float(layout.stage_size.y) - (_launcher.size.y + 8.0) * ui_scale)
	else:
		_launcher.scale = Vector2.ONE * ui_scale
		_launcher.position = Vector2(viewport_size.x - (_launcher.size.x + 12) * ui_scale, 14 * ui_scale)
