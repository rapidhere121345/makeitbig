extends Button
## One place in the Ranger's belt. Only the two outer places carry a feather.
## This keeps it centered as the player's loadout and techniques change.
const CELL := Vector2(78,100)
const INK := Color("070c15")
const DIRECTORY := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const BRIGHT := preload(DIRECTORY+"/setting_bright.png")
const STEEL := preload(DIRECTORY+"/setting_blue.png")
const WING := preload(DIRECTORY+"/plume.png")
const KEY := preload(DIRECTORY+"/keycap.png")
const Hunt := preload("res://src/presentation/art/hunt_icons.gd")
const Light := preload("res://src/presentation/side_combat/gleam.gd")
var _combo := 0
var _boost := -1
var _stored := false
var _left := false
var _right := false
var _tone := ""


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _get_tooltip(_point: Vector2) -> String:
	# SkillNote reads tooltip_text directly and keeps it off the belt.
	return ""


func set_ends(first: bool, last: bool) -> void:
	if first!=_left or last!=_right:
		_left = first
		_right = last
		queue_redraw()


func set_state(tone: String) -> void:
	if tone!=_tone:
		_tone = tone
		queue_redraw()


## These marks are a property of the illustrated button. They do not
## intercept a press, cover the action icon or change the cooldown mask.
func accent(combo: int, boost_age: int, stored: bool) -> void:
	var flash := boost_age if boost_age>=0 and boost_age<10 else -1
	if _combo!=combo or _boost!=flash or _stored!=stored:
		_combo = combo
		_boost = flash
		_stored = stored
		queue_redraw()


func _draw() -> void:
	var focus := is_hovered() and not disabled
	var active := focus or _tone=="active" or button_pressed
	var ready := active or _tone=="ready"
	var center := size.x/2
	if _left:
		draw_texture_rect(WING,Rect2(-44,16,-52,40),false)
	if _right:
		draw_texture(WING,Vector2(size.x-8,16))
	if not (_left and _right):
		var w := size.x*(0.5 if (_left or _right) else 1.0)
		var x := center if _left else 0.0
		draw_rect(Rect2(x,32,w,9),INK)
		draw_rect(Rect2(x,33,w,6),Color("7d4728"))
		draw_rect(Rect2(x,33,w,1),Color("f3ca86"))
		draw_rect(Rect2(x,35,w,2),Color("232030"))
	var tint := Color(1.48,1.42,1.32) if active else Color.WHITE
	draw_texture(BRIGHT if ready else STEEL,Vector2(center-36,0),tint)
	draw_texture(KEY,Vector2(center-33,64),tint)
	if _combo>0 or _boost>=0:
		_quickdraw(center)
	if _stored:
		var at := Vector2(center-36,8)
		draw_circle(at,17,INK)
		draw_arc(at,15,0,TAU,12,Color("ffb955"),2)
		Light.glow(self,at,52,Color("ff982b97"))
		draw_texture_rect(Hunt.emblem("ranger_last_generation_loading"),Rect2(at-Vector2(14,14),Vector2(28,28)),false)


## The tips fill left to right and move over the next skill. Release them
## in a short fan only after the simulation accepts the faster draw.
func _quickdraw(center: float) -> void:
	var t := maxf(0,_boost/10.0)
	var bright := _combo==3 or _boost>=0
	var light := Color("9bffdf") if bright else Color("ffe096")
	var edge := Color("36c598") if bright else Color("e38533")
	var alpha := 1.0-smoothstep(0.44,1,t)
	var lift := roundf(t*15)
	for hand in [-1,0,1]:
		var at := Vector2(center+hand*(17+roundf(10*t)),-13-lift-5*abs(hand))
		var lit: bool = hand+2<=_combo or _boost>=0
		if lit:
			Light.glow(self,at,36,Color(edge,alpha*0.7))
		draw_set_transform(at,-hand*0.34)
		for i in 8:
			var width: int = 1+i if i<=5 else 3
			var y := 6-2*i
			draw_rect(Rect2(-width-2,y-2,width*2+4,5),Color(INK,alpha))
		for i in 7:
			var width: int = 1+i if i<=4 else 1
			var y := 5-2*i
			draw_rect(Rect2(-width,y,width,2),Color(light if lit else Color("788094"),alpha))
			draw_rect(Rect2(0,y,width,2),Color(edge if lit else Color("44536c"),alpha))
		draw_set_transform(Vector2.ZERO)
		if lit and _boost>=0:
			Light.star(self,at+Vector2(0,2-lift),22+7*t,Color("fffacd",alpha))
