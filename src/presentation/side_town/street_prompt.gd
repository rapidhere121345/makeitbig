extends Button
## A single die-cut key helps distinguish "walk there" from "use it".
## Draw the key at the text baseline and leave the action as native type.
const Shell := preload("res://src/presentation/shell_theme.gd")
const INK := Color("070e1b")
const GOLD := Color("ffd78b")
const KEY_SIZE := 18
const TYPE_SIZE := 22
const GAP := 10
var _description := ""
var _key := ""
var _width := 0
var _well := StyleBoxEmpty.new()


func _init() -> void:
	name = "TownProximityPrompt"
	focus_mode = Control.FOCUS_NONE
	for state in ["normal", "disabled", "hover", "pressed", "hover_pressed", "focus"]:
		add_theme_stylebox_override(state, _well)
	add_theme_font_override("font",Shell.data_font())
	add_theme_font_size_override("font_size",TYPE_SIZE)
	add_theme_color_override("font_color",Color("ffebc1"))
	add_theme_color_override("font_hover_color",Color("fff9df"))
	add_theme_color_override("font_disabled_color",Shell.NEUTRAL)
	add_theme_color_override("font_outline_color",INK)
	add_theme_constant_override("outline_size",5)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func show_action(description: String, clickable: bool) -> void:
	# The accessibility getter can already reflect the new locale even
	# when the visible caption still holds the previous language.
	if description == _description and disabled == (not clickable) and visible == (description != ""):
		return
	_description = description
	visible = description != ""
	disabled = not clickable
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
	accessibility_name = description
	var parts := description.split(" · ",true,1)
	_key = parts[0] if clickable and parts.size() == 2 else ""
	_width = 0
	if not _key.is_empty():
		_width = maxi(34,ceili(Shell.data_font().get_string_size(_key,HORIZONTAL_ALIGNMENT_LEFT,-1,KEY_SIZE).x)+18)
	_well.content_margin_left = _width+GAP if _width > 0 else 0
	_well.content_margin_right = 0
	text = parts[1] if _width > 0 else description
	queue_redraw()


func _draw() -> void:
	if text.is_empty():
		return
	var font := Shell.data_font()
	var caption := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,TYPE_SIZE).x
	var span := ceilf(caption+_well.content_margin_left)
	var p := (size*0.5).round()
	var hot := is_hovered() and not disabled
	var edge := GOLD if hot else Color("be8c53")
	var left := roundf(p.x-span*0.5)
	for side in [-1,1]:
		var a := p+Vector2(side*(ceilf(span*0.5)+16),0)
		var b := a+Vector2(side*54,0)
		draw_polygon(PackedVector2Array([a-Vector2.UP,b-Vector2.UP,b+Vector2.UP,a+Vector2.UP]),
			PackedColorArray([edge, Color(edge,0), Color(edge,0),edge]))
		for i in 3:
			draw_rect(Rect2(a+Vector2(side*2*i-1,i-3),Vector2(2,6-2*i)),edge)
	if _key.is_empty():
		return
	var key := Rect2(left, p.y-16, _width, 32)
	draw_rect(key.grow(2),INK)
	draw_rect(key,Color("78412b"))
	key.size.y -= 3
	draw_rect(key,edge)
	draw_rect(key.grow(-1), Color("28495a") if hot else Color("102233"))
	draw_rect(Rect2(key.position+Vector2(3,1),Vector2(key.size.x-6,2)),Color("506b7a"))
	var baseline := p.y-1+floorf((font.get_ascent(KEY_SIZE)-font.get_descent(KEY_SIZE))*0.5)
	draw_string(font,Vector2(left,baseline),_key,HORIZONTAL_ALIGNMENT_CENTER,_width,KEY_SIZE,Color("fff4c9"))
