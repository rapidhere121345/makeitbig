extends Control
## One line above the skills. A heart is health restored now. The amber
## stone is the damage buff. The prompt for gear takes priority over both.
const Shell := preload("res://src/presentation/shell_theme.gd")
const Words := preload("res://src/localization/game_locale.gd")
const Text := preload("hud_text.gd")
const Art := preload("res://src/presentation/art/art_sets.gd")
const ATLAS := preload(Art.NORTHSTAR_V01+"/offering.png")
const INK := Color("0c0b1c")
const GOLD := Color("ffdb87")
const GREEN := Color("8affdd")
const IVORY := Color("fff6da")
const SLATE := Color("c1cfdd")
const CREAM := Color("ecc18b")
const STEP := 9
var segments: Array = []
var span := 0
var _offer := {}
var _language := ""


func mount(label: Label) -> void:
	name = "ShrineOffer"
	position = label.position+Vector2(0,5)
	size = Vector2(label.size.x,32)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.get_parent().add_child(self)
	hide()


func present(offer: Dictionary, description: String) -> bool:
	if _offer!=offer or (not offer.is_empty() and _language!=Words.current()):
		_language = Words.current()
		_offer = offer
		accessibility_description = description
		_compose()
	visible = not segments.is_empty() and span<=size.x
	return visible


func _part(text: String, color: Color, sign := "", gap := STEP) -> void:
	if not segments.is_empty():
		span += gap
	var font := Shell.data_font()
	var width := ceili(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x)
	if sign!="":
		width = 30 if sign=="key" else 24
	segments.append({"x":span,"name":text,"color":color,"sign":sign})
	span += width


func _compose() -> void:
	segments.clear()
	span = 0
	if _offer.is_empty():
		return
	var both := bool(_offer.treasure)
	var heal := float(_offer.health)>0
	if heal or both:
		if both:
			_part(Words.text("Walk past"),IVORY)
		else:
			_part("F",IVORY,"key")
		if heal:
			_part("",GREEN,"heart")
			_part(Words.text("+%s HP")%Text.plain_number(_offer.health),GREEN,"",4)
			if not both:
				_part(Words.text("or"),SLATE,"",18)
	if not both:
		_part(Words.text("Walk past"),IVORY,"",18)
	_part("",GOLD,"ember",19 if both and heal else STEP)
	_part(Words.text("Damage +40%"),GOLD,"",4)
	queue_redraw()


func _draw() -> void:
	var font := Shell.data_font()
	var y := roundf(size.y*0.5)
	for entry in segments:
		var x: float = roundf((size.x-span)*0.5)+entry.x
		var key: String = entry.sign
		if key in ["heart","ember"]:
			draw_texture_rect_region(ATLAS,Rect2(x-1,y-13,26,26),Rect2(0 if key=="heart" else 15,93,15,15))
			continue
		if key=="key":
			draw_key(self,x,y)
			continue
		var at := Vector2(x,y+7)
		draw_string_outline(font,at,entry.name,HORIZONTAL_ALIGNMENT_LEFT,-1,21,5,INK)
		draw_string(font,at,entry.name,HORIZONTAL_ALIGNMENT_LEFT,-1,21,entry.color)

static func draw_key(c: CanvasItem, x: float, y: float) -> void:
	c.draw_rect(Rect2(x-1,y-16,32,32),INK)
	c.draw_rect(Rect2(x+1,y-14,28,27),CREAM,false,2)
	c.draw_rect(Rect2(x+3,y-12,24,21),Color("2a2b36"))
	c.draw_rect(Rect2(x+3,y-12,24,2),Color("805538"))
	c.draw_rect(Rect2(x+6,y+12,18,1),GOLD)
	c.draw_string(Shell.data_font(),Vector2(x,y+7),"F",HORIZONTAL_ALIGNMENT_CENTER,30,21,IVORY)
