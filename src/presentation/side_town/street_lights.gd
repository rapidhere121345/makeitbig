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
				_pennant(c, drop, sway)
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
		_standard(c, Vector2(x,130), time)
		Ground.draw_contact(c,Vector2(x,481),Vector2(78,11),0.6)
		for row in 3:
			var w := 12+row*4
			var y := 454+row*9
			c.draw_rect(Rect2(x-w,y,w*2,10),INK)
			c.draw_rect(Rect2(x-w+2,y+1,w*2-4,7),Color("464359"))
			c.draw_rect(Rect2(x-w+2,y+1,w,6),Color("736575"))
			c.draw_rect(Rect2(x-w+1,y,w+5,2),Color("8b9ab7"))
		_drift(c,Vector2(x-17,480))
	if exit_x-scroll < 1472:
		_gate(c, roundf(exit_x-scroll), time, road)


# The lamp wires end in carved brackets. Snow catches on the upper
# edges and the cloth moves independently of the post when walking past.
static func _standard(c: CanvasItem, at: Vector2, time: float) -> void:
	for side in [-1,1]:
		var arm := at + Vector2(32 * side,12)
		var foot := at + Vector2(4 * side,39)
		c.draw_line(foot,arm,INK,8)
		c.draw_line(foot,arm,WOOD,5)
		c.draw_line(foot-Vector2(0,2),arm-Vector2(0,2),EDGE,2)
		c.draw_rect(Rect2(arm-Vector2(5,5),Vector2(10,14)),INK)
		c.draw_rect(Rect2(arm-Vector2(3,3),Vector2(6,9)),EDGE)
		c.draw_rect(Rect2(arm-Vector2(2,3),Vector2(4,3)),FIRE)
	c.draw_rect(Rect2(at-Vector2(38,1),Vector2(76,14)),INK)
	c.draw_rect(Rect2(at+Vector2(-36,2),Vector2(72,8)),WOOD)
	c.draw_rect(Rect2(at+Vector2(-36,2),Vector2(72,2)),EDGE)
	# Broken snow over a dark eave, with the lit face towards the west.
	for i in 21:
		var left := at.x - 42 + i*4
		var rise := 3 + 2*mini(7,mini(i,20-i)) + (2 if i in [2,7,8,13,19] else 0)
		var edge := 2 if i in [0,1,6,7,12,16,17,20] else 0
		c.draw_rect(Rect2(left,at.y-rise-2,4,rise+6), INK)
		c.draw_rect(Rect2(left,at.y-rise,4,rise+edge), Color("4b6b98"))
		c.draw_rect(Rect2(left,at.y-rise,4,roundf(rise*0.66)), Color("91b3df"))
		c.draw_rect(Rect2(left,at.y-rise,4,3 if i < 10 else 2), SNOW)
	for x in [-34,-28,22,26]:
		var tip := at + Vector2(x,1)
		c.draw_rect(Rect2(tip,Vector2(2,5 if x%3 else 10)),Color("a0c4ea"))
	# Gilded selvedge, split hem and a silver fir stitched in the centre.
	for row in 46:
		var u := row / 46.0
		var shift := 2 * roundf(4 * u * u * sin(1.9*time + u*2))
		var left := at.x - 17 + shift
		var y := at.y + 11 + 2*row
		var hem := maxi(0, row-38)*2
		for side in [0,1]:
			var start := left if side == 0 else left+17+hem
			c.draw_rect(Rect2(start,y,17-hem,2), INK)
			c.draw_rect(Rect2(start+2,y,maxi(0,13-hem),2), Color("91283a") if side==0 else Color("641e36"))
			if row < 43:
				c.draw_rect(Rect2(left+4+side*24,y,2,2), EDGE)
		if row < 39:
			c.draw_rect(Rect2(left+6,y,2,2), Color("bd4841"))
			c.draw_rect(Rect2(left+25,y,2,2), Color("491730"))
		if row >= 9 and row < 29:
			var w := mini(9, 1 + (row-9)%7 + (row-9)/7)
			c.draw_rect(Rect2(left+17-w,y,2*w,2), SNOW if row%7 < 5 else Color("79a0ba"))
		if row in [29,30,31]:
			c.draw_rect(Rect2(left+16,y,2,2), SNOW)
		if row in [5,6,7,34,35,36]:
			var width := 3 if row in [6,35] else 1
			c.draw_rect(Rect2(left+17-width,y,width*2,2), FIRE)
	for side in [-1,1]:
		c.draw_rect(Rect2(at+Vector2(side*12-2,6),Vector2(4,10)),EDGE)
		c.draw_rect(Rect2(at+Vector2(side*12-2,6),Vector2(4,3)),FIRE)


static func _pennant(c: CanvasItem, drop: Vector2, sway: float) -> void:
	for j in 12:
		var shift := roundf(sin(sway+j*0.18)*j*0.45)
		var w := 10 - maxi(0,j-7)*2
		var y := drop.y + 2*j
		var x := drop.x + shift
		c.draw_rect(Rect2(x-w,y,w*2,2),INK)
		c.draw_rect(Rect2(x-w+2,y,w*2-4,2),EDGE if j in [0,8] else Color("92293a"))
		if j in [3,4,5,6]:
			var stripe := 3 if j in [4,5] else 1
			c.draw_rect(Rect2(x-stripe,y,stripe*2,2),Color("ffd186"))


static func _lamp(c: CanvasItem, at: Vector2, time: float) -> void:
	var center := at+Vector2(0,12)
	Ground.draw_pool(c,center,96,Ground.AMBER,0.18+0.08*sin(time*3))
	Ground.draw_pool(c,center,63,Ground.AMBER,0.22+0.06*sin(time*3))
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


# Broken reflections across the paving, with a slower pulse at the proxy.
static func _work_light(c: CanvasItem, p: Vector2, forge: bool, time: float) -> void:
	var hue := FIRE if forge else Color("62efff")
	var pulse := 0.5 + 0.5*sin(time * (7.0 if forge else 2.2))
	var centre := p - Vector2(0,63 if forge else 107)
	Ground.draw_pool(c,centre,104+12*pulse,hue,0.14+0.1*pulse)
	for i in 19:
		var offset := Vector2(posmod(i*29,99)-50, posmod(i*7,22)+1)
		var opacity := (0.22 + 0.1*sin(time*3+i)) * (1.0-absf(offset.x)/54)
		c.draw_rect(Rect2(p+offset,Vector2(6+i%12,2)), Color(hue,opacity))
	for i in 14:
		var t := fposmod(time * (0.51 if forge else 0.29) + i * 0.31, 1.0)
		var drift := sin(time*1.7+i*4.1)
		var spark := centre + Vector2(drift*(14+t*25), -t*114)
		if not forge:
			spark.x += 26 if drift > 0 else -26
		c.draw_rect(Rect2(spark.round(),Vector2(2,4)), Color(hue,sin(PI*t)))
	if forge:
		# Layer small puffs behind the interaction marker above the chimney.
		for i in 9:
			var t := fposmod(time * 0.39 + i / 9.0, 1.0)
			var smoke := p + Vector2(-2 + 64*t*t + 9*sin(7*t+time), -190 - t*118)
			var r := roundf(7+t*15)
			for j in range(-2,3):
				var w := r - absf(j)*r*0.2
				c.draw_rect(Rect2((smoke+Vector2(-w,j*r*0.35)).round(),Vector2(w*2,ceilf(r*0.35))), Color("bbc7de",0.19*(1-t)))


static func workplace(c: CanvasItem, index: int, p: Vector2, time: float) -> void:
	if index in [2,4]:
		_work_light(c,p,index==2,time)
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
