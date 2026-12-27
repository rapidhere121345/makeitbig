extends RefCounted
## Street furniture drawn in town coordinates, behind the usable stalls.
const Ground := preload("res://src/presentation/grounding_effects.gd")
const GATE := preload("res://art/production/p1/side_world_v01/east_gate.png")
const INK := Color("181629")
const WOOD := Color("643833")
const EDGE := Color("b87848")
const SNOW := Color("c5e4ff")
const FIRE := Color("ffbe54")


static func draw(c: CanvasItem, scroll: float, time: float, exit_x: float, road: Texture2D) -> void:
	# A continuous swag tied into the gate. Separate the lamps from clickable signs.
	for span in [Vector2(-70, 692), Vector2(692, 1452), Vector2(1452, exit_x-94)]:
		if span.y < scroll or span.x > scroll + 1280:
			continue
		var line := PackedVector2Array()
		for i in 65:
			var u := i / 64.0
			var point := Vector2(lerpf(span.x,span.y,u)-scroll, 130 + 276*u*(1-u) + (110*u*u if span.x == 1452 else 0)).round()
			line.append(point)
		c.draw_polyline(line, Color("202234d0"), 2)
		c.draw_polyline(line, Color("967057a0"), 1)
		for i in range(4, 64, 8):
			var sway := time * 1.4 + line[i].x * 0.012 + scroll * 0.012
			var pivot := line[i]
			var drop := pivot + Vector2(roundf(3*sin(sway)), 11 if i % 16 == 4 else 17)
			c.draw_line(pivot,drop,INK,2)
			if i % 16 == 4:
				_lamp(c, drop, sway)
			else:
				# Two-tone, forked festival pennants.
				for j in 8:
					var shift := roundf(sin(sway+j*0.22)*j*0.6)
					var left := drop.x - 10 + shift
					c.draw_rect(Rect2(left,drop.y+j*3,20,3), INK)
					c.draw_rect(Rect2(left+2,drop.y+j*3,16,3), Color("a43839") if j in [1,2,3,4,5] else EDGE)
					var inset := absf(3-j)*2
					if j >= 2 and j <= 4:
						c.draw_rect(Rect2(left+7+inset,drop.y+j*3,6-inset*2,3),SNOW)
	for post in [692,1452]:
		var x := roundf(post-scroll)
		if x < -40 or x > 1320:
			continue
		c.draw_rect(Rect2(x-6,122,12,358),Color("242238"))
		c.draw_rect(Rect2(x-4,122,7,356),Color("563a40"))
		c.draw_rect(Rect2(x-4,122,2,355),Color("98644d"))
		for j in 21:
			var y := 158 + (j*43)%266
			c.draw_rect(Rect2(x-2+j%4,y,1,6+j%10), Color("302639"))
		for y in [121,142,411,447]:
			c.draw_rect(Rect2(x-9,y,18,7),INK)
			c.draw_rect(Rect2(x-8,y,16,2),EDGE)
		c.draw_rect(Rect2(x-12,117,22,6),SNOW)
		c.draw_rect(Rect2(x-7,113,13,4),SNOW)
		Ground.draw_contact(c,Vector2(x,481),Vector2(78,11),0.6)
		for row in 3:
			var w := 12+row*4
			var y := 454+row*9
			c.draw_rect(Rect2(x-w,y,w*2,10),INK)
			c.draw_rect(Rect2(x-w+2,y+1,w*2-4,7),Color("464359"))
			c.draw_rect(Rect2(x-w+2,y+1,w,6),Color("736575"))
			c.draw_rect(Rect2(x-w+1,y,w+5,2),Color("8b9ab7"))
		_drift(c,Vector2(x-17,480))
	# A few sparks rise from the working forge.
	for i in 14:
		var t := fposmod(time * 0.48 + i * 0.31, 1.0)
		var ember := Vector2(1200-scroll+sin(time*1.7+i*4.1)*t*43, 320-t*115)
		c.draw_rect(Rect2(ember.round(),Vector2(2,4)), Color(FIRE, 1-t))
	if exit_x-scroll < 1472:
		_gate(c, roundf(exit_x-scroll), time, road)


static func _lamp(c: CanvasItem, at: Vector2, time: float) -> void:
	var center := at+Vector2(0,12)
	Ground.draw_pool(c,center,96,Ground.AMBER,0.20)
	Ground.draw_pool(c,center,63,Ground.AMBER,0.45+0.09*sin(time*3))
	for part in [Rect2(-6,0,12,30),Rect2(-10,5,20,20),Rect2(-12,4,24,4)]:
		c.draw_rect(Rect2(at+part.position,part.size), INK)
	c.draw_rect(Rect2(at+Vector2(-8,7),Vector2(16,16)), Color("d46022"))
	c.draw_rect(Rect2(at+Vector2(-5,8),Vector2(10,15)), FIRE)
	c.draw_rect(Rect2(at+Vector2(-2,9),Vector2(4,12)), Color("fffac4"))
	c.draw_rect(Rect2(at+Vector2(-9,4),Vector2(18,2)), EDGE)
	c.draw_rect(Rect2(at+Vector2(-7,25),Vector2(14,2)), EDGE)
	for side in [-1,1]:
		c.draw_rect(Rect2(at+Vector2(side*5,8),Vector2(1,15)),WOOD)
		c.draw_line(at+Vector2(side*9,4),at-Vector2(0,3),INK,3)
		c.draw_line(at+Vector2(side*8,3),at-Vector2(0,4),EDGE,1)
	c.draw_rect(Rect2(at+Vector2(-4,-4),Vector2(7,2)),SNOW)
	c.draw_rect(Rect2(at+Vector2(-2,28),Vector2(4,4)),EDGE)


static func _gate(c: CanvasItem, x: float, time: float, road: Texture2D) -> void:
	# The open arch frames the same pass as the first hunt.
	c.draw_texture_rect_region(road, Rect2(x-100,304,200,167),Rect2(770,172,545,454),Color("acc7e5"))
	Ground.draw_contact(c,Vector2(x,496),Vector2(384,28))
	c.draw_texture_rect(GATE, Rect2(x-192,116,384,384),false,Color("e0e4ff"))
	for side in [-1,1]:
		var post: float = x + 148 * side
		Ground.draw_pool(c,Vector2(post,372),82,Ground.AMBER,0.5+0.09*sin(time*3+side))
		Ground.draw_pool(c,Vector2(post,493),106,Ground.AMBER,0.42)


static func _drift(c: CanvasItem, p: Vector2) -> void:
	for x in range(-21,23,2):
		var h := roundf(4 + 3*cos(x*0.21) + sin(x*0.63))
		c.draw_rect(Rect2(p.x+x,p.y-h,2,h+2),Color("5e79a6"))
		c.draw_rect(Rect2(p.x+x,p.y-h,2,2),SNOW)


static func workplace(c: CanvasItem, index: int, p: Vector2) -> void:
	var off := -1 if index in [0,3] else 1
	var base := p + Vector2(off * (88 if index == 2 else 67),0)
	Ground.draw_contact(c,base,Vector2(67,12),0.6)
	if index == 2:
		# Cut ends and the split grain of the forge's fuel pile.
		for i in 6:
			var log_end := base + Vector2([-13,2,17,-5,10,2][i],[-6,-6,-6,-17,-17,-28][i])
			c.draw_circle(log_end,8,Color("382031"))
			c.draw_circle(log_end,7,Color("af5a30"))
			c.draw_circle(log_end,5,Color("c07b48"))
			c.draw_circle(log_end,2,WOOD)
			c.draw_rect(Rect2(log_end-Vector2(5,5),Vector2(6,1)),Color("edb06e"))
		return
	if index == 3:
		# A fletcher's rack against the training butt.
		for i in 6:
			var end := base + Vector2(-9+i*4,-5)
			var top := end - Vector2(12-i*4,42+posmod(i*7,16))
			c.draw_line(end,top,INK,4)
			c.draw_line(end,top,EDGE,2)
			c.draw_line(top,top.lerp(end,0.17),Color("a73536"),5)
			c.draw_line(top,top.lerp(end,0.09),SNOW,2)
	for i in 4:
		c.draw_rect(Rect2(base.x-19+i*9,base.y-26,10,26),INK)
		c.draw_rect(Rect2(base.x-17+i*9,base.y-24,7,22),WOOD)
		c.draw_rect(Rect2(base.x-17+i*9,base.y-21,1,16),EDGE)
	for y in [-25,-9]:
		c.draw_rect(Rect2(base.x-20,base.y+y,39,6),INK)
		c.draw_rect(Rect2(base.x-18,base.y+y+1,35,3),EDGE)
		for x in [-15,13]:
			c.draw_rect(Rect2(base.x+x,base.y+y+1,2,2),SNOW)
	if index != 3:
		_drift(c,base-Vector2(0,26))
	_drift(c,base+Vector2(12,0))


static func hearth(c: CanvasItem, x: float, time: float, restored: bool) -> void:
	if x < -70:
		return
	if restored:
		Ground.draw_pool(c,Vector2(x,446),154,Ground.AMBER,0.66)
	Ground.draw_contact(c,Vector2(x,505),Vector2(75,12),0.68)
	for side in [-1,1]:
		var leg := Vector2(x+side*17,504)
		c.draw_line(leg,Vector2(x+side*11,475),INK,8)
		c.draw_line(leg,Vector2(x+side*11,475),EDGE,3)
	for i in 3:
		c.draw_rect(Rect2(x-24+i,469+i*3,48-i*2,4),[INK,EDGE,WOOD][i])
	if not restored:
		_drift(c,Vector2(x,470))
		return
	for i in 5:
		c.draw_rect(Rect2(x-14+i,459+i*2,28-i*2,2),[FIRE,INK,EDGE,WOOD,INK][i])
	for j in 3:
		for k in 8:
			var t := fposmod(time*0.47+j*0.33+k*0.018,1.0)
			var at := Vector2(x+j*7-8+sin(t*9+j)*4,458-44*t)
			c.draw_rect(Rect2(at.round(),Vector2(3,2)),Color(SNOW,0.7*(1-t)))
