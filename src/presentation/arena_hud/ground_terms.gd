extends Control
## The first two words are the first two rolls, even for identical bases.
## Their colors repeat on the relevant stats beneath the name. A third
## stat has its own icon and stays visible even though it has no suffix.
const Offer := preload("shrine_offer.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const TONES := Gear.TONES
const IVORY := Color("fff6dc")
const INK := Color("070d1b")
var _last := {}
var _language := ""
var words: Array[Dictionary] = []
var stats: Array[Dictionary] = []
var title_width := 0
var stat_width := 0


func mount(label: Label) -> void:
	name = "GroundTerms"
	position = label.position-Vector2(0,6)
	size = Vector2(label.size.x,62)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.get_parent().add_child(self)
	hide()


func present(reading: Dictionary) -> bool:
	if reading.is_empty():
		hide()
		return false
	if _last!=reading or _language!=Locale.current():
		_language = Locale.current()
		_last = reading
		_compose()
	visible = not stats.is_empty() and maxi(title_width,stat_width)<=size.x
	return visible


func _compose() -> void:
	words.clear()
	var cn := _language=="zh_CN"
	var font := Shell.data_font()
	title_width = 40
	var caption := PackedStringArray()
	for i in 3:
		var part: String = _last.words[i]
		if part.is_empty():
			continue
		var title := tr(part)
		if cn and i==2:
			title = "·"+title
		if not words.is_empty() and not cn:
			title_width += 5
		var color: Color = IVORY if i==1 else TONES[i/2]
		words.append({"x":title_width,"text":title,"color":color})
		title_width += ceili(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x)
		caption.append(title)
	accessibility_name = "F  ·  "+("".join(caption) if cn else " ".join(caption))
	_stats(font,true)
	if stat_width>size.x:
		_stats(font,false)
	queue_redraw()


func _stats(font: Font, expanded: bool) -> void:
	stats.clear()
	var details := PackedStringArray()
	stat_width = 0
	for i in mini(3,_last.modifiers.size()):
		var mod: Dictionary = _last.modifiers[i]
		var stat := Gear.stat(mod,expanded)
		if not stats.is_empty():
			stat_width += 19 if expanded else 13
		stats.append({"x":stat_width,"text":stat,"icon":Icons.icon(mod.parameter),
			"color":TONES[i]})
		stat_width += 29+ceili(font.get_string_size(stat,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)
		details.append(stat)
	accessibility_description = "  ·  ".join(details)


func _draw() -> void:
	var left := roundf((size.x-title_width)/2.0)
	Offer.draw_key(self,left,17)
	for word in words:
		_type(Vector2(left+word.x,24),word.text,22,word.color)
	left = roundf((size.x-stat_width)/2.0)
	for entry in stats:
		draw_texture_rect(entry.icon,Rect2(left+entry.x,34,24,24),false)
		_type(Vector2(left+entry.x+29,52),entry.text,18,entry.color)


func _type(at: Vector2, value: String, points: int, hue: Color) -> void:
	var font := Shell.data_font()
	draw_string_outline(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,points,6,INK)
	draw_string(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,points,hue)
