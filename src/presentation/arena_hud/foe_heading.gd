extends Control
## Share the road heading with the enemy under inspection. The small crest
## is the same one carried by its life bar, including in a crowded pack.
const Crests := preload("res://src/presentation/art/road_crests.gd")
const ACTIONS := preload("res://src/presentation/player_facing_status.gd").ATTACK_NAMES
var _kind := ""


func _init() -> void:
	name = "EnemyCrest"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(24,24)
	hide()


func _draw() -> void:
	Crests.draw(self,_kind,size*0.5)


func present(reading: Dictionary, heading: Label, cue: Label) -> void:
	visible = heading.visible and not reading.is_empty()
	if not visible:
		return
	var title := tr(reading.title)
	if reading.elite:
		title = tr("Elite %s")%title
	heading.text = "%s   ·   %d / %d" % [title,ceili(reading.hp),ceili(reading.total)]
	heading.tooltip_text = heading.text
	var font := heading.get_theme_font("font")
	var width := font.get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,heading.get_theme_font_size("font_size")).x
	position = Vector2(roundf((heading.size.x-width)*0.5)-29,1)
	if _kind!=reading.kind:
		_kind = reading.kind
		queue_redraw()
	# Never hide a warning to close the gap, a timed objective or a hazard.
	if cue.visible or reading.action.is_empty():
		return
	var text := tr(ACTIONS.get(reading.action,reading.action))
	if reading.ticks>0:
		text += "  ·  "+tr("%.1f s")%(ceili(reading.ticks/3.0)/10.0)
	cue.text = text
	cue.tooltip_text = text
	cue.add_theme_color_override("font_color",Color("91edff") if reading.action=="Frozen" else Color("ffdb88"))
	cue.show()
