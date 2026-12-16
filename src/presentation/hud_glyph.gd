extends Button
## Borderless controls shared by the street and combat stage. The hit target is
## deliberately larger than the drawing. Tooltips and access names stay textual.
const Pixels := preload("res://src/presentation/hud_pixel_art.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const INK := Color("081321")
const IVORY := Color("fff0d2")
const AMBER := Color("ffce79")

var symbol: String
var active := false
var locked := false
var notified := false
var caption := ""


func _init(kind: String = "", id: String = "") -> void:
	symbol = kind
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	name = id
	custom_minimum_size = Vector2(48, 48)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clear_chrome(self)
	for event in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)


static func clear_chrome(button: Button) -> void:
	for state in ["normal", "pressed", "hover", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())


static func shade(parent: Control, depth: float) -> void:
	var wash := TextureRect.new()
	wash.name = "SkyShade"
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := GradientTexture2D.new()
	gradient.width = 1
	gradient.height = 128
	gradient.fill_to = Vector2.DOWN
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("050c18e8"), Color("050c1800")])
	wash.texture = gradient
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(wash)
	parent.move_child(wash, 0)
	wash.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	wash.offset_bottom = depth


func describe(label: String, detail := "", alert := false) -> void:
	caption = label
	accessibility_name = tr(label)
	tooltip_text = detail if detail != "" else label
	notified = alert
	queue_redraw()


func _draw() -> void:
	if symbol.is_empty():
		return
	var hover := is_hovered() or has_focus()
	var center := (size * 0.5).round()
	if hover or active:
		draw_circle(center, 20, Color("101923cb"), true, -1, true)
		draw_arc(center, 20, 0, TAU, 40, AMBER, 1.5, true)
	var icon := Pixels.texture(symbol)
	var extent := icon.get_size() * 2
	var color := Color("adc0ce") if locked else Color.WHITE
	if active or hover:
		color = Color(1.17, 1.15, 1.1)
		for side in [-1, 1]:
			var tip := center + Vector2(22 * side, 0)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-4,0), tip + Vector2(0,-4), tip + Vector2(4,0), tip + Vector2(0,4)]), AMBER)
	draw_texture_rect(icon, Rect2(center - extent / 2, extent), false, color)
	if locked:
		var latch := center + Vector2(15, -12)
		draw_circle(latch, 9, INK, true, -1, true)
		draw_arc(latch + Vector2.UP, 3, PI, TAU, 12, IVORY, 2, true)
		draw_rect(Rect2(latch - Vector2(5, 1), Vector2(10, 6)), IVORY)
	if notified:
		var badge := center + Vector2(15, -14)
		draw_circle(badge, 6, INK, true, -1, true)
		draw_circle(badge, 4, AMBER, true, -1, true)
	if hover and not caption.is_empty() and (not active or is_hovered()):
		var font := Shell.data_font()
		var label := tr(caption)
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var x := clampf(center.x - w / 2, 12 - position.x, get_parent_control().size.x - position.x - w - 12)
		var at := Vector2(x, size.y + 17 if position.y < 100 else -6)
		draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, INK)
		draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, IVORY)
