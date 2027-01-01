extends Control
## In the field guide, red pins mark the attack and the
## jade chevrons show one way through it. The Ranger uses the same poses
## and the same direction as in combat.
const Cast := preload("res://src/presentation/side_actors.gd")
const Strike := preload("res://src/presentation/side_combat/colossus_strikes.gd")
const Light := preload("res://src/presentation/side_combat/gleam.gd")
const Flight := preload("res://src/presentation/side_combat/flight.gd")
const RED := Color("ff4936")
const MINT := Color("63ffdc")
const INK := Color("100f1a")
const HEIGHT := 101
var _move: String


func _init(hit: Dictionary) -> void:
	name = "EscapeRoute"
	_move = hit.attack
	texture_filter = TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(234,127)
	size_flags_horizontal = SIZE_SHRINK_BEGIN
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true


func _draw() -> void:
	# Fade the stage into the paper at both ends.
	for i in range(0,231,10):
		var a := clampf(minf(i+2,234-i)/56,0,1)
		var pos := 2+i
		draw_rect(Rect2(pos,HEIGHT,10,5),Color("918776",a))
		draw_rect(Rect2(pos,HEIGHT+2,10,5),Color("393441",a))
		draw_rect(Rect2(pos,HEIGHT+2,2,6),Color(INK,a))
		draw_rect(Rect2(pos,HEIGHT+8,10,2),Color("a39169",a*0.49))
	match _move:
		"lane":
			for i in 5:
				var x := 21+48*i
				var p := Vector2(x,HEIGHT)
				var h := 58 if i%2==0 else 72
				Light.glow(self,p-Vector2(0,35),66,Color(RED,0.66))
				draw_texture_rect_region(Strike.PILLARS,Rect2(x-20,HEIGHT-h,40,h),Rect2((i%3)*64,4,64,92))
				_zone(x,13)
			_ranger(93,1,"guard",42)
		"slam":
			Cast.draw(self,Cast.BOSS,Vector2(172,HEIGHT),92,-1,"slam",-0.2)
			Strike.windup(self,Vector2(97,HEIGHT),"slam",33,0.72)
			_zone(97,26)
			_ranger(39,-1,"run")
		"sweep":
			Cast.draw(self,Cast.BOSS,Vector2(176,HEIGHT),93,-1,"sweep",-0.16)
			_zone(115,71)
			_ranger(98,1,"dodge")
		"charge":
			Cast.draw(self,"charging_raider",Vector2(172,HEIGHT),68,-1,"charge",0.08)
			_zone(101,78)
			_ranger(76,1,"dodge")
		"contact":
			Cast.draw(self,"melee_pursuer",Vector2(177,HEIGHT),69,-1,"strike",0)
			_zone(132,33)
			_ranger(58,-1,"run")
		"fan":
			Cast.draw(self,"fan_ranged",Vector2(193,HEIGHT),70,-1,"strike",0)
			for x in [26,88,150]:
				Flight.fan(self,Vector2(172,HEIGHT-51),Vector2(x,HEIGHT),0.9,55)
				_zone(x,15)
			_ranger(57,1,"guard",48)
		"prism":
			for x in [36,116,196]:
				Light.draw(self,Light.RAY,Vector2(x,60),32,106,Color("75afff"))
				_zone(x,20)
			_ranger(76,1,"guard")
		_:
			Light.draw(self,Light.RAY,Vector2(149,67),80,98,Color(RED,0.85))
			_zone(149,52)
			_ranger(47,-1,"run")


func _zone(x: int, half: int) -> void:
	draw_rect(Rect2(x-half,HEIGHT-3,half*2,10),INK)
	draw_rect(Rect2(x-half,HEIGHT-1,half*2,6),RED)
	draw_rect(Rect2(x-half,HEIGHT+1,half*2,2),Color("fff698"))
	for side in [-1,1]:
		var end: int = x+half*side
		draw_rect(Rect2(end-2,HEIGHT-6,4,14),Color("bd4635"))
		draw_rect(Rect2(end-1,HEIGHT-6,2,11),Color("ffcf87"))


func _ranger(x: int, direction: int, pose: String, height := 56) -> void:
	var feet := Vector2(x,HEIGHT)
	Light.glow(self,feet-Vector2(0,22),80,Color(MINT,0.55))
	if pose=="dodge":
		for d in [46,24]:
			Cast.draw(self,"ranger",feet-Vector2(d,0),height,1,pose,0.08,0,0.32,MINT)
	Cast.draw(self,"ranger",feet,height,direction,pose,0.1)
	var pin := Vector2(x,HEIGHT+13) if pose=="guard" else Vector2(x,HEIGHT-height-14)
	for side in [-1,1]:
		for step in 4:
			var mark := Vector2(side*step*2,step*2) if pose=="guard" else Vector2(direction*(6-step*2),side*step*2)
			draw_rect(Rect2(pin+mark,Vector2(4,3)),MINT)
	if pose=="guard":
		draw_rect(Rect2(x-8,HEIGHT,18,3),MINT)
	else:
		draw_rect(Rect2(pin+Vector2(-16 if direction>0 else -4,0),Vector2(24,3)),MINT)
