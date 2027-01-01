extends RefCounted
## Eruptions emerge through the paving. Reveal more above the ground
## without scaling the point of the crystal or sliding its contact shadow.
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const ATLAS := preload(SET+"/rifts.png")
const Gleam := preload("gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const HEIGHT := [56,28,51,62,36,54]
const BLUE := Color("61ceff")
const AQUA := Color("bafffb")
const EDGE := Color("e4feff")
const STEEL := Color("3184f0")
const ROCK := Color("ff6337")
const POISON := Color("bbf356")
enum { ICE, BANK, SHARD, LAVA, CRAG, VINE }


static func rise(c: CanvasItem, at: Vector2, id: int, scale: float, amount: float, flip: bool, alpha: float) -> void:
	var rows := roundi(clampf(amount,0.0,1.0)*HEIGHT[id])
	if rows<1 or alpha<=0.0:
		return
	var x := id%3*72
	var y: int = id/3*72 + 64 - HEIGHT[id]
	var size := Vector2(72*scale,roundf(rows*scale))
	var pos := (at-Vector2(size.x*0.5,size.y)).round()
	if flip:
		size.x = -size.x
	c.draw_texture_rect_region(ATLAS,Rect2(pos,size),Rect2(x,y,72,rows),Color(1,1,1,alpha))


static func _band(c: CanvasItem, feet: Vector2, radius: float, height: float, tint: Color) -> void:
	# A soft ellipse in perspective on the actual plane of contact.
	var arc := PackedVector2Array()
	for i in 49:
		arc.append((feet+Vector2.from_angle(i*TAU/48)*Vector2(radius,height)).snapped(Vector2(2,2)))
	c.draw_polyline(arc,Color(STEEL,0.68*tint.a),7.0)
	c.draw_polyline(arc,tint,2.0)


static func frost(c: CanvasItem, feet: Vector2, radius: float, t: float, seed: int) -> void:
	var expansion := 1.0-pow(maxf(0.0,1-t*1.63),3)
	var width := radius*expansion
	var fade := 1.0-smoothstep(0.50,1,t)
	# Magic takes effect at cast time. Both limits catch the light immediately.
	if t<0.46:
		Gleam.glow(c,feet-Vector2(0,66),184,Color(BLUE,0.52*fade))
		Gleam.draw(c,Gleam.RAY,feet-Vector2(0,66),117,160,Color(EDGE,1-t/0.46))
		Gleam.draw(c,Gleam.FLASH,feet-Vector2(0,2),radius*2,76,Color(EDGE,1-t/0.46))
	Gleam.draw(c,Gleam.LAMP,feet,2.1*width,158,Color(STEEL,0.55*fade))
	if width>8.0:
		_band(c,feet-Vector2(0,4),width,20*expansion,Color(AQUA,fade))
		_band(c,feet-Vector2(0,4),width*0.85,15*expansion,Color(BLUE,fade*0.76))
	for hand in [-1,1]:
		Gleam.star(c,feet+Vector2(hand*radius,-4),47,Color(AQUA,fade))
		var side := radius/380.0
		for i in 6:
			var dist: float = [55,132,188,247,293,342][i]*side
			var at := feet+Vector2(dist*hand,-3+((i*3)%5))
			var lag := (dist/radius)*0.34
			var stage := smoothstep(lag,lag+0.18,t)*(1-smoothstep(0.57+lag*0.40,1.0,t))
			if stage==0:
				continue
			var ice: int = [BANK,SHARD,ICE,BANK,SHARD,ICE][i]
			var factor: float = [1.0,1.5,1.25,1.5,2.0,1.75][i]
			Gleam.draw(c,Gleam.LAMP,at-Vector2(0,12),132,122,Color(BLUE,0.67*stage))
			rise(c,at,ice,factor,stage,hand<0,0.92*fade)
			var tip := at-Vector2(0,stage*HEIGHT[ice]*factor-3)
			Gleam.star(c,tip,17+stage*15,Color(EDGE,fade*stage))
		for i in 14:
			var v := fposmod(seed*0.033+i*0.6321,1.0)
			var distance: float = hand*(width*(0.12+0.88*v))
			var h := (51+v*76)*sin(t*PI)
			var p := feet+Vector2(distance,-h*(0.4+0.6*absf(sin(i*7.2))))
			Gleam.draw(c,Gleam.SHARD,p,14,18,Color(EDGE,fade*0.9))


static func frozen(c: CanvasItem, feet: Vector2, h: float, left: float, id: int) -> void:
	var thaw := smoothstep(0,0.23,left)
	var growth := 1-smoothstep(0.86,1,left)
	var progress := 0.20+thaw*growth*0.80
	Gleam.glow(c,feet-Vector2(0,31),113,Color(BLUE,thaw*0.54))
	rise(c,feet-Vector2(0,2),BANK,1.5,progress,id%2==0,thaw)
	rise(c,feet+Vector2(-32,-1),SHARD,1.0,progress,true,thaw)
	for j in 4:
		var x := 30*cos(id*3+j*4)
		var p := feet+Vector2(x,-h*fposmod(2.4*left+0.31*j,1))
		Gleam.star(c,p,14,Color(AQUA,thaw))


static func upheaval(c: CanvasItem, feet: Vector2, radius: float, t: float, kind: String, seed: int) -> void:
	var fade := 1.0-smoothstep(0.38,1.0,t)
	var poison := kind=="blight"
	var tint := POISON if poison else ROCK
	var high := kind in ["slam","lane"]
	var glow := 1.0-t
	Ground.draw_pool(c,feet,radius,tint,0.56*glow)
	Gleam.draw(c,Gleam.FLASH,feet,2*radius,45,Color(tint,fade))
	for side in [-1,1]:
		var at := feet+Vector2(side*radius*0.52,0)
		var id := VINE if poison else SHARD if kind=="fan" else LAVA if high else CRAG
		var scale := 1.0 if radius<62 else 1.5
		var u := (0.54+0.46*smoothstep(0,0.24,t))*(1.0-smoothstep(0.48,1,t))
		Gleam.glow(c,at-Vector2(0,20),129,Color(tint,0.83*fade))
		if kind!="fan":
			rise(c,at,id,scale,u,side<0,fade)
		for i in 9:
			var amount := fposmod(seed*0.256+i*0.612,1)
			var dist: float = side*radius*amount
			var y := (0.68+0.32*cos(33*i))*(111.0 if high else 75.0)
			var p := feet+Vector2(dist,-y*(0.25+t)*(1.22-t*t))
			Gleam.star(c,p,17-t*9,Color(EDGE if i%3==1 else tint,glow))
			Gleam.draw(c,Gleam.SHARD,p,10,(26 if high else 15)*glow,Color(tint,fade))
	if high:
		var width := 2.0 if radius>83 else 1.25
		rise(c,feet,CRAG,width,fade,false,fade)
		Gleam.draw(c,Gleam.RAY,feet-Vector2(0,57),97*fade,168,Color("ffc277",glow))


# A resonant lane starts at its full width. Prism sends ruby feathers skyward.
# Hush raises a stack of harmonics. Neither uses the blue of an interval beam.
static func resonate(c: CanvasItem, feet: Vector2, radius: float, t: float,
		prism: bool, seed: int) -> void:
	var rise_amount := 1.0-pow(1.0-t,3)
	var fade := 1.0-smoothstep(0.35,1.0,t)
	var tint := Color("ff5279") if prism else Color("dc72ff")
	var hot := Color("fff2c1") if prism else Color("ffdbf8")
	var low := Color("871348") if prism else Color("762ac0")
	var width := 2*radius
	Ground.draw_pool(c,feet,radius,tint,.58*fade)
	Gleam.draw(c,Gleam.FLASH,feet,width,53,Color(hot,fade))
	Gleam.draw(c,Gleam.LAMP,feet-Vector2(0,48),width*1.56,183,Color(tint,.60*fade))
	if prism:
		for i in 7:
			var lean := float(i-3)/3
			var x := lean*radius
			var start := feet+Vector2(x*.64,-16*t*t)
			var distance := .52+.48*fposmod(seed*0.27+13.95*i,1)
			var h := distance*(28+rise_amount*112)*(1.-absf(lean)*.21)
			var tip := feet+Vector2(x,-h-21*t)
			var edge := start.lerp(tip,.37)
			var girth := Vector2(8*(1.-t*.68),0)
			var points := PackedVector2Array([start,edge-girth,tip,edge+girth])
			c.draw_colored_polygon(points,Color(low,fade))
			c.draw_colored_polygon(PackedVector2Array([edge-girth,tip,edge]),Color(tint,fade))
			c.draw_line(edge-girth,tip,Color(hot,fade),2)
			c.draw_line(start,edge+girth,Color(tint,fade),2)
			Gleam.star(c,tip,16,Color(hot,fade))
	else:
		for i in 3:
			var u := (i+1.0)/3
			var pos := feet-Vector2(0,u*(19+rise_amount*87))
			var band := Vector2(radius*(1.-.42*u+.24*t),8+u*6)
			var arc := PackedVector2Array()
			for j in 33:
				arc.append((pos+Vector2.from_angle(j*TAU/32.)*band).snapped(Vector2(2,2)))
			c.draw_polyline(arc,Color(low,fade*.68),8)
			c.draw_polyline(arc,Color(hot if i==0 else tint,fade),3)
			Gleam.star(c,pos-Vector2(band.x,0),19,Color(hot,fade))
			Gleam.star(c,pos+Vector2(band.x,0),19,Color(hot,fade))
		Gleam.draw(c,Gleam.RAY,feet-Vector2(0,44),69*fade,162,Color(hot,fade))
	Gleam.star(c,feet-Vector2(0,21),67*(1.-t),Color(hot,fade))
