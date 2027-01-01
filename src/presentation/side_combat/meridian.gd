extends RefCounted
## The gate's sun opens behind its keeper. Running on the battle clock keeps
## both rims still through a pause. A flare always dies before the next slam.
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const DIAL := preload(SET+"/meridian.png")
const IVORY := Color("fff4c5")
const GILT := Color("ffbf58")
const DAWN := Color("f567fc")
const SHADE := Color("351636")


static func phase(c: CanvasItem, center: Vector2, t: float, hue := DAWN) -> void:
	var open := 1.0-pow(1.0-minf(t*3.6,1.0),3.0)
	var fade := 1.0-smoothstep(0.39,0.92,t)
	if fade<=0:
		return
	var outer := 240.0+114.0*open+34.0*t
	var size := Vector2.ONE*roundf(outer)
	var flash := 1.0-smoothstep(0.0,0.36,t)
	Gleam.glow(c,center,outer*1.4,Color(hue,0.74*fade))
	Gleam.draw(c,Gleam.FLASH,center,outer*1.64,53,Color(IVORY,0.78*flash))
	var turn := (open-1)*0.17
	for i in 12:
		var dir := Vector2.from_angle(turn+TAU*i/12)
		var point := center + dir*outer*0.39
		var lit := 0.62+0.38*cos(t*17+i*PI/3)
		Gleam.glow(c,point,76,Color(hue,lit*0.8*fade))
		if i%3==0:
			Gleam.draw(c,Gleam.RAY,point,64*lit,92*lit,Color(IVORY,fade))
		elif i%2:
			Gleam.star(c,point+dir*(8+42*t),25*lit,Color(GILT,fade))
	# The outer ring stops at the cardinal points while the teeth keep turning.
	var src := Rect2(0,0,192,192)
	c.draw_set_transform(center.round(),turn)
	c.draw_texture_rect_region(DIAL,Rect2(-size/2+Vector2(2,2),size),src,Color(SHADE,fade))
	c.draw_texture_rect_region(DIAL,Rect2(-size/2,size),src,Color(GILT.lerp(IVORY,flash),fade))
	src.position.x = 192
	c.draw_set_transform(center.round(),-t*0.67)
	c.draw_texture_rect_region(DIAL,Rect2(-size/2,size),src,Color(hue.lerp(IVORY,0.60),fade))
	c.draw_set_transform(Vector2.ZERO)


static func collapse(c: CanvasItem, feet: Vector2, t: float, seed: int, hue := DAWN) -> void:
	# The purple heart goes dark on the sixth tick. The light that escapes it
	# turns gold and lifts out of the shell as it hits the flagstones.
	var release := smoothstep(0.04,0.31,t)
	var fade := 1.0-smoothstep(0.54,1.0,t)
	var burst := sin(release*PI)
	var core := feet+Vector2(0,-171-25*release)
	Gleam.draw(c,Gleam.FLASH,core,371*burst,27,Color(IVORY,burst))
	Gleam.glow(c,core,164*burst,Color(hue,0.75*burst))
	var slam := sin(PI*smoothstep(0.42,0.88,t))
	var ground := feet-Vector2(0,4)
	Gleam.draw(c,Gleam.LAMP,ground,505,68,Color(GILT,0.64*slam))
	Gleam.draw(c,Gleam.FLASH,ground,427,12,Color(IVORY,0.68*slam))
	for i in 22:
		var n := posmod(seed+31*i,41)/41.0
		var a := i*2.39996
		var h := maxf(0,t-0.20*n)
		var p := core+Vector2(sin(a+0.61*h)*sqrt(h)*(64+120*n),48*cos(a)-h*(41+136*n))
		var light := 0.62+0.38*sin(i+19*t)
		var ink := hue.lerp(IVORY if i%3 else GILT,release)
		var opacity := release*fade*light
		Gleam.draw(c,Gleam.SHARD,p,10+5*n,11+27*n,Color(ink,opacity))
		Gleam.glow(c,p,28+18*n,Color(GILT,0.76*opacity))
		if i%4==0:
			Gleam.star(c,p,22+6*n,Color(IVORY,opacity))
		# A second, lower spray travels outwards and falls back to earth.
		var u := clampf((t-0.44-n*0.07)/0.48,0,1)
		if u>0 and u<1:
			var dot := ground+Vector2(sin(a)*(96+123*u),-sin(u*PI)*(15+n*67))
			Gleam.star(c,dot,12+8*n,Color(GILT,sin(PI*u)))
