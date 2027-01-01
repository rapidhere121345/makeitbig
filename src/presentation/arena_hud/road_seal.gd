extends Control
## A brief sign over the empty belt. It never accepts input or holds up
## settlement. The illumination is tied to the end tick, including on pause.
const Art := preload("res://src/presentation/art/art_sets.gd")
const Light := preload("res://src/presentation/side_combat/gleam.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const SEAL := preload(Art.NORTHSTAR_V01+"/sunpin.png")
const GOLD := Color("ffbf59")
const IVORY := Color("fff2c0")
const INK := Color("050b1a")
var _caption := Label.new()
var _victory := false
var _tick := -1


func _init() -> void:
	name = "RoadSeal"
	size = Vector2(560,116)
	position = Vector2(360,598)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	_caption.name = "Outcome"
	_caption.add_theme_font_override("font",Shell.ui_font())
	_caption.add_theme_font_size_override("font_size",29)
	_caption.add_theme_color_override("font_outline_color",INK)
	_caption.add_theme_constant_override("outline_size",7)
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.mouse_filter = MOUSE_FILTER_IGNORE
	_caption.size = Vector2(size.x,48)
	add_child(_caption)
	hide()


func present(won: bool, age: int, proof := -1) -> void:
	visible = age>=0
	if not visible:
		_tick = -1
		return
	age = mini(26,age)
	var heading := "Victory" if won else "Fallen"
	if proof>=0 and won:
		heading = "Trial complete" if proof==15 else "Guardian defeated"
	if age==_tick and won==_victory and _caption.text==heading:
		return
	_tick = age
	_victory = won
	_caption.text = heading
	_caption.add_theme_color_override("font_color",IVORY if won else Color("ffc2a0"))
	_caption.position.y = 60 if won else 28
	queue_redraw()


func _draw() -> void:
	var at := Vector2(280,84 if _victory else 52)
	var u := smoothstep(0,7,_tick)
	var glint := 1.0-smoothstep(6,24,_tick)
	var tint := GOLD if _victory else Color("eb705e")
	Light.draw(self,Light.LAMP,at,521,113,Color(INK,0.85))
	var font := _caption.get_theme_font("font")
	var width := font.get_string_size(tr(_caption.text),HORIZONTAL_ALIGNMENT_LEFT,-1,29).x
	var gap := maxf(91,roundf(width*.5)+22)
	for side in [-1,1]:
		var start := at+Vector2(side*gap,0)
		var tip := start+Vector2(side*roundf(57*u),0)
		Light.draw(self,Light.FLASH,tip,125,7,Color(tint,0.86))
		Light.draw(self,Light.RUNE,tip,19,13,tint)
		Light.star(self,tip,10+16*glint,IVORY)
	if not _victory:
		return
	var crest := Vector2(280,roundf(39-7*u))
	Light.draw(self,Light.LAMP,crest,252,106,Color(GOLD,0.28+0.52*glint))
	draw_texture(SEAL,crest-Vector2(96,32))
	Light.star(self,crest-Vector2(0,21),37*glint,IVORY)
	for i in 12:
		var f := (i+1)*0.077
		var spark := crest+Vector2((1 if i%2 else -1)*(62+100*f),20-(_tick+5)*(0.6+f))
		Light.star(self,spark,9+5*(i%3),Color(IVORY,glint*(0.5+0.5*cos(i+_tick*0.62))))
