extends Button
## Keeps background expeditions visible without putting a second toolbar
## on top of the street. Pack progress comes from the live patrol snapshot.
const Glyph := preload("res://src/presentation/hud_glyph.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const GOLD := Color("ffe2a2")
const JADE := Color("84f1dc")
var _fraction := -1.0


func _init() -> void:
	name = "FartherAlong"
	Glyph.clear_chrome(self)
	size_flags_vertical = SIZE_SHRINK_BEGIN
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(210,48)
	focus_mode = FOCUS_ALL
	expand_icon = true
	texture_filter = TEXTURE_FILTER_NEAREST
	add_theme_constant_override("icon_max_width",34)
	add_theme_constant_override("h_separation",6)
	add_theme_font_size_override("font_size",19)
	add_theme_font_override("font",Shell.data_font())
	add_theme_color_override("font_focus_color",Color("fff3d4"))
	add_theme_color_override("font_hover_color",Color("fff3d4"))
	add_theme_color_override("font_outline_color",Glyph.INK)
	add_theme_constant_override("outline_size",4)
	for event in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)
	hide()


func present(unlocked: bool, state: Dictionary, spire := false) -> void:
	visible = unlocked
	if not unlocked:
		return
	var running: bool = state.active
	var amount := clampf(float(state.packs)/maxi(state.total,1),0,1) if running else -1.0
	if amount != _fraction or icon == null:
		icon = Enamel.get_icon("proxy" if running else "star")
		add_theme_color_override("font_color", JADE if running else GOLD)
		_fraction = amount
		queue_redraw()
	text = tr("Auto  %d/%d  [P]") % [state.packs,state.total] if running else tr("Patrol & Spire  [P]" if spire else "Patrol & Trials  [P]")
	tooltip_text = tr(state.reason) if state.reason != "" else tr("Auto patrol" if running else (
		"Manage your patrol or enter the Silent Spire." if spire else "Send your proxy to hunt or take the Trials of Everlife."))
	accessibility_name = tr("Auto  ·  %d/%d packs  [P]") % [state.packs,state.total] if running else text


func _draw() -> void:
	var hot := has_focus() or is_hovered()
	var span := floorf(size.x)-8
	if _fraction >= 0:
		draw_rect(Rect2(4,44,span,4), Color("284655"))
		draw_rect(Rect2(4,44,roundf(span*_fraction),4),JADE)
	if hot:
		draw_rect(Rect2(4,0,span,2),GOLD)
		draw_rect(Rect2(4,46,span,2),GOLD)
		for x in [4,span]:
			draw_rect(Rect2(x,2,2,6),GOLD)
			draw_rect(Rect2(x,40,2,6),GOLD)
