extends Control
## A single shot illustrates the trial. It is not a simulated combat roll.
## Resolve the launch from the same hand socket as the field Ranger.
const Art := preload("res://src/presentation/art/art_sets.gd")
const YARD := preload(Art.NORTHSTAR_V01 + "/archery.png")
const Actors := preload("res://src/presentation/side_actors.gd")
const Flight := preload("res://src/presentation/side_combat/flight.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const RELEASE := 0.37
const ARRIVE := 0.72
const STRAW := Color("ffbc51")
var _clock := 0.0
var _fire := false
var _landed := false


func _init(w: int, trained: bool, shoot: bool) -> void:
	name = "PracticeLane"
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST
	custom_minimum_size.y = roundf(w/3.0)
	_fire = shoot and trained
	_landed = trained and not shoot


func _process(delta: float) -> void:
	var pace := 30 if _fire and _clock<1.3 else 12
	var frame := int(_clock*pace)
	_clock += delta
	if int(_clock*pace)!=frame:
		queue_redraw()


func _draw() -> void:
	draw_texture_rect(YARD,Rect2(Vector2.ZERO,size),false)
	var lamp := (size*Vector2(.914,.32)).round()
	Gleam.glow(self,lamp,size.y*.55,Color(1,.63,.12,.21+.06*sin(_clock*8)))
	for i in 27:
		var span := (0.2+0.025*(i%7))*_clock
		var p := Vector2(.08+.78*fposmod(i*.618+span*.092,1),.052+.72*fposmod(i*.48+span,1))
		draw_rect(Rect2((size*p).round(),Vector2.ONE*(2 if i%4==0 else 1)),Color(.73,.89,1,.67))
	var feet := (size*Vector2(.206,.86)).round()
	var target := (size*Vector2(.776,.546)).round()
	var factor := snappedf((feet.y-target.y)/68.0,1.0/16)
	var drawing := _fire and _clock<0.73
	var pose := "quick" if drawing else "watch"
	var phase := (_clock-RELEASE)*.46 if drawing else _clock
	for i in 4:
		draw_rect(Rect2(feet+Vector2(-33+i*4,-4+i*2),Vector2(66-i*8,6)),Color(.013,.02,.099,.31))
	Actors.draw(self,"ranger",feet,114*factor,1,pose,phase)
	if _fire and _clock>=RELEASE and _clock<ARRIVE:
		var u := (_clock-RELEASE)/(ARRIVE-RELEASE)
		var start := (feet+Actors.release_offset(true,false,0)*Vector2(1,-1)*factor).round()
		Flight.arrow(self,start,target,u,1,false,1,int(u*10),true)
	if _landed or (_fire and _clock>=ARRIVE):
		Flight.stamp(self,Flight.ARROW,target,Vector2(1,.14),ceilf(1.4*factor))
		var t := (_clock-ARRIVE)/.48
		if _fire and t>=0 and t<1:
			Gleam.glow(self,target,118*(1-t),Color(1,.64,.22,.70*(1-t)))
			Gleam.star(self,target,42*(1-t),Color("ffedbd"))
			for i in 11:
				var ray := Vector2.from_angle(0.55+float(i)*2.26)
				var pos := target+ray*(.3+t)*(23+i*2)+Vector2(0,39*t*t)
				draw_rect(Rect2(pos.round(),Vector2(2,3)),Color(STRAW,1-t))
	draw_rect(Rect2(0,size.y-3,size.x,3),Color("0d141f"))
	draw_rect(Rect2(0,size.y-2,size.x,1),Color("91724d"))
