extends RefCounted
## Procedural pixel combat VFX for the side field. Pure drawing: reads battle
## data passed in, never mutates it, and scatters with integer hashes (no RNG).
## Coordinates are in the 1280 × 720 combat stage; one world unit is 2 px.
const Flight := preload("res://src/presentation/side_combat/flight.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const OUTLINE := Color("181525")
const AMBER := Color("ffd58c")
const HOT := Color("ffb347")
const EMBER := Color("e8742c")
const WHITE := Color("fffcdb")
const RED := Color("ff7056")
const MINT := Color("70fbd4")
const TEAL := Color("4fe3d6")
const TEAL_LIGHT := Color("c8fff6")
const ICE := Color("9fe8ff")
const DEEP_ICE := Color("3a7bd5")


static func hash01(i: int, seed: int) -> float:
	var n := (i * 73856093) ^ (seed * 19349663) ^ 0x5bd1e995
	n = (n ^ (n >> 13)) * 1274126177
	return float(posmod(n ^ (n >> 16), 1000)) / 1000.0


static func px(c: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var s := maxf(roundf(size), 1.0)
	c.draw_rect(Rect2((center - Vector2(s, s) * 0.5).round(), Vector2(s, s)), color)


static func outlined_px(c: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	px(c, center, size + 4, Color(OUTLINE, color.a * 0.8))
	px(c, center, size, color)


## Thin directional splinters and a bow wave. A thousand arrows have the
## same particle cost as sixteen and the number carries the exact group.
static func arrow_hit(c: CanvasItem, at: Vector2, direction: int, count: int, critical: bool, t: float,
		seed: int, follow_up := false) -> void:
	var tier := 3 if count>=16 else (2 if count>=4 else (1 if count>=2 else 0))
	var chain := follow_up or tier > 0
	var hot := WHITE if critical else (TEAL_LIGHT if chain else AMBER)
	var edge := MINT if chain else HOT
	var core := 1.0-smoothstep(0.0,0.48,t)
	var power := 1.0+tier*0.28+(0.38 if critical else 0.0)
	var size := 53*power*(0.31+0.69*core)
	if core>0:
		Gleam.glow(c,at,1.83*size,Color(edge,0.78*core))
		Gleam.draw(c,Gleam.FLASH,at-Vector2(0.22*size*direction,0),1.76*size,21,Color(hot,core))
		Gleam.draw(c,Gleam.RAY if critical else Gleam.STAR,at,size*0.91,
			size*(1.26 if critical else 0.67),Color(WHITE,core))
	var fade := 1.0-smoothstep(0.28,1.0,t)
	if tier>=2:
		var wave := (14+t*41)*power
		var layers := [PackedVector2Array(),PackedVector2Array()]
		for i in range(2-ceili(wave),ceili(wave),2):
			var u := i/wave
			var x := roundf(at.x+direction*wave*(1.0-0.65*u*u))
			var y := roundf(at.y+i)
			var length := roundf((3+tier*2)*(1.0-u*u))
			layers[0].append(Vector2(x-direction*length,y))
			layers[0].append(Vector2(x,y))
			layers[1].append(Vector2(x-direction*0.27*length,y))
			layers[1].append(Vector2(x,y))
		c.draw_multiline(layers[0],Color(TEAL,0.46*fade),2)
		c.draw_multiline(layers[1],Color(TEAL_LIGHT,0.94*fade),2)
	for i in 7+tier*3:
		var angle := (hash01(i,seed)-0.5)*2.6
		var ray := Vector2(cos(angle)*direction,sin(angle))
		if i%4==0:
			ray.x *= -0.75
		var distance := (23+32*hash01(i+21,seed))*power
		var tip := at+ray*distance*(0.16+0.84*sqrt(t))+Vector2(0,26*t*t)
		_spark(c,tip,ray,(3+8*power)*(1.0-t),hot if i%3 else edge,fade,i%4==1)


static func _spark(c: CanvasItem, tip: Vector2, dir: Vector2, length: float,
		hue: Color, fade: float, lit: bool) -> void:
	var destination := tip.snapped(Vector2(2,2))
	var trail := (tip-dir*length).snapped(Vector2(2,2))
	if trail!=destination:
		c.draw_line(trail,destination,Color(hue,0.61*fade),2)
	if lit:
		Gleam.glow(c,destination,21,Color(hue,0.70*fade))
		Gleam.star(c,destination,10,Color(WHITE,fade))
	else:
		px(c,destination,3,Color(hue,fade))


## A ward catches a shot as a blue facet. An immortal Ranger answers a blow
## with a gold and jade echo. Flesh takes a short, warm flash instead.
static func impact(c: CanvasItem, kind: String, center: Vector2, t: float, seed: int) -> void:
	var tint := WHITE
	var guard := kind=="block"
	match kind:
		"hurt":
			tint = RED
		"immortal":
			_everlife(c,center,t,seed)
			return
		"block":
			tint = ICE
		"critical":
			tint = HOT
		"silence":
			tint = Color("d89bff")
	var fade := 1.0-smoothstep(0.17,0.90,t)
	var flash := 1.0-smoothstep(0.0,0.35,t)
	if guard:
		var side := 55.0+63*sqrt(t)
		Gleam.draw(c,Gleam.RUNE,center,side,side,Color(tint,fade))
		Gleam.draw(c,Gleam.RUNE,center,side-15,side-15,Color(WHITE,fade))
	Gleam.glow(c,center,109,Color(tint,0.81*flash))
	Gleam.draw(c,Gleam.RAY,center,74*flash,80*flash,Color(WHITE,0.83*flash))
	for i in 8:
		var ray := Vector2.from_angle(i*TAU/8+hash01(i,seed)*0.4)
		var speed := (72 if guard else 49)*(0.7+0.5*hash01(i+17,seed))
		var at := center+ray*speed*sqrt(t)+Vector2(0,30*t*(t-0.56))
		_spark(c,at,ray,12*fade,tint if i%2==0 else WHITE,fade,i%3==0)


# The ward catches on the rim. Preserve the face and the bow at impact.
static func _everlife(c: CanvasItem, mid: Vector2, t: float, seed: int) -> void:
	var alpha := 1.-smoothstep(.21,.87,t)
	var radius := 44.+28.*sqrt(t)
	for side in [-1,1]:
		var edge := PackedVector2Array()
		for j in 17:
			var a := lerpf(-1.08,.96,float(j)/16.)
			var p := Vector2(cos(a)*side*radius,sin(a)*63)
			edge.append((mid+p).snapped(Vector2(2,2)))
		c.draw_polyline(edge,Color("163444",alpha*.87),5)
		c.draw_polyline(edge,Color(MINT,alpha),2)
		var at := edge[8]
		Gleam.glow(c,at,81,Color(MINT,.67*alpha))
		Gleam.draw(c,Gleam.RUNE,at,13,21,Color(WHITE,alpha))
		for i in 5:
			var ray := Vector2(side,-.9+1.8*hash01(i+side,seed))
			var pos := at+ray*(12+42*sqrt(t))+Vector2(0,(i-2)*12)
			_spark(c,pos,ray,15*alpha,MINT,alpha,i==1)


## The central beam or press lands first. The light then breaks across the
## width already shown on the paving. No full-screen flash or solid wash.
static func hunt_impact(c: CanvasItem, kind: String, floor_at: Vector2, half_width: float, t: float, seed: int) -> void:
	var prism := kind == "prism"
	var tint := Color("6de3ff") if prism else HOT
	var fade := 1.0 - t
	var ground := floor_at - Vector2(0,3)
	Gleam.draw(c,Gleam.LAMP,ground,half_width*2.55,126,Color(tint,0.78*fade))
	if prism:
		var height := 236.0
		var p := ground - Vector2(0,height*0.5)
		Gleam.draw(c,Gleam.LAMP,p,94*fade,height*1.65,Color(tint,0.92*fade))
		c.draw_line(ground,ground-Vector2(0,height),Color("397dda",0.95*fade),23*fade)
		c.draw_line(ground,ground-Vector2(0,height),Color(tint,fade),13*fade)
		c.draw_line(ground,ground-Vector2(0,height),Color(WHITE,fade),6*fade)
		Gleam.draw(c,Gleam.RAY,ground,125*fade,162*fade,Color(WHITE,fade))
	else:
		for i in 5:
			var p := ground+Vector2((i-2)*24,0)
			Gleam.glow(c,p,66*fade,Color(HOT,fade))
			Gleam.star(c,p,41*fade,Color(WHITE,fade))
	Gleam.draw(c,Gleam.FLASH,ground,half_width*2.25,44,Color(WHITE,fade))
	for i in 18:
		var dir := (hash01(i,seed)-0.5)*2.0
		var v := 98+255*hash01(i+5,seed)
		var at := ground + Vector2(dir*half_width*(0.56+0.55*t),-(v*t-295*t*t))
		if at.y <= ground.y:
			if prism or i%3:
				Gleam.draw(c,Gleam.SHARD,at,15*fade,20*fade,Color(WHITE if i%2 else tint,fade))
				Gleam.glow(c,at,22,Color(tint,0.55*fade))
			else:
				outlined_px(c,at.round(),7,Color("765141",fade))
				px(c,at-Vector2(0,2),4,Color(AMBER,fade))


## Three lead arrows strike the primary target on the damage tick. The
## following rain has a fixed spread in the marked radius and no extra hits.
static func volley(c: CanvasItem, floor_at: Vector2, half_width: float, t: float, seed: int,
		height: float, side: int) -> void:
	var crimson := Color("ff4825")
	var sun := Color("ffd265")
	var contact := floor_at-Vector2(0,height)
	if t<0.37:
		var k := 1.0-t/0.37
		for i in [-1,0,1]:
			var dir := Vector2(side*0.26+i*0.06,1).normalized()
			var at := contact+Vector2(i*14,absf(i)*13)
			_streak(c,at,dir,minf(297.0,floor_at.y-height-108)*k,crimson,k)
			Flight.stamp(c,Flight.VOLLEY,at,dir,2,Color(WHITE,k))
		Gleam.draw(c,Gleam.RAY,contact,144*k,148*k,Color(WHITE,k))
		Gleam.glow(c,contact,157,Color(crimson,0.74*k))
	# Drop in alternating columns so there is never a solid curtain.
	for i in 14:
		var f := (i+0.18+0.64*hash01(i,seed))/14
		var x := roundf(floor_at.x+(f*2.0-1.0)*half_width)
		var delay := hash01(i+31,seed)*0.37
		var u := (t-delay)/0.31
		if u<0 or u>=1.92:
			continue
		var ground := Vector2(x,floor_at.y-4-2*(i%4))
		var pitch := Vector2(side*(0.21+0.11*hash01(i+42,seed)),1).normalized()
		if u<1:
			var p := (ground-pitch*(1-pow(u,1.5))*327).round()
			var alpha := smoothstep(0,0.12,u)
			_streak(c,p,pitch,82+27*u,crimson,alpha)
			Flight.stamp(c,Flight.VOLLEY,p,pitch,1.45,Color(WHITE,alpha))
			Gleam.star(c,p,17,Color(sun,alpha))
		else:
			var rest := u-1
			var fade := 1-smoothstep(0.23,0.92,rest)
			var point := pitch.rotated(0.16*sin(rest*23)*fade)
			Flight.stamp(c,Flight.VOLLEY,ground,point,1.14,Color(1,0.87,0.74,fade))
			var flash := 1-smoothstep(0,0.38,rest)
			Gleam.star(c,ground,24*flash,WHITE)
			Gleam.glow(c,ground,51*fade,Color(crimson,0.82*fade))
			for j in 3:
				var dust := ground+Vector2((j-1)*35.0*rest,-(16+j*3)*sin(rest*PI))
				Gleam.star(c,dust,9,Color(sun,fade))


static func _streak(c: CanvasItem, tip: Vector2, direction: Vector2, reach: float, tone: Color, alpha: float) -> void:
	if reach<2:
		return
	var tail := tip-direction*reach
	for j in 6:
		var p := tail.lerp(tip,j/6.0)
		var q := tail.lerp(tip,(j+1)/6.0)
		var fade := alpha*(0.14+j*0.15)
		c.draw_line(p,q,Color(tone,fade*0.31),11+j)
		c.draw_line(p,q,Color(tone,fade),3+j*0.75)
		c.draw_line(p,q,Color(WHITE,fade),2)
	Gleam.glow(c,tip-direction*7,52,Color(tone,alpha*0.71))


static func charge_wake(c: CanvasItem, feet: Vector2, direction: int, tick: int) -> void:
	var base := feet-Vector2(direction*26,4)
	Gleam.draw(c,Gleam.LAMP,base-Vector2(direction*36,0),162,33,Color(EMBER,0.64))
	for i in 12:
		var t := posmod(tick+5*i,13)/13.0
		var p := base-Vector2(direction*137*t,sin(PI*t)*(13+i%5*9))
		var heat := 1.0-smoothstep(0.2,0.94,t)
		var slope := Vector2(-direction,-0.58*cos(PI*t)).normalized()
		if i%3:
			_spark(c,p,slope,25*heat,AMBER if i%2 else RED,heat,i%5==0)
		else:
			Gleam.draw(c,Gleam.LAMP,p,46+35*t,34+20*t,Color(EMBER,0.73*heat))


static func ward(c: CanvasItem, center: Vector2, radius: float, time: float) -> void:
	for i in 8:
		var angle := i*TAU/8+0.12*sin(time)
		var point := center+Vector2.from_angle(angle)*radius
		var arc := PackedVector2Array()
		for j in range(-4,5):
			arc.append((center+Vector2.from_angle(angle+j*0.086)*radius).snapped(Vector2(2,2)))
		var pulse := 0.5+0.5*sin(time*4+i)
		c.draw_polyline(arc,Color("173763d0"),7)
		c.draw_polyline(arc,Color(ICE,0.66+0.32*pulse),3)
		Gleam.glow(c,point,55,Color(ICE,0.34+pulse*0.34))
		Gleam.draw(c,Gleam.SHARD,point,31,18,OUTLINE)
		Gleam.draw(c,Gleam.SHARD,point,23,14,DEEP_ICE)
		Gleam.draw(c,Gleam.RUNE,point,21,13,TEAL_LIGHT)
		Gleam.star(c,point,7+15*pulse,WHITE)


static func strike(c: CanvasItem, at: Vector2, width: float, kind: String, dir: int, t: float, seed: int, accent := Color.TRANSPARENT) -> void:
	if kind in ["contact","sweep"]:
		_cut(c,at,width,dir,kind=="sweep",t,accent)
	elif kind=="silence":
		_chime(c,at,width,t)
	else:
		_bolt(c,at,width,t,seed)


## An unbroken, two-pixel stepped blade. Its leading edge crosses the full
## range on the damaging frame. The tail then peels away from the hand.
static func _cut(c: CanvasItem, at: Vector2, width: float, dir: int, heavy: bool, t: float, accent: Color) -> void:
	var ink := accent.darkened(.66) if accent.a>0 else Color("880f22")
	var edge := accent if accent.a>0 else Color("ff4923")
	var sheen := accent.lightened(.45) if accent.a>0 else Color("ff9d50")
	var height := 149.0 if heavy else 83.0
	var fade := 1.0-smoothstep(0.19,1.0,t)
	var extent := width*2
	var first := t*t*0.94
	var shadow := PackedVector2Array()
	var inner := PackedVector2Array()
	var rim := PackedVector2Array()
	var echo := PackedVector2Array()
	for j in range(ceili(first*width)*2,ceili(extent),2):
		var u := float(j)/extent
		var bend := sin(PI*(u-first)/(1.0-first))
		var x := roundf(at.x+dir*(j-width))
		var y := roundf(at.y-(1.0-u)*height-12-0.24*height*sin(PI*u)+19*t)
		var h := roundf((19 if heavy else 11)*bend*fade)
		var low := Vector2(x,y+h*0.45)
		claw_line(shadow,low+Vector2(0,3),h+8)
		claw_line(inner,low,h+2)
		claw_line(rim,low,h*0.42+1.6)
		var tip := Vector2(x,y-0.25*bend*height)
		claw_line(echo,tip,maxf(1,0.21*h))
	c.draw_multiline(shadow,Color(ink,fade*0.73),2)
	c.draw_multiline(inner,Color(edge,fade),2)
	c.draw_multiline(echo,Color(sheen,fade*0.85),2)
	c.draw_multiline(rim,Color(WHITE,fade),2)
	var tip := at+Vector2(width*dir*0.83,-16)
	Gleam.draw(c,Gleam.LAMP,tip,94,86,Color(edge,fade))
	Gleam.star(c,tip,48*fade,WHITE)
	for i in 7:
		var p := tip+Vector2(-dir*i*width*0.18,-9*i)
		_spark(c,p+Vector2(dir*(22+i*4)*t,-sin(PI*t)*33),Vector2(dir,-0.55),17*fade,sheen,fade,i%3==1)


static func claw_line(lines: PackedVector2Array, end: Vector2, length: float) -> void:
	lines.append(end)
	lines.append(end-Vector2(0,roundf(length)))


## The bell's violet peal runs back along the same paving as the warning.
static func _chime(c: CanvasItem, at: Vector2, width: float, t: float) -> void:
	var tint := Color("d48bff")
	var fade := 1.0-t
	var foot := at-Vector2(0,4)
	Gleam.draw(c,Gleam.LAMP,foot,width*2.14,190,Color(tint,fade))
	Gleam.draw(c,Gleam.FLASH,foot,width*2.3,26,Color(WHITE,fade))
	for i in 3:
		var size := width*(0.86+0.23*t-i*0.22)
		var p := foot-Vector2(0,8+31*t+i*9)
		var rim := PackedVector2Array()
		for j in range(49):
			var ray := Vector2.from_angle(TAU*j/48.0)
			rim.append((p+ray*Vector2(size,11+0.024*size)).snapped(Vector2(2,2)))
		c.draw_polyline(rim,Color("8d39c4",fade*0.6),9)
		c.draw_polyline(rim,Color(WHITE.lerp(tint,i/3.0),fade),3)
		for side in [-1,1]:
			Gleam.star(c,p+Vector2(size*side,0),24*fade,WHITE)


static func _bolt(c: CanvasItem, at: Vector2, width: float, t: float, seed: int) -> void:
	var fade := 1.0-t
	var foot := at-Vector2(0,4)
	Gleam.draw(c,Gleam.LAMP,foot,width*2.74,120,Color(Flight.LAVA,fade))
	Gleam.draw(c,Gleam.FLASH,foot,width*2.32,34,Color(WHITE,fade))
	Gleam.draw(c,Gleam.RAY,foot,72*fade,134*fade,Color(AMBER,fade))
	for i in 11:
		var ray := Vector2.from_angle(-0.34-hash01(i,seed)*2.45)
		var v := 24+82*hash01(i+12,seed)
		var tip := foot+ray*v*(0.12+0.64*sqrt(t))+Vector2(0,t*t*38)
		if tip.y<=at.y:
			_spark(c,tip,ray,14*fade,AMBER if i%3 else RED,fade,i%3==1)


static func enemy_vitals(c: CanvasItem, at: Vector2, width: int, ratio: float, elite: bool, selected: bool, flash: bool) -> void:
	var x := roundf(at.x-width*0.5)
	var y := roundf(at.y)
	var edge := AMBER if elite else Color("d5966b") if selected else Color("826263")
	var fill := Color("ffc667") if elite else Color("ed5743")
	var length := roundf(width*clampf(ratio,0.0,1.0))
	c.draw_rect(Rect2(x-3,y-2,width+6,11),Color("0c1021"))
	c.draw_rect(Rect2(x,y,width,7),Color("421e2b"))
	c.draw_rect(Rect2(x,y,length,6),fill.lightened(0.45) if flash else fill)
	c.draw_rect(Rect2(x,y,length,2),Color("ffe4a0") if elite else Color("ffa582"))
	c.draw_rect(Rect2(x,y+5,length,2),Color("5f1926a9"))
	for side in [-1,1]:
		var cap := Vector2(x-2 if side<0 else x+width+2,y+3)
		for i in 5:
			var size := 2*(5-i)
			c.draw_rect(Rect2(cap.x+i*side,cap.y-size/2.0,2,size),OUTLINE)
		px(c,cap,6,edge)
		px(c,cap,2,OUTLINE)
		if elite:
			for i in 4:
				px(c,cap+Vector2((i+2)*side,-i-1),4,edge)
			px(c,cap+Vector2(6*side,-6),3,WHITE)
