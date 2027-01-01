extends Label
## The optional time goal never competes with dodge and distance cues.
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const DURATION := preload("res://src/content/early_campaign_registry.gd").SPEED_GOAL_SECONDS
const INK := Color("061123")
const GOLD := Color("ffdc91")
var _fill := 0


func _init() -> void:
	name = "OptionalClock"
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	position = Vector2(904,11)
	size = Vector2(136,32)
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size",18)
	add_theme_constant_override("outline_size",4)
	add_theme_color_override("font_outline_color",INK)
	hide()


func present(snapshot: Dictionary) -> void:
	visible = snapshot.has("speed_goal") and not snapshot.get("battle_over",false)
	if not visible:
		return
	var left := float(snapshot.speed_goal)
	var message := tr("Optional  ·  %d s") % ceili(left) if left>=0 else tr("Full loot on victory")
	if text!=message:
		text = message
		add_theme_color_override("font_color",GOLD if left>=0 else Color("a5edd9"))
	var fill := clampi(ceili(128*left/DURATION),0,128)
	if _fill!=fill:
		_fill = fill
		queue_redraw()


func _draw() -> void:
	draw_texture_rect(Icons.icon("T"),Rect2(-39,0,36,36),false)
	if _fill<=0:
		return
	draw_rect(Rect2(2,34,132,6),INK)
	draw_rect(Rect2(4,36,128,2),Color("505672"))
	draw_rect(Rect2(4,36,_fill,2),GOLD)
	draw_rect(Rect2(3+_fill,35,3,4),Color("fff5ce"))
