class_name ResultWidgets
extends RefCounted
## Layout tokens and small widget builders shared by the ResultScreen and its
## header/report and loot collaborators. Everything here is static and holds
## no state.

const ShellThemeScript = preload("res://src/presentation/shell_theme.gd")
const FacilityArtScript = preload("res://src/presentation/facility_art.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")

const BLOCK_SEPARATION := 16
const LANE_PADDING := Vector4(22, 18, 22, 18)
const PANEL_EDGE := Color("544332")
const GOLD := Color("e7bc82")

const TITLE_FONT_SIZE := 36
const SUBTITLE_FONT_SIZE := 18
const METRIC_LABEL_FONT_SIZE := 18
const METRIC_VALUE_FONT_SIZE := 24
const METRIC_COLUMNS := 3
const SECONDARY_FONT_SIZE := 18


static func heading(text_value: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", ShellThemeScript.BODY_FONT_SIZE)
	label.add_theme_color_override("font_color", ShellThemeScript.BONE)
	return label


static func rule() -> ColorRect:
	var rule_rect := ColorRect.new()
	rule_rect.name = "HeaderRule"
	rule_rect.color = ShellThemeScript.COPPER_DULL
	rule_rect.custom_minimum_size = Vector2(0.0, 1.0)
	rule_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule_rect


static func report_note(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	return label


static func surface(fill: Color, edge: Color, padding: Vector4) -> StyleBoxFlat:
	return UiKit.flat_style(fill, edge, 1, 4, padding)


static func frame(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var box := surface(fill, edge, Vector4(14, 10, 14, 10))
	box.set_border_width_all(width)
	return box


static func style_compare(button: Button) -> void:
	ShellThemeScript.apply_primary_button(button)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var metal := button.get_theme_stylebox(state)
		metal.content_margin_left = 42
		metal.content_margin_right = 42
	button.add_theme_color_override("font_color", Color("ffdfa5"))


static func section(text: String, symbol: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = Enamel.get_icon(symbol)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(32,32)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := heading(text)
	label.add_theme_font_override("font", ShellThemeScript.ui_font())
	label.add_theme_color_override("font_color", GOLD)
	label.add_theme_font_size_override("font_size", 21)
	row.add_child(label)
	return row


static func style_link(button: Button) -> void:
	var margin := Vector4(12, 6, 12, 6)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var active: bool = state == "hover" or state == "pressed"
		var style := UiKit.flat_style(Color("ffc88014") if active else Color.TRANSPARENT,
			GOLD if active else Color("a87d49a0"), 0, 0, margin)
		style.border_width_bottom = 0 if state == "disabled" else 1
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", Color("ebc891"))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func place_section(section: Control, top_anchor: float, bottom_anchor: float, top_offset: float, bottom_offset: float) -> void:
	section.set_anchor(SIDE_LEFT, 0.0)
	section.set_anchor(SIDE_RIGHT, 1.0)
	section.set_anchor(SIDE_TOP, top_anchor)
	section.set_anchor(SIDE_BOTTOM, bottom_anchor)
	section.offset_left = 0.0
	section.offset_right = 0.0
	section.offset_top = top_offset
	section.offset_bottom = bottom_offset


static func set_button_primary(button: Button, primary: bool) -> void:
	if primary:
		ShellThemeScript.apply_primary_button(button)
	else:
		for style_name in ["normal", "hover", "pressed", "disabled"]:
			button.remove_theme_stylebox_override(style_name)


## One published 32x32 cell. The default is the batch's single allowed display step
## (2x, so 64 pixels and no resampling); `native` keeps the cell at its own 32px
## size, which only the slot badge uses.
static func icon_node(texture: Texture2D, scaled: bool = true) -> TextureRect:
	var display_size := Vector2(FacilityArtScript.ICON_NATIVE_SIZE)
	if scaled:
		display_size *= FacilityArtScript.ICON_DISPLAY_SCALE
	return UiKit.icon_node(texture, display_size, scaled, TextureRect.STRETCH_SCALE)
