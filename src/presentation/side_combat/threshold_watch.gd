extends RefCounted
## The gate is visible before combat. Its sentry is inert until the Ranger
## crosses the threshold. The road clock owns the break, even in Auto.
const Actors := preload("res://src/presentation/side_actors.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const SHACKLES := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/shackles.png")
const FIRE := Color("ffb356")
const LIGHT := Color("ffedac")
const CORE := Color("df7aff")
const STILL := Color("7475a4")
const RISE := 10


static func bound(c: CanvasItem, feet: Vector2, gap: float, tick: int) -> void:
	if feet.x>1496:
		return
	var waking := 1.0-smoothstep(0,119,gap)
	var tint := STILL.lerp(Color.WHITE,waking*0.24)
	Ground.draw_contact(c,feet-Vector2(0,4),Vector2(313,39),0.62)
	Actors.draw(c,Actors.BOSS,feet,285,-1,"rise",0,0,1,tint)
	Gleam.core(c,feet,Actors.BOSS,"rise",0,-1,tick,CORE,waking*0.94)
	for side in [-1,1]:
		_fetter(c,feet,side,0,waking,tick)
	var lift := (0.5+0.5*sin(tick*0.19))*waking
	Ground.draw_pool(c,feet,114+23*lift,CORE,waking*0.17)


static func tint(age: int) -> Color:
	return STILL.lerp(Color.WHITE,0.24+0.76*smoothstep(-1,6,age))


# The iron restraints run over the gauntlets to studs in the stone.
# At the first live frame the links split and bounce, starting at the wrists.
static func _fetter(c: CanvasItem, feet: Vector2, side: int, age: int, energy: float, tick: int) -> void:
	var anchor := feet+Vector2(side*184,-4)
	var wrist := feet+Vector2(side*89-20,-63)
	var fade := 1.0-smoothstep(10,19,age)
	_forging(c,anchor-Vector2(0,2),3,side,fade)
	var n := 8 if side<0 else 11
	for i in n:
		var u := i/float(n-1)
		var h := maxi(0,age-roundi(4*u))
		var p := wrist.lerp(anchor,u)
		p.y += 5*sin(u*PI)
		if h>0:
			var vx := side*(1.1+0.8*(i%4))
			p.x += vx*h
			var dy := anchor.y-p.y+h*(6.8-1.1*(i%3))-0.71*h*h
			p.y = anchor.y-(dy if dy>0 else maxf(0.0,15.0-absf(dy-38.0)*0.39))
		p = p.round()
		var pulse := (0.5+0.5*sin(tick*0.29+u*5.0))*energy
		var part := 2 if i==0 else (i+h/3)%2
		_forging(c,p,part,side,fade)
		if pulse>0.63:
			Gleam.star(c,p,13,Color(FIRE,fade*pulse))


static func _forging(c: CanvasItem, here: Vector2, piece: int, side: int, alpha: float) -> void:
	var span := Vector2(32,24) if piece==2 else Vector2(24,18)
	var dest := Rect2((here-span*0.5).round(),span)
	dest.size.x *= side
	c.draw_texture_rect_region(SHACKLES,dest,Rect2(piece*12,0,12,9),Color(Color.WHITE,alpha))


static func release(c: CanvasItem, feet: Vector2, age: int, tick: int) -> void:
	if age>=19 or age<0:
		return
	for side in [-1,1]:
		_fetter(c,feet,side,age,1.0-smoothstep(2,17,age),tick)
	var u := age/19.0
	var power := 1.0-smoothstep(0.08,0.74,u)
	if power>0.0:
		var pose := Actors.frame_index(Actors.BOSS,"rise",age/30.0)
		var socket: Array = Gleam.CORE[pose]
		var core := feet+Vector2(socket[0]*(-1 if pose==18 else 1),socket[1])
		Gleam.glow(c,core,154+116*u,Color(CORE,power*0.74))
		Gleam.draw(c,Gleam.FLASH,core,192,22,Color(Gleam.IVORY,power))
	for i in 21:
		var side := 1 if i%2==0 else -1
		var vx := (2+i%5)*side
		var p := feet+Vector2(105*side-17+age*vx,-54-age*(7+i%7)+0.67*age*age)
		if p.y>=feet.y:
			continue
		Gleam.draw(c,Gleam.SHARD,p,7+i%5,8+i%6,Color(LIGHT if i%3==1 else FIRE,1-u))
