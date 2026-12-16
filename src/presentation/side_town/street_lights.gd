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
		c.draw_polyline(line, INK, 4)
		c.draw_polyline(line, Color("9d6643"), 1)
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
		c.draw_rect(Rect2(x-8,122,16,350),INK)
		c.draw_rect(Rect2(x-5,122,8,346),WOOD)
		c.draw_rect(Rect2(x-4,122,2,342),EDGE)
		for y in [121,142,411,447]:
			c.draw_rect(Rect2(x-12,y,24,9),INK)
			c.draw_rect(Rect2(x-11,y,20,3),EDGE)
		c.draw_rect(Rect2(x-12,117,22,6),SNOW)
		c.draw_rect(Rect2(x-7,113,13,4),SNOW)
	# A few sparks rise from the working forge.
	for i in 14:
		var t := fposmod(time * 0.48 + i * 0.31, 1.0)
		var ember := Vector2(1200-scroll+sin(time*1.7+i*4.1)*t*43, 320-t*115)
		c.draw_rect(Rect2(ember.round(),Vector2(2,4)), Color(FIRE, 1-t))
	if exit_x-scroll < 1472:
		_gate(c, roundf(exit_x-scroll), time, road)


static func _lamp(c: CanvasItem, at: Vector2, time: float) -> void:
	var center := at+Vector2(0,12)
	Ground.draw_pool(c,center,63,Ground.AMBER,0.45+0.09*sin(time*3))
	for part in [Rect2(-6,0,12,30),Rect2(-10,5,20,20),Rect2(-12,4,24,4)]:
		c.draw_rect(Rect2(at+part.position,part.size), INK)
	c.draw_rect(Rect2(at+Vector2(-8,7),Vector2(16,16)), Color("d46022"))
	c.draw_rect(Rect2(at+Vector2(-5,8),Vector2(10,15)), FIRE)
	c.draw_rect(Rect2(at+Vector2(-2,9),Vector2(4,12)), Color("fffac4"))
	c.draw_rect(Rect2(at+Vector2(-9,4),Vector2(18,2)), EDGE)
	c.draw_rect(Rect2(at+Vector2(-7,25),Vector2(14,2)), EDGE)


static func _gate(c: CanvasItem, x: float, time: float, road: Texture2D) -> void:
	# The open arch frames the same pass as the first hunt.
	c.draw_texture_rect_region(road, Rect2(x-100,304,200,167),Rect2(770,172,545,454),Color("acc7e5"))
	Ground.draw_contact(c,Vector2(x,496),Vector2(384,28))
	c.draw_texture_rect(GATE, Rect2(x-192,116,384,384),false,Color("e0e4ff"))
	for side in [-1,1]:
		var post: float = x + 148 * side
		Ground.draw_pool(c,Vector2(post,372),82,Ground.AMBER,0.5+0.09*sin(time*3+side))
		Ground.draw_pool(c,Vector2(post,493),106,Ground.AMBER,0.42)
