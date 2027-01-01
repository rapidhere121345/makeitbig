extends RefCounted
## Readable accents for the actual handful of luminous points on the cast.
## No global bloom. All positions and intensity changes use the battle clock.
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const ATLAS := preload(SET+"/glisten.png")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
enum { LAMP, STAR, RAY, SHARD, RUNE, FLASH }
const IVORY := Color("fff4d2")
const CORE := [
	[-18,-195],[-3,-193],[-20,-196],[-17,-191],[-17,-129],
	[-16,-159],[26,-192],[17,-185],[-4,-184],[31,-187],
	[27,-183],[24,-167],[13,-178],[40,-162],[13,-122],
	[34,-172],[0,0],[0,0],[24,-180],
	[-9,-170],[-7,-139],[-5,-144],[-6,-168],[-1,-143],[3,-148],
]


static func draw(c: CanvasItem, shape: int, where: Vector2, width: float, height: float, hue: Color) -> void:
	if hue.a<=0 or minf(width,height)<1.0:
		return
	var size := Vector2(width,height).round()
	c.draw_texture_rect_region(ATLAS,Rect2((where-0.5*size).round(),size),Rect2(64*shape,0,64,64),hue)


static func glow(c: CanvasItem, where: Vector2, diameter: float, hue: Color) -> void:
	draw(c,LAMP,where,diameter,diameter,hue)


static func star(c: CanvasItem, where: Vector2, size: float, hue: Color) -> void:
	draw(c,STAR,where,size,size*1.32,hue)


static func ember(c: CanvasItem, feet: Vector2, frame: int, facing: int, elite: bool, tick: int) -> void:
	var socket := Actors.staff_socket(frame,facing,elite)
	if socket.is_zero_approx():
		return
	var center := feet+socket
	var beat := 0.5+0.5*cos(tick*0.13)
	var ink := Color("ff6d29") if elite else Color("45fdfc")
	glow(c,center,31+beat*7,Color(ink,0.50+0.15*beat))
	draw(c,SHARD,center,9 if elite else 7,14 if elite else 10,ink.lightened(0.45))


static func staff(c: CanvasItem, feet: Vector2, ticks: int, direction: int, elite: bool) -> void:
	var launch := Actors.CAST_TICKS
	if ticks > -launch+2:
		return
	var pos := feet+Actors.staff(ticks,direction,elite)
	var light := 1.0-absf(float(ticks+launch))/(12.0 if ticks < -launch else 3.0)
	var power := clampf(light,0.0,1.0)
	var color := Color("ff6237") if elite else Color("51fff8")
	glow(c,pos,32+power*46,Color(color,0.46+power*0.36))
	draw(c,RAY,pos,12+power*20,12+power*21,Color(IVORY,power))
	if ticks<=-launch:
		for i in 5:
			var th := (1-power)*1.86+i*TAU/5
			var spark := pos+Vector2.from_angle(th)*(1.0-power)*(24+5*(i%3))
			star(c,spark,5+3*(i%2),Color(color,sin(power*PI)))
	else:
		draw(c,FLASH,pos,84,16,Color(IVORY,power))


static func core(c: CanvasItem, foot: Vector2, form: String, pose: String, time: float,
		direction: int, tick: int, tint: Color, opacity := 1.0) -> void:
	var frame := Actors.frame_index(form,pose,time)
	var socket: Array = CORE[frame]
	if socket[1]==0:
		return
	var sign_x := direction if frame==18 else -direction
	var pos := foot+Vector2(socket[0]*sign_x,socket[1])
	var awake := form==Actors.AWAKENED
	var base := Color("f848e5") if awake else Color("c775ff")
	if tint!=Color.WHITE:
		base = tint
	var pulse := 0.5+0.5*sin(tick*(0.35 if awake else 0.12))
	var casting := pose in ["slam","sweep","lane"]
	var attack := smoothstep(-0.5,0.0,time)*(1.0-smoothstep(0.0,0.15,time)) if casting else 0.0
	var size := (72 if awake else 54)+12*pulse+56*attack
	glow(c,pos,size,Color(base,opacity*(0.38+0.22*pulse+0.3*attack)))
	draw(c,FLASH,pos,27+10*pulse+100*attack,10+14*attack,Color(base,opacity*0.75))
	star(c,pos,10+6*pulse+19*attack,Color(IVORY,opacity*0.84))
	if awake and pose!="dead":
		Ground.draw_pool(c,foot,106+15*pulse,base,opacity*0.19)
	if casting and time<0.0:
		var draw_in := smoothstep(-0.58,0.02,time)
		for i in 9:
			var angle := TAU*i/9+draw_in*1.34
			var p := pos+Vector2.from_angle(angle)*(72+i*7)*(1.0-draw_in)
			star(c,p,5+4*(i%3),Color(base,opacity*sin(draw_in*PI)))


static func cinders(c: CanvasItem, feet: Vector2, u: float, direction: int, elite: bool, seed: int) -> void:
	var fade := sin(u*PI)
	var extent := 156.0 if elite else 112.0
	var amber := Color("ff983d")
	Ground.draw_pool(c,feet,extent*0.70,amber,fade*0.24)
	for i in (16 if elite else 9):
		var q := float(posmod(seed+47*i,89))/89.0
		var lift := 12+q*64
		var x := (posmod(seed+i*161,251)/251.0-0.5)*extent-direction*u*(14+17*q)
		var tip := feet+Vector2(x+sin(i*2+u*6)*3,-10-lift*u)
		var hue := amber if i%3 else IVORY
		draw(c,SHARD,tip,6+q*4,3+7*q,Color(hue,fade))
		if i%4==0:
			glow(c,tip,26,Color(amber,0.6*fade))
