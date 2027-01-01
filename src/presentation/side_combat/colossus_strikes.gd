extends RefCounted
## The eclipsed bridge. A rising crest becomes a spire. A descending
## crest lands flat. Keep both clear of the actual warning at boot height.
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const PILLARS := preload(SET+"/sunspikes.png")
const Gleam := preload("gleam.gd")
const Splinters := preload("splinters.gd")
const COAL := Color("301226")
const RUBY := Color("ff3725")
const BRASS := Color("ff9431")
const WHITE := Color("fff2a9")


static func windup(c: CanvasItem, p: Vector2, kind: String, radius: float, u: float) -> void:
	if p.x < -radius or p.x > 1280+radius:
		return
	var rises := kind=="lane"
	var h := roundf(24.0+78.0*u) if rises else roundf(120.0-90.0*u*u)
	var point := (p-Vector2(0,h)).round()
	var hot := BRASS.lerp(WHITE,u)
	var a := 0.46+u*0.54
	var span := minf(radius,62)
	Gleam.draw(c,Gleam.RAY,p-Vector2(0,0.5*h),span,h+32,Color(RUBY,a))
	Gleam.glow(c,point,span*1.7,Color(RUBY,0.61*a))
	var up := -1 if rises else 1
	for side in [-1,1]:
		# A stepped edge reads even when it crosses a gold arch on the bridge.
		for k in 5:
			var v := point+Vector2(side*(k*3+3),up*(6-k*3))
			c.draw_rect(Rect2(v-Vector2(3,3),Vector2(7,7)),Color(COAL,a))
		for k in 5:
			var v := point+Vector2(side*(k*3+3),up*(6-k*3))
			c.draw_rect(Rect2(v-Vector2(1,1),Vector2(3,3)),Color(hot,a))
		for i in 3:
			var offset := radius*(0.28+i*0.19)
			var phase := fposmod(u*1.85+i*0.39,1.0)
			var drift := phase if rises else 1.0-phase
			var at := (p+Vector2(offset*side,-8-drift*86)).round()
			Gleam.draw(c,Gleam.SHARD,at,9,16+21*u,Color(hot,a*sin(PI*phase)))
	Gleam.star(c,point,19.0+11.0*u,Color(WHITE,a))


static func _chips(c: CanvasItem, p: Vector2, radius: float, t: float, seed: int, high: bool) -> void:
	var fade := 1.0-smoothstep(0.57,1.0,t)
	for i in 17:
		var v := fposmod(seed*0.1347+i*0.3761,1.0)
		var side := 1 if i%2==0 else -1
		var x := side*(radius-8)*(0.18+0.82*(1.0-pow(1-t,3)))*(0.41+0.59*v)
		var h := (171.0 if high else 98.0)*(1.0-0.56*v)
		var f := (t+0.12)*0.81
		var at := (p+Vector2(x,-4*f*(1.0-f)*h)).snapped(Vector2(2,2))
		if i%3==0:
			c.draw_rect(Rect2(at-Vector2(4,4),Vector2(8,8)),Color(COAL,fade))
			c.draw_rect(Rect2(at-Vector2(4,4),Vector2(6,4)),Color(BRASS,fade))
			c.draw_rect(Rect2(at-Vector2(2,4),Vector2(4,2)),Color(WHITE,fade))
		else:
			Gleam.draw(c,Gleam.SHARD,at,10,23-t*12,Color(BRASS,fade))
			c.draw_rect(Rect2(at,Vector2(2,4)),Color(WHITE,fade))


static func erupt(c: CanvasItem, p: Vector2, radius: float, t: float, seed: int, lane: int) -> void:
	if p.x < -radius or p.x > 1280+radius:
		return
	var fade := 1.0-smoothstep(0.49,1.0,t)
	var rise := (0.58+0.42*smoothstep(0,0.22,t))*(1.0-smoothstep(0.52,1.0,t))
	var i := posmod(lane,3)
	var rows := roundi(92*rise)
	var tip := p-Vector2(0,rows*2)
	var top := tip+Vector2(1 if i==0 else (-16 if i==1 else -2),0)
	var width := radius*2
	Gleam.draw(c,Gleam.LAMP,p-Vector2(0,62),width,264,Color(RUBY,fade))
	Gleam.draw(c,Gleam.RAY,top,58,118,Color(BRASS,0.82*(1.0-t)))
	c.draw_rect(Rect2(p.x-radius+4,p.y-5,width-8,10),Color(COAL,fade))
	if rows>0:
		# Reveal whole rows above the crack so the stone never stretches.
		c.draw_texture_rect_region(PILLARS,Rect2((tip-Vector2(64,0)).round(),Vector2(128,rows*2)),
			Rect2(i*64,4,64,rows),Color(1,1,1,fade))
		if rows>49:
			Gleam.star(c,tip+Vector2(0,93),47,Color(WHITE,fade))
		Gleam.star(c,top,32,Color(WHITE,fade))
	_chips(c,p,radius,t,seed,true)
	# The contact flash reaches the two edges of the warning. The
	# narrower stone is a spent attack as soon as that flash dies.
	var touch := 1.0-smoothstep(0,0.34,t)
	if touch>0.0:
		c.draw_rect(Rect2(p.x-radius,p.y-2,width,4),Color(RUBY,touch))
		c.draw_rect(Rect2(p.x-radius+3,p.y,width-6,2),Color(WHITE,touch))
	Gleam.draw(c,Gleam.FLASH,p,width,46,Color(BRASS,fade))
	Gleam.draw(c,Gleam.FLASH,p,width,18,Color(WHITE,fade))


static func slam(c: CanvasItem, p: Vector2, radius: float, t: float, seed: int) -> void:
	var fade := 1.0-smoothstep(0.37,1.0,t)
	var pulse := 1.0-pow(maxf(0.0,1-t*1.66),3)
	var w := (radius-6)*(0.53+0.47*pulse)
	var rim := PackedVector2Array()
	Splinters.upheaval(c,p,radius,t,"slam",seed)
	for k in 41:
		var span := Vector2.from_angle(TAU*k/40)*Vector2(w,11+10*pulse)
		rim.append((p+span-Vector2(0,13)).snapped(Vector2(2,2)))
	c.draw_polyline(rim,Color(RUBY,0.74*fade),7.0)
	c.draw_polyline(rim,Color(WHITE,fade),3.0)
	_chips(c,p,radius,t,seed,false)
	for side in [-1,1]:
		Gleam.draw(c,Gleam.RAY,p+Vector2(side*w,-25),14,75,Color(BRASS,fade))
	Gleam.draw(c,Gleam.FLASH,p-Vector2(0,15),2*radius,48,Color(WHITE,1.0-t))
