extends RefCounted
## One record per simulated flight. Up to three shafts share the same tip.
## The wakes are sampled backwards along the trajectory rather than drawn
## through the bow or through the next enemy.
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const ATLAS := preload(SET+"/missiles.png")
const WINGED := 8
const GILDED := 32
const PLUMES := preload(SET+"/fletching.png")
const Gleam := preload("gleam.gd")
const JADE := Color("49f6bf")
const SEA := Color("29aea8")
const ICE := Color("c6fff0")
const GOLD := Color("ffca61")
const HONEY := Color("ff872d")
const WHITE := Color("fffee1")
const LAVA := Color("ff4a2a")
const INK := Color("101123")
enum { ARROW, CRITICAL, CHAIN, VOLLEY, BOLT, EYE }


## Returning groups can follow the same path hundreds of thousands of
## times. Keep one full shaft per approach and one full arc per turn.
## Fresh shots from the bow and transfers to another foe always render.
class ReturnPaths:
	var _groups := {}
	var _tracks: Array[Vector3i] = []

	func prepare(arrows: Array, tick: int) -> void:
		_groups.clear()
		_tracks.clear()
		if arrows.size()<2:
			return
		for i in arrows.size():
			var arrow: Dictionary = arrows[i]
			if not arrow.has("contact") or arrow.origin==arrow.contact or arrow.get("redirect",false):
				_tracks.append(Vector3i.ZERO)
				continue
			var side := 1 if arrow.origin>arrow.contact else -1
			var key := Vector3i(arrow.target,side,1 if arrow.start>tick else 0)
			_tracks.append(key)
			if not _groups.has(key):
				_groups[key] = i
				continue
			var lead: Dictionary = arrows[_groups[key]]
			if arrow.start<lead.start or (arrow.start==lead.start and arrow.count>lead.count):
				_groups[key] = i

	func secondary(i: int) -> bool:
		return not _tracks.is_empty() and _groups.get(_tracks[i],i)!=i


static func stamp(c: CanvasItem, type: int, tip: Vector2, heading: Vector2, pixels: float, tint := Color.WHITE) -> void:
	# The drawn tip stays at the simulation point for either facing.
	c.draw_set_transform(tip.round(),heading.angle(),Vector2.ONE*pixels)
	c.draw_texture_rect_region(ATLAS,Rect2(-31,-6,32,12),Rect2(0,12*type,32,12),tint)
	c.draw_set_transform(Vector2.ZERO)


## A returning cluster eventually reads as one arrow. Keep its tip
## on the same trajectory as every other shaft, regardless of scale.
static func _fletching(c: CanvasItem, tip: Vector2, direction: Vector2, count: int, age: int) -> void:
	var phase := absi(posmod(age,6)-3)
	var scale := 2.0 if count>=GILDED else 1.6
	c.draw_set_transform(tip,direction.angle(),Vector2(scale,-scale if direction.x<0 else scale))
	c.draw_texture_rect_region(PLUMES,Rect2(-47,-16,48,33),Rect2(phase*48,33 if count>=GILDED else 0,48,33))
	c.draw_set_transform(Vector2.ZERO)


static func position(start: Vector2, end: Vector2, lift: float, u: float) -> Vector2:
	return start.lerp(end,u)-Vector2(0,4*lift*u*(1-u))


static func tangent(start: Vector2, end: Vector2, lift: float, u: float, direction: int) -> Vector2:
	var v := end-start-Vector2(0,4*lift*(1-2*u))
	return v.normalized() if v.length_squared()>1.0 else Vector2(direction,0)


static func arrow(c: CanvasItem, start: Vector2, end: Vector2, progress: float, dir: int,
		critical: bool, count: int, age: int, first: bool, secondary := false) -> void:
	var lift := minf(32.0,absf(end.x-start.x)*0.061)
	var tip := position(start,end,lift,progress).round()
	if tip.x < -188 or tip.x > 1468:
		return
	var direction := Vector2(dir,0) if first and age==0 else tangent(start,end,lift,progress,dir)
	var side := direction.orthogonal()
	var rank := 3 if count>=16 else 2 if count>=4 else 1 if count>1 else 0
	var child := not first or rank>0
	var edge := JADE if child else GOLD if critical else HONEY
	var light := ICE if child else WHITE if critical else GOLD
	if secondary:
		c.draw_line(tip-direction*27,tip,Color(edge,.54),3.)
		c.draw_line(tip-direction*14,tip,light,1.)
		Gleam.star(c,tip,13 if rank else 8,light)
		return
	var radius := 48.0+10*rank+(19 if critical else 0)
	# One solid, bright core for the shaft that will make contact.
	var length := start.distance_to(end)
	var extent := minf(length*progress,98+28*rank+(32 if critical else 0))
	if extent>2:
		var trail := minf(progress,extent/maxf(1,length))
		_ribbon(c,start,end,lift,progress,trail,edge,rank,age,0)
		if rank>=2:
			for hand in [-1,1]:
				_ribbon(c,start,end,lift,progress,trail,JADE if hand>0 else Color("56cfff"),rank,age,hand)
	Gleam.glow(c,tip-direction*6,radius,Color(edge,0.60 if rank or critical else 0.4))
	if rank>0 and count<WINGED:
		for i in mini(count-1,2):
			var signum := 1 if i==0 else -1
			var fan := (8+rank*2)*signum
			var following := tip-direction*(14+9*i)+side*fan
			stamp(c,CHAIN,following,direction.rotated(-0.09*signum),1.1,Color(0.86,1.0,1.0,0.84))
	var shape := CHAIN if child else CRITICAL if critical else ARROW
	if count>=WINGED:
		_fletching(c,tip,direction,count,age)
	else:
		stamp(c,shape,tip,direction,1.5 if first and age==0 else 1.75)
	var spark := tip-direction*3
	if critical or rank>=2:
		Gleam.draw(c,Gleam.RAY,spark,24+6*rank,39+5*rank,WHITE)
	else:
		Gleam.star(c,spark,15,light)
	if age==0 and first:
		Gleam.star(c,tip,25,WHITE)

static func _ribbon(c: CanvasItem, start: Vector2, end: Vector2, lift: float, u: float,
		span: float, tint: Color, rank: int, age: int, twist: int) -> void:
	var last := position(start,end,lift,u).round()
	var pieces := clampi(ceili(span*start.distance_to(end)/6.0),3,27)
	for i in range(1,pieces+1):
		var f := float(i)/pieces
		var t := u-span*f
		var p := position(start,end,lift,t)
		var glow := sqrt(1.0-f+0.02)
		if twist!=0:
			var side := tangent(start,end,lift,t,1).orthogonal()
			p += side*(sin(f*TAU*1.27-age*0.54)*(8+rank*3)*sin(f*PI)*twist)
		p = p.round()
		var thick := 3+rank*0.5 if twist else 7+rank*1.5
		if twist == 0:
			c.draw_line(p,last,Color(INK,0.45*glow),thick+2)
		c.draw_line(p,last,Color(tint,0.32*glow),thick+5)
		c.draw_line(p,last,Color(tint,glow*0.91),1+glow*thick*0.55)
		if twist==0 and rank==0:
			c.draw_line(p,last,Color(ICE if tint==JADE else GOLD,0.94*glow),2)
		if twist==0 and i%4==0:
			var speck := p+Vector2(0,8*sin(age+i)*f)
			Gleam.star(c,speck,12+rank*3,Color(WHITE,glow))
		last = p


## Make room for a larger fan above the hood when a chain comes back.
## The same spot ends the return arc and starts the next active flight.
static func return_height(count: int) -> float:
	if count>=GILDED: return 172.0
	if count>=WINGED: return 161.0
	return 144.0 if count>=2 else 131.0


## Complete the turn exactly as the next shaft starts its first step.
## A short link to a different target lifts from the impact point. A
## second pass at the same target needs the full sweep back to its origin.
static func turn_progress(age: int, duration: int, fraction: float) -> float:
	return clampf(1.0+(age+fraction)/maxf(1.0,duration),0.0,1.0)


static func relay(c: CanvasItem, start: Vector2, end: Vector2, u: float, side: int, split: bool) -> void:
	var rise := 1.0-pow(1.0-u,2)
	var where := start.lerp(end,rise)
	var curl := sin(u*PI)
	where.x -= side*9*curl
	Gleam.glow(c,where,45+18*u,Color(JADE,0.6))
	for i in [-1,1]:
		var point := where+Vector2(i*(5+curl*9),6+curl*13-i*6)
		c.draw_line(start,point,Color(SEA,0.6*curl),2)
		c.draw_line(point,where,Color(JADE,0.7*curl),2)
		Gleam.star(c,point,10+4*u,Color(ICE,curl))
	for i in [-1,1] if split else [0]:
		var gem := where+Vector2(0,i*(3+6*u))
		Gleam.draw(c,Gleam.RUNE,gem,27,24,INK)
		Gleam.draw(c,Gleam.RUNE,gem,21,18,ICE)


# The unarmed leg has a hollow point and a fine, translucent arc. Its tip
# reaches the other end on the tick the next active shaft is released.
static func returning(c: CanvasItem, start: Vector2, end: Vector2, u: float, age: int, secondary := false) -> void:
	var lift := minf(89.0,start.distance_to(end)*0.22)
	var pieces := clampi(ceili(start.distance_to(end)/10.0),9,62)
	var fade := 1.0 if age<0 else 0.76 if age==0 else 0.43 if age==1 else 0.19
	if secondary:
		var point := position(start,end,lift,u).round()
		Gleam.draw(c,Gleam.RUNE,point,12,11,Color(JADE,fade*.75))
		return
	var prev := start
	for i in range(1,pieces+1):
		var f := float(i)/pieces
		var t := u*f
		var p := position(start,end,lift,t).round()
		var alpha := fade*(0.10+f*f*0.79)
		c.draw_line(prev,p,Color(SEA,alpha*0.32),8)
		c.draw_line(prev,p,Color(JADE,alpha),3)
		if i%6==0:
			Gleam.star(c,p-Vector2(0,3),9,Color(ICE,alpha))
		prev = p
	Gleam.glow(c,prev,46,Color(JADE,0.55*fade))
	if age<0:
		Gleam.draw(c,Gleam.RUNE,prev,27,23,INK)
		Gleam.draw(c,Gleam.RUNE,prev,20,18,ICE)
	else:
		Gleam.draw(c,Gleam.RUNE,prev,26+age*10,23+age*8,Color(JADE,fade))
		Gleam.star(c,prev,28,Color(ICE,fade))


static func fan(c: CanvasItem, origin: Vector2, dest: Vector2, u: float, lift := 84.0) -> void:
	var tip := position(origin,dest,lift,u)
	var direction := tangent(origin,dest,lift,u,1)
	var trail := minf(u,96.0/maxf(1,origin.distance_to(dest)))
	_ribbon(c,origin,dest,lift,u,trail,LAVA,1,0,0)
	Gleam.glow(c,tip,61,Color(LAVA,0.72))
	if u>0:
		stamp(c,BOLT,tip,direction,1.27)
	Gleam.star(c,tip,19,WHITE)


static func point_blank(c: CanvasItem, start: Vector2, at: Vector2, u: float) -> void:
	var fade := 1.0-u
	var line := (at-start).normalized()
	if start.distance_to(at)>9.0:
		c.draw_line(start,at,Color(HONEY,0.45*fade),8)
		c.draw_line(start,at,Color(GOLD,fade),3)
		stamp(c,ARROW,at,line,minf(1.5,start.distance_to(at)/29),Color(WHITE,fade))
	Gleam.glow(c,start,48,Color(GOLD,0.60*fade))


# Embroidered eye on a moving, marked target. The jade line is a duration
# gauge, while the brief closing wings confirm a fresh cast.
static func mark(c: CanvasItem, feet: Vector2, height: float, remaining: float, time: float) -> void:
	var fade := 0.82+sin(time*25)*0.18 if remaining < 0.18 else 1.0
	var fresh := clampf((remaining-0.90)/0.1,0,1)
	var r := mini(65,roundi(height*0.42))
	var badge := feet-Vector2(0,23 if height>200 else 17)
	for hand in [-1,1]:
		var shoulder := badge+Vector2(hand*(r+fresh*38),-minf(65.0,height*0.32))
		var width := 12.0+fresh*10
		var points := PackedVector2Array([shoulder+Vector2(hand*width,-13),
			shoulder,shoulder+Vector2(hand*width,13)])
		c.draw_polyline(points,Color(INK,fade*0.9),6)
		c.draw_polyline(points,Color(JADE,fade),3)
		Gleam.star(c,shoulder,11+fresh*19,ICE)
	var glow := 64+fresh*24
	Gleam.draw(c,Gleam.LAMP,badge,88,56,Color(INK,fade))
	Gleam.draw(c,Gleam.LAMP,badge,glow,27,Color(SEA,fade*0.8))
	c.draw_texture_rect_region(ATLAS,Rect2(badge-Vector2(23,9),Vector2(48,18)),Rect2(0,EYE*12,32,12),Color(WHITE,fade))
	c.draw_rect(Rect2(badge+Vector2(-25,7),Vector2(50,5)),Color(INK,fade))
	c.draw_rect(Rect2(badge+Vector2(-24,8),Vector2(ceilf(48*remaining),2)),Color(JADE,fade))
	Gleam.star(c,badge,7+fresh*24,WHITE)



# Only the lavender feathers linger. The marked eye and its damage bonus
# have already ended, even when the Ranger can still follow this foe.
static func pursuit(c: CanvasItem, feet: Vector2, height: float, remaining: float) -> void:
	var wing := Color("c8b4ff",clampf(remaining*1.6,0,1))
	var focus := feet-Vector2(0,minf(height*0.4,90))
	for hand in [-1,1]:
		for i in 3:
			var offset := Vector2(hand*(mini(65,roundi(height*0.42))+i*4+roundf(12*(1-remaining))),-i*4)
			var p := focus + offset
			c.draw_rect(Rect2(p-Vector2(4,3),Vector2(9,8)),Color(INK,wing.a*0.75))
			c.draw_rect(Rect2(p-Vector2(3,2),Vector2(7,5)),wing)
