class_name ArenaHudStyle
extends RefCounted
## Palette, panel/progress/button styles and the label and card factories of
## the combat HUD, extracted from ArenaHud. The static functions are pure style
## builders; the instance methods create nodes that take the HUD's combat font
## from the host control (`ui_font`) and parent cards on it.

const ArtSets := preload("res://src/presentation/art/art_sets.gd")
const PaletteScript = preload("res://src/presentation/combat_palette.gd")
const SharedPalette := preload("res://src/presentation/palette.gd")

const COLOR_INK: Color = PaletteScript.INK
const COLOR_DEEP_BLUE: Color = PaletteScript.SLATE_0
const COLOR_GROUND: Color = PaletteScript.SLATE_1
const COLOR_NEUTRAL: Color = PaletteScript.SLATE_3
const COLOR_BONE: Color = PaletteScript.BONE
const COLOR_AMBER: Color = PaletteScript.COPPER
const COLOR_BLOOD: Color = PaletteScript.DANGER
const COLOR_WARNING: Color = PaletteScript.DANGER_BRIGHT
const COLOR_PROXY: Color = PaletteScript.COLD
## Combat HUD text uses the bundled sans face used for numbers and controls. The
## serif face remains appropriate for story and town copy, but its high contrast
## strokes become visually uneven at the compact 18-20px combat scale.
const HUD_TEXT_OUTLINE: Color = Color("10161c")
const HUD_TEXT_OUTLINE_SIZE := 1

var _host: Control


func _init(host: Control) -> void:
	_host = host


static func panel_style(vertical_margin: float = 9.0, opacity: float = 0.92) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Color("101b23"), opacity)
	style.border_color = SharedPalette.BRONZE_EDGE
	style.set_border_width_all(0)
	style.set_corner_radius_all(0)
	style.shadow_color = Color(0.01,0.02,0.025,0.5)
	style.shadow_size = 3
	style.border_width_bottom = 2
	style.shadow_offset = Vector2(0,2)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = vertical_margin
	style.content_margin_bottom = vertical_margin
	return style


static func transparent_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	return style


## Readability gradients taper into the playfield. The portrait and meter
## ornament are passive so their hit areas stay with the HUD controls.
class Banner extends Control:
	var portrait: Texture2D
	var wash := GradientTexture2D.new()

	var compact: bool

	func _init(hero: bool, side_view := false) -> void:
		compact = side_view
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ramp := Gradient.new()
		var ink := Color("071117ee")
		var edge := Color("07111700")
		if hero:
			if compact:
				texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				portrait = preload(ArtSets.NORTHSTAR_V01+"/medal.png")
			else:
				portrait = load(ArtSets.UI_HUD_V01 + "/ranger_hood.png")
			ramp.offsets = PackedFloat32Array([0.0, 0.82, 1.0])
			ramp.colors = PackedColorArray([ink, Color("071117dc"), edge])
		else:
			ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
			ramp.colors = PackedColorArray([edge, ink, ink, edge])
		wash.gradient = ramp
		wash.width = 256
		wash.height = 1

	func _draw() -> void:
		if portrait == null:
			draw_texture_rect(wash, Rect2(-32, 0, size.x + 64, 72), false)
			return
		if compact:
			draw_texture(portrait,Vector2(-3,-3))
			return
		else:
			draw_texture_rect(wash, Rect2(34, 2, size.x - 8, 72), false)
		var center := Vector2(38, 38)
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 48:
			var radial := Vector2.from_angle(TAU * i / 48.0)
			points.append(center + radial * 32.0)
			uvs.append(Vector2(0.5, 0.5) + radial * 0.5)
		draw_circle(center, 38.0, Color("070f15ed"), true, -1, true)
		draw_arc(center, 35, 0, TAU, 64, Color("e4bd77"), 1.5, true)
		draw_colored_polygon(points, Color.WHITE, uvs, portrait)
		draw_arc(center, 37, PI * 0.65, PI * 1.35, 28, Color("fff2c2"), 2, true)


class ModeLock extends Control:
	func _draw() -> void:
		var accent := Color("ead4a8")
		draw_arc(Vector2(8, 7), 4, PI, TAU, 16, accent, 1.8, true)
		draw_rect(Rect2(2, 7, 12, 9), accent)
		draw_circle(Vector2(8, 11), 1.6, Color("14202b"))


class Divisions extends Control:
	var divisions := 4

	func _draw() -> void:
		for i in range(1, divisions):
			var x := roundf(size.x * i / divisions)
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color("0c121992"), 2)
		draw_line(Vector2(2, 1), Vector2(size.x - 2, 1), Color("ffffff55"), 1)


static func meter_ticks(bar: ProgressBar, count: int) -> void:
	var ticks := Divisions.new()
	ticks.divisions = count
	ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(ticks)
	ticks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func plate(ink: Color, edge: Color, radius: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = ink
	style.border_color = edge
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1)
	style.set_content_margin_all(0)
	return style


static func style_progress(bar: ProgressBar, fill_color: Color) -> void:
	var bed := plate(Color("0b1018"), Color("02070c"), 3)
	bed.set_expand_margin_all(2)
	bed.shadow_color = Color("00000099")
	bed.shadow_size = 3
	var fill := plate(fill_color, fill_color, 2)
	fill.set_border_width_all(0)
	bar.add_theme_stylebox_override("background", bed)
	bar.add_theme_stylebox_override("fill", fill)


static func utility_button(button: Button) -> void:
	button.add_theme_font_override("font", preload("res://src/presentation/shell_theme.gd").data_font())
	button.add_theme_color_override("font_color", Color("f0ebdd"))
	button.add_theme_color_override("font_hover_color", Color("ffdf9d"))
	button.add_theme_stylebox_override("normal", plate(Color("0a131eeb"), Color("9baebe70")))
	button.add_theme_stylebox_override("hover", plate(Color("1c2c37"), Color("e3c58e")))
	button.add_theme_stylebox_override("pressed", plate(Color("1a2229"), Color("ffe4ae")))


static func style_action_button(button: Button, _disabled: bool, tone: String) -> void:
	if button.get_meta("tone", "") == tone:
		return
	button.set_meta("tone", tone)
	var accent := Color("edcd91")
	match tone:
		"active": accent = Color("fff5c0")
		"locked": accent = Color("78bddd")
		"cooldown": accent = Color("78a3bc")
		"unequipped", "ended": accent = Color("495461")
		"blocked": accent = Color("89919e")
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var bright: bool = state_name in ["pressed", "hover", "focus"]
		var rim := Color("ffefbf") if bright else accent
		var style := plate(Color("0b1119f5"), rim, 7)
		# The click target includes the caption. The frame hugs the art.
		style.expand_margin_left = -16
		style.expand_margin_right = -16
		style.expand_margin_bottom = -32
		style.shadow_size = 7 if bright or tone == "active" else 4
		style.shadow_color = Color(rim, 0.55) if bright or tone == "active" else Color("000000ce")
		style.set_border_width_all(2 if bright else 1)
		button.add_theme_stylebox_override(state_name, style)


## Remove any previous rect before the ScrollContainer's VBox owns row layout.
static func summary_row(label: Label) -> Label:
	label.anchor_left = 0.0
	label.anchor_right = 0.0
	label.anchor_top = 0.0
	label.anchor_bottom = 0.0
	label.offset_left = 0.0
	label.offset_right = 0.0
	label.offset_top = 0.0
	label.offset_bottom = 0.0
	# Container width, not an unwrapped string's intrinsic minimum, owns the row.
	label.custom_minimum_size.x = 0.0
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	return label


static func place(parent: Control, control: Control, rect: Rect2, interactive: bool = false) -> void:
	control.anchor_left = 0.0
	control.anchor_right = 0.0
	control.anchor_top = 0.0
	control.anchor_bottom = 0.0
	# Explicit offsets on all four sides, because a container child that is re-parented
	# into the summary VBox must carry no stale minimum from its old strip rect.
	control.offset_left = rect.position.x
	control.offset_right = rect.position.x + rect.size.x
	control.offset_top = rect.position.y
	control.offset_bottom = rect.position.y + rect.size.y
	control.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	parent.add_child(control)


## Plain holder Control inside a panel: it carries no minimum size, so the panel
## height is exactly what the anchors/offsets say and never grows with content.
static func layout(node_name: String, panel: PanelContainer) -> Control:
	var holder := Control.new()
	holder.name = node_name
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(holder)
	return holder


## Measured fit: step the heading font down until the authored text fits its
## allotted width, so names never clip into unreadable fragments. 14px is the
## floor; clip_text stays as the last resort below that.
static func fit_heading(label: Label) -> void:
	var font := label.get_theme_font("font")
	var width := label.size.x
	var size := 18
	while size > 14 and font.get_string_size(label.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 2
	label.add_theme_font_size_override("font_size", size)


func card(node_name: String, top_left: Vector2, bottom_right: Vector2, anchor_x: float = 0.0, anchor_y: float = 0.0, anchor_x_end: float = -1.0, anchor_y_end: float = -1.0, vertical_margin: float = 9.0, opacity: float = 0.92) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = node_name
	card.anchor_left = anchor_x
	card.anchor_right = anchor_x if anchor_x_end < 0.0 else anchor_x_end
	card.anchor_top = anchor_y
	card.anchor_bottom = anchor_y if anchor_y_end < 0.0 else anchor_y_end
	card.offset_left = top_left.x
	card.offset_top = top_left.y
	card.offset_right = bottom_right.x
	card.offset_bottom = bottom_right.y
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", panel_style(vertical_margin, opacity))
	_host.add_child(card)
	return card


func panel_in(node_name: String, parent: Control, rect: Rect2, vertical_margin: float, opacity: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", panel_style(vertical_margin, opacity))
	parent.add_child(panel)
	return panel


func heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	apply_text_style(label, COLOR_BONE)
	return label


func muted_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	apply_text_style(label, COLOR_NEUTRAL)
	return label


func named_label(node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	apply_text_style(label, COLOR_BONE)
	return label


func apply_text_style(label: Label, color: Color) -> void:
	## Keep fill, outline and face together so later labels cannot accidentally
	## inherit the serif shell font or a soft shadow that muddies small CJK glyphs.
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", HUD_TEXT_OUTLINE)
	label.add_theme_constant_override("outline_size", HUD_TEXT_OUTLINE_SIZE)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)
	if _host.ui_font != null:
		label.add_theme_font_override("font", _host.ui_font)
