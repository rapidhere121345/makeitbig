extends RefCounted
## Street furniture drawn in town coordinates, behind the usable stalls.
const Deliveries := preload("deliveries.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const Art := preload("res://src/presentation/art/art_sets.gd")
const PARTS := preload(Art.NORTHSTAR_V01 + "/fittings.png")
enum Piece { LAMP, STANDARD, PENNANT, LOGS, CRATE, ARROWS, STOOL, BLANKET, SUPPER }
const GATE := preload("res://art/production/p1/side_world_v01/east_gate.png")
const INK := Color("181629")
const WOOD := Color("643833")
const EDGE := Color("b87848")
const SNOW := Color("c5e4ff")
const FIRE := Color("ffbe54")


static func draw(c: CanvasItem, scroll: float, time: float, exit_x: float, road: Texture2D) -> void:
	# Light the ends of the lane, leaving the view to the tower clear.
	for span in [Vector2(-70, 326), Vector2(1452, exit_x-94)]:
		if span.y < scroll or span.x > scroll + 1280:
			continue
		var line := PackedVector2Array()
		for i in 65:
			var u := i / 64.0
			var point := Vector2(lerpf(span.x,span.y,u)-scroll, 164 + (136 if span.x > 0 else 116)*u*(1-u) + (75*u*u if span.x > 0 else 0)).round()
			line.append(point)
		c.draw_polyline(line, Color("202234d0"), 2)
		c.draw_polyline(line, Color("967057a0"), 1)
		for i in range(4, 64, 8 if span.x > 0 else 16):
			var sway := time * 1.4 + line[i].x * 0.012 + scroll * 0.012
			var pivot := line[i]
			var drop := pivot + Vector2(roundf(3*sin(sway)), 11 if i % 16 == 4 else 17)
			c.draw_line(pivot,drop,INK,2)
			if i % 16 == 4:
				_lamp(c, drop, sway)
			else:
				_piece(c, Piece.PENNANT, drop)
	for post in [326,1452]:
		var x := roundf(post-scroll)
		if x < -40 or x > 1320:
			continue
		c.draw_rect(Rect2(x-6,156,12,324),Color("242238"))
		c.draw_rect(Rect2(x-4,156,7,322),Color("563a40"))
		c.draw_rect(Rect2(x-4,156,2,321),Color("98644d"))
		for j in 21:
			var y := 158 + (j*43)%266
			c.draw_rect(Rect2(x-2+j%4,y,1,6+j%10), Color("302639"))
		for y in [155,176,411,447]:
			c.draw_rect(Rect2(x-9,y,18,7),INK)
			c.draw_rect(Rect2(x-8,y,16,2),EDGE)
		_piece(c, Piece.STANDARD, Vector2(x,146))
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


# The upper row hangs by its top edge. All other sprites are foot-pinned.
static func _piece(c: CanvasItem, piece: Piece, at: Vector2, tint := Color.WHITE) -> void:
	var span := Vector2(104,108)
	var offset := Vector2(12,0 if piece<3 else 20)
	var uv := Vector2(128*(piece%3),128*(piece/3))+offset
	var corner := at.round()-Vector2(span.x/2,0 if piece<3 else span.y)
	c.draw_texture_rect_region(PARTS,Rect2(corner,span),Rect2(uv,span),tint)


static func _lamp(c: CanvasItem, at: Vector2, time: float) -> void:
	var center := at+Vector2(0,27)
	_piece(c,Piece.LAMP,at)
	Ground.draw_pool(c,center,96,Ground.AMBER,0.18+0.08*sin(time*3))
	Ground.draw_pool(c,center,42,Ground.AMBER,0.21+0.06*sin(time*3))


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
		_piece(c,Piece.LOGS,base,Color("fff0dd"))
	elif index == 3:
		_piece(c,Piece.ARROWS,base)
	else:
		_piece(c,Piece.CRATE,base,Color("ced9ec"))


static func hearth(c: CanvasItem, x: float, time: float, restored: bool) -> void:
	if x < -70:
		return
	if restored:
		Ground.draw_pool(c,Vector2(x,446),154,Ground.AMBER,0.66)
	Ground.draw_contact(c,Vector2(x,505),Vector2(75,12),0.68)
	var foot := Vector2(x,505)
	_piece(c,Piece.BLANKET if restored else Piece.STOOL,foot)
	if not restored:
		return
	_piece(c,Piece.SUPPER,foot-Vector2(0,36))
	for j in 3:
		for k in 8:
			var t := fposmod(time*0.47+j*0.33+k*0.018,1.0)
			var at := Vector2(x+j*7-8+sin(t*9+j)*4,454-48*t)
			c.draw_rect(Rect2(at.round(),Vector2(3,2)),Color(SNOW,0.7*(1-t)))


# Deliveries and the heat main are fixed to the paving.
static func district(c: CanvasItem, scroll: float, time: float, stage: int) -> void:
	Deliveries.below(c,scroll,time,stage)
	if stage == 0:
		return
	for x in [298,943,1310,2162]:
		if x-scroll < -72 or x-scroll > 1352:
			continue
		var base := Vector2(roundf(x-scroll),478)
		Ground.draw_contact(c,base,Vector2(86,9),0.5)
		if stage > 1:
			_piece(c,Piece.CRATE,base+Vector2(14,-1),Color("b6c3db"))
		_piece(c,Piece.LOGS,base-Vector2(9,-5),Color("cddaf3"))
	if stage == 4:
		Deliveries.festival(c,scroll,time)


# The shop cat walks back from the wood pile as the street warms. Its
# destination in the ending is the stool Mira kept by the hall door.
const TABBY := preload(Art.NORTHSTAR_V01+"/shop_cat.png")


static func shop_cat(c: CanvasItem,scroll: float,time: float,warmth: int,hero_x: float) -> void:
	var low: int = [531,309,257,230,142][warmth]
	var period := fposmod(time,19.0)
	var amount := smoothstep(1.5,5.0,period)-smoothstep(9.0,12.5,period)
	var stride := 216 if warmth<4 else 96
	var distance := roundi(amount*stride)
	var x := low + distance
	if x-scroll < -40 or x-scroll > 1320:
		return
	var walking := distance>0 and distance<stride
	var dir := 1 if hero_x>x else -1
	var at := Vector2(roundf(x-scroll),531)
	var row := 1
	var frame := floori(time*5.0)%12
	if walking:
		dir = 1 if period<8 else -1
		# Two street pixels per step frame, even as she slows.
		frame = (distance if dir>0 else stride-distance)/2%12
		row = 0
	else:
		var rest := 1.1-period if period<5.0 else period-13.0
		if distance>0:
			rest = minf(period-5.55,8.6-period)
		if rest>=0.4:
			row = 2
		elif rest>0.0:
			row = 3
			frame = mini(11,floori(rest*30))
	Ground.draw_contact(c,at,Vector2(37 if row==2 else 49,8),0.66)
	c.draw_texture_rect_region(TABBY,Rect2(at-Vector2(32,38),Vector2(64*dir,40)),
		Rect2(64*frame,40*row,64,40),Color("e4e6fa").lerp(Color("ffeddc"),warmth/4.0))
