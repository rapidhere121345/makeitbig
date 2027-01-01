extends RefCounted
## The foot of the Silent Spire. The skyline moves one eighth of a street,
## the shopfronts just under two thirds and the stones stay underfoot.
const Art := preload("res://src/presentation/art/art_sets.gd")
const Freight := preload("freight.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const SKYLINE := preload(Art.NORTHSTAR_V01 + "/skyline.png")
const HOUSES := preload(Art.NORTHSTAR_V01 + "/mill_row.png")
# Horizontal centres and sizes of the hall, smithy, clock and wheelhouse.
const FACADES := [Vector2(137,408), Vector2(1088,266), Vector2(1610,304), Vector2(591,248)]
const BANK := preload(Art.NORTHSTAR_V01 + "/snowbank.png")
const LIGHTS := [Vector2(1523,242), Vector2(1468,319), Vector2(1410,370),
	Vector2(1302,399),Vector2(1129,412), Vector2(940,431)]


static func draw(c: CanvasItem, scroll: float, time: float, warmth: int) -> void:
	var far := roundf(scroll * 0.125)
	c.draw_texture_rect(SKYLINE, Rect2(-far, 0, 1440, 480), false)
	for i in LIGHTS.size():
		if i > 0 and warmth < 2:
			break
		var light: Vector2 = (LIGHTS[i] * (1440.0 / 2172) - Vector2(far,0)).round()
		var u := sin(1.75 * time + 2.1 * i)
		Ground.draw_pool(c,light,28,Ground.AMBER,0.15+0.08*u)
		if u > 0.72:
			c.draw_rect(Rect2(light - Vector2(1,3), Vector2(2,6)), Color("fff5d68c"))
	Freight.draw(c,far,time,warmth)
	_houses(c, scroll, time, warmth)
	_parapet(c, scroll)
	for i in 42:
		var x := fposmod(642.0*i+sin(time+i)*12 - scroll * (0.25 + 0.18*(i%3)),1280)
		var y := fposmod(167.0*i + time*(16+i%23),475)
		c.draw_rect(Rect2(roundf(x),roundf(y),2 if i%4 else 3,2),Color("d6f2ff9c"))


static func _parapet(c: CanvasItem, scroll: float) -> void:
	for i in 5:
		var x := 512 * i - roundf(scroll)
		if x > 1280:
			break
		if x > -512:
			c.draw_texture_rect_region(BANK,Rect2(x,394,512,76),Rect2(0,89,256,38),Color("b4c2df"))
	for i in 10:
		var seed := 43 * i + 32
		var x := 256*i + seed%203 - roundf(scroll)
		if x > -120 and x < 1400:
			_clump(c,Vector2(x,410),seed%3,2,Color("8ba8dd"))
			_clump(c,Vector2(x+14,412),3,2,Color("9ab0d8"))


static func _clump(c: CanvasItem, at: Vector2, kind: int, pixels: int, tint: Color) -> void:
	var source := Rect2(kind*64,0,64,55)
	c.draw_texture_rect_region(BANK,Rect2(at-Vector2(32,49)*pixels,source.size*pixels),source,tint)


static func foreground(c: CanvasItem, scroll: float, time: float) -> void:
	# The street edge is a little nearer to the lens than the walking line.
	var close := roundf(scroll * 1.12)
	for x in [96,407,1154,1422,1783,1924,2251,2582]:
		var p := Vector2(x-close, 674+x%28)
		if p.x < -128 or p.x > 1408:
			continue
		_clump(c, p, x % 2, 2, Color("5378be"))
		_clump(c, p+Vector2(27,5), 1, 3, Color("495991"))
	for i in 21:
		var phase := fposmod(0.42*i+0.09*time, 1.0)
		var x := fposmod(37+i*497.0+22*sin(phase*6+i)-close,1280)
		var y := phase*580
		var strength := (0.3+0.55*absf(cos(i)))*sin(phase*PI)
		c.draw_rect(Rect2(roundf(x),roundf(y),3,3),Color("deefff",strength))



static func _houses(c: CanvasItem, scroll: float, time: float, warmth: int) -> void:
	var offset := roundf(scroll*0.64)
	for i in FACADES.size():
		var scale: float = FACADES[i].y/336.0
		var at := Vector2(FACADES[i].x-offset,467)
		if at.x < -200 or at.x > 1480:
			continue
		var corner := (at-Vector2(168,327)*scale).round()
		var cell := Rect2(336*(i%2),336*(i/2),336,336)
		c.draw_texture_rect_region(HOUSES,Rect2(corner,cell.size*scale),cell)
		if i == 2:
			var p := (corner+Vector2(168,166)*scale).round()
			# One dial revolution in twelve real minutes. Only the hands move.
			for h in 2:
				var angle := 0.71+time*TAU/720.0 if h==0 else -1.84+floorf(time)*TAU/60.0
				var hand := p+Vector2.from_angle(angle)*((13 if h==0 else 20)*scale)
				c.draw_line(p,hand.round(),Color("261c34"),3 if h==0 else 2)
			c.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),Color("36213b"))
			c.draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),Color("c3905e"))
		elif warmth >= i:
			var flue: Vector2 = [Vector2(268,52),Vector2(93,91),Vector2.ZERO,Vector2(234,42)][i]
			_chimney(c,corner+flue*scale,time+i, warmth > i)


static func _chimney(c: CanvasItem, top: Vector2, time: float, lit: bool) -> void:
	var tint := Color("b5cadb") if lit else Color("5378b8")
	for i in 15:
		var u := fposmod(time*0.16 + i/15.0,1.0)
		var puff := top+Vector2(42*u + 13*sin(time*1.2-u*8)*u, -u*107)
		var w := 7+floori(8*u+4*sin(u*8))
		c.draw_rect(Rect2(puff.snapped(Vector2(2,2))-Vector2(w,4),Vector2(2*w,11)),Color(tint,0.17*(1.0-u)))
	if lit:
		for j in 5:
			var ember := fposmod(j*0.17 + time*0.52,1.0)
			c.draw_rect(Rect2((top+Vector2(j*4-11+18*ember,-ember*53)).round(),Vector2(2,3)),Color("ffc667",1-ember))



static func breath(c: CanvasItem, origin: Vector2, facing: int, time: float, stage: int) -> void:
	# Short, staggered breaths die down as the pipes return to service.
	var phase := fposmod(time, 4.8)
	if phase > 1.35 or stage == 4:
		return
	for i in 9:
		var u := phase - i*0.042
		if u <= 0.0 or u >= 1.0:
			continue
		var dx := (23.0 + (i*7)%12)*u
		var lift := 15*u*u + sin(i*1.4)*7*u
		var p := origin + Vector2(facing*dx,-lift)
		var w := 2.0+floorf(5*u)
		var v := p.snapped(Vector2(2,2))
		var opacity := (0.16-0.024*stage) * sin(u*PI)
		c.draw_rect(Rect2(v-Vector2(w,2),Vector2(2*w,4)), Color("bce7ff", opacity))
