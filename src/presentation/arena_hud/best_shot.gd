extends Control
## The Auto belt follows a single real shot. Counts are hits per generation.
## A break in the thread omits middle groups, never estimated future arrows.
const Shell := preload("res://src/presentation/shell_theme.gd")
const Light := preload("res://src/presentation/side_combat/gleam.gd")
const Count := preload("res://src/presentation/count_text.gd")
const Art := preload("res://src/presentation/art/art_sets.gd")
const PLUME := preload(Art.NORTHSTAR_V01+"/plume.png")
const INK := Color("050b1a")
const IVORY := Color("fff2cd")
const MINT := Color("93ffe0")
const GOLD := Color("ffd18a")
const Notes := preload("res://src/presentation/arrow_notes.gd")
var _parts: PackedStringArray
var _heading := ""
var _end := ""
var _time := -1
var _total := 0
var _key := ""


func _init() -> void:
	name = "BestShot"
	position = Vector2(370,615)
	size = Vector2(540,94)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()


func present(run: Dictionary) -> void:
	visible = run.get("hits",0)>1
	if not visible:
		return
	var time := mini(90,run.age)
	var key: String = TranslationServer.get_locale()+"/"+run.stop
	if _total==run.hits and _time==time and _key==key:
		return
	_total = run.hits
	_time = time
	_key = key
	_heading = tr("Best shot  ·  %s hits") % Count.compact(_total)
	_end = Notes.stop_reason(run.stop)
	_parts = Notes.shot_terms(run)
	while _parts.size()>3 and _width(_parts)>size.x-12:
		Notes.shorten(_parts)
	accessibility_name = _heading+"   "+" → ".join(Notes.shot_terms(run,true))+"   "+_end
	modulate.a = 1.-0.18*smoothstep(55,90,_time)
	queue_redraw()


func _width(cells: PackedStringArray) -> float:
	var width := _measure(_end,18)+32+(cells.size()-1)*30
	for text in cells:
		width += _measure(text,23)
	return width


func _measure(text: String, pts: int) -> float:
	return ceilf(Shell.data_font().get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x)


func _word(pos: Vector2, text: String, pts: int, hue: Color) -> void:
	var font := Shell.data_font()
	draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,6,INK)
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,hue)


func _draw() -> void:
	if _parts.is_empty():
		return
	var light := 1.-smoothstep(1,16,_time)
	var x := floorf(0.5*(size.x-_width(_parts)))
	var lead := floorf(0.5*(size.x-_measure(_heading,21)))
	Light.draw(self,Light.LAMP,Vector2(270,46),maxf(472,(size.x-2*x)*1.65),170,Color(INK,0.90))
	draw_texture_rect(PLUME,Rect2(lead-60,7,-52,40),false)
	draw_texture(PLUME,Vector2(size.x-lead+8,7))
	_word(Vector2(lead,34),_heading,21,GOLD)
	for i in _parts.size():
		var text := _parts[i]
		var width := _measure(text,23)
		var last := i==_parts.size()-1
		if last:
			Light.draw(self,Light.LAMP,Vector2(x+width/2,60),width+75,65,Color(MINT,light*0.37))
		_word(Vector2(x,67),text,23,MINT if last else IVORY)
		x += width
		if not last:
			_arrow(Vector2(x+15,59))
			x += 30
	var stop := Vector2(x+16,60)
	draw_rect(Rect2(stop-Vector2(4,2),Vector2(8,4)),INK)
	draw_rect(Rect2(stop-Vector2(2,4),Vector2(4,8)),INK)
	draw_rect(Rect2(stop-Vector2(2,2),Vector2(4,4)),GOLD)
	_word(Vector2(x+32,66),_end,18,Color("d5e6ee"))


func _arrow(pos: Vector2) -> void:
	draw_rect(Rect2(pos-Vector2(9,2),Vector2(18,5)),INK)
	for i in 3:
		for side in [-1,1]:
			var p := pos+Vector2(5-2*i,side*i*2)
			draw_rect(Rect2(p-Vector2(2,2),Vector2(6,4)),INK)
	draw_rect(Rect2(pos-Vector2(7,1),Vector2(14,2)),Color("d7a561"))
	for i in 3:
		for side in [-1,1]:
			draw_rect(Rect2(pos+Vector2(4-2*i,side*i*2-1),Vector2(4,2)),GOLD)
