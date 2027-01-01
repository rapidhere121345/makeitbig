extends RefCounted
## The warning and the red impact line use the exact same width. The
## material above it belongs to the site, even when the attack is shared.
const Path := preload("res://src/systems/spire_path.gd")
const Set := preload("res://src/presentation/art/art_sets.gd")
const Gleam := preload("gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const STRIKES := preload(Set.NORTHSTAR_V01+"/breaches.png")
const TINT := [Color("59ffad"),Color("ff6b59"),Color("ff6626"),
	Color("58cfff"),Color("ffcc41"),Color("c57aff")]
const LIGHT := [Color("fffbce"),Color("ffea8e"),Color("fff8b9"),
	Color("efffff"),Color("e4ffb1"),Color("ffd8ff")]
const CELL := Vector2(104,112)
const FOOT := Vector2(52,104)


static func breach(c: CanvasItem, where: Vector2, radius: float, t: float, place: String, seed: int) -> void:
	var idx := Path.ROADS.find(place)
	var tint: Color = TINT[idx]
	var edge: Color = LIGHT[idx]
	var wide := radius>80.
	var life := 1.-smoothstep(.36,1.,t)
	var height := (.53+.47*smoothstep(0.,.28,t))*(1.-smoothstep(.43,1.,t))
	Ground.draw_pool(c,where,radius,tint,.64*life)
	Gleam.draw(c,Gleam.FLASH,where,2.*radius,28,Color(edge,life))
	for sign_x in [-1,1]:
		var at := where+Vector2(sign_x*radius*.66,0)
		_lift(c,at,idx,.89 if wide else .62,height*.84,sign_x>0,life)
		Gleam.glow(c,at-Vector2(0,38),116,Color(tint,life*.53))
		for i in 6:
			var unit := fposmod(i*.372+seed*.082,1.)
			var dx: float = sign_x*radius*(.2+unit*.8)
			var y := (66.+52*sin(i*23.))*(t+.21)*(1.33-t*t)
			var spark := (where+Vector2(dx,-y)).round()
			Gleam.star(c,spark,(1.-t)*15,edge)
			if place=="archive":
				c.draw_rect(Rect2(spark,Vector2(5,3)),Color(edge,life))
			else:
				Gleam.draw(c,Gleam.SHARD,spark,7,22*life,Color(tint,life))
	_lift(c,where,idx,1.84 if wide else 1.46,height,false,life)
	Gleam.draw(c,Gleam.RAY,where-Vector2(0,58),69*life,157,Color(edge,.6*life))
	Gleam.star(c,where-Vector2(0,19+height*64),33*(1.-t),edge)
	c.draw_rect(Rect2(where.x-radius,where.y-2,radius*2,5),Color("570d31",life*.88))
	c.draw_rect(Rect2(where.x-radius,where.y-1,radius*2,2),Color("ff6347",life))
	for x in [where.x-radius,where.x+radius]:
		c.draw_rect(Rect2(x-1,where.y-8,3,13),Color("ff764b",life))


static func _lift(c: CanvasItem, foot: Vector2, idx: int, scale: float, amount: float, flip: bool, opacity: float) -> void:
	if amount<=0 or opacity<=0:
		return
	var at := Vector2(idx%3,idx/3)*CELL
	var revealed := ceilf(FOOT.y*amount)
	var offset := FOOT.y-revealed
	var src := Rect2(at,Vector2(CELL.x,revealed))
	var pos := (foot-(FOOT-Vector2(0,offset))*scale).round()
	var extent := (src.size*scale).round()
	if flip:
		extent.x *= -1
	c.draw_texture_rect_region(STRIKES,Rect2(pos,extent),src,Color(1.,1.,1.,opacity))
