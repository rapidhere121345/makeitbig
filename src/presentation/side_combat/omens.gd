extends RefCounted
## The winter machines are part of the world. Their warning marks are
## independent of body height, opacity and the position of the Ranger.
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const OFFERING := preload(SET+"/offering.png")
const ATLAS := preload(SET+"/omens.png")
const Gleam := preload("gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const IRON := Color("ffab41")
const GLASS := Color("67daff")
const VIOLET := Color("e197ff")
const VENOM := Color("b2f953")
const FLAME := Color("5df7cf")
const GOLD := Color("ffd067")
const IVORY := Color("fff9db")
const CHAIN := Color("241b29")
const HUES := {"ironfall":IRON, "prism":GLASS, "silence":VIOLET, "blight":VENOM}
const IDS := {"ironfall":0, "prism":1, "silence":2, "blight":3}


static func _prop(c: CanvasItem, id: int, foot: Vector2, tone: Color) -> void:
	c.draw_texture_rect_region(ATLAS,Rect2(foot.round()-Vector2(80,144),Vector2(160,160)),
		Rect2(80*(id%3),80*(id/3),80,80),tone)


# The interaction spans 86 units either side of the centre. The house is
# 50 units wide and the largest dropped bow is 29 units wide.
static func clearance(center: float, drops: Array) -> float:
	for offset in [0,10,-10,20,-20,30,-30,40,-40,50,-50]:
		var clear := true
		for drop in drops:
			if absf(center+offset-drop.position.x)<47.0:
				clear = false
				break
		if clear:
			return center+offset
	return center


static func wayside(c: CanvasItem, feet: Vector2, cache: bool, time: float, can_heal: bool,
		distance: float) -> void:
	if feet.x < -125 or feet.x > 1405:
		return
	var spot := (feet-Vector2(0,45 if cache else 67)).round()
	var light := GOLD if cache else FLAME
	var beat := sin(time*4.0)
	Ground.draw_pool(c,feet,88,light,0.43)
	Ground.draw_contact(c,feet-Vector2(0,2),Vector2(116,20),0.73)
	Gleam.glow(c,spot,163,Color(light,0.25))
	_prop(c,4 if cache else 5,feet,Color.WHITE)
	Gleam.glow(c,spot,68+6*beat,Color(light,0.33+0.1*beat))
	for i in 9:
		var t := fposmod(i*0.311+time*0.61,1)
		var x := sin(i*23+time+t*3)*(26 if cache else 8)
		var p := spot+Vector2(x,3-t*(54 if cache else 32))
		var a := sin(t*PI)
		Gleam.star(c,p,3+6*a,Color(IVORY,a))
	if cache:
		for i in 3:
			var t := fposmod(time*0.67+i*0.31,1)
			Gleam.star(c,spot+Vector2((i-1)*32,4-7*(i%2)),16*pow(sin(PI*t),10),IVORY)
	else:
		for x in [-29,26]:
			Gleam.glow(c,feet+Vector2(x,-28),38,Color(IRON,0.36+beat*0.09))
	_offering(c,feet,cache,time,can_heal,distance)


# The Ranger can cross directly in front of the lamp. Raise the clasp clear
# of the hood and bow. Keep the lantern on its original footing in the snow.
static func _offering(c: CanvasItem, feet: Vector2, cache: bool, time: float, can_heal: bool,
		distance: float) -> void:
	var visible := 1.0-smoothstep(180.0,304.0,distance)
	if visible<=0.0:
		return
	var from := feet-Vector2(0,68 if cache else 132)
	var height := (58.0+35.0*(1.0-smoothstep(47,128,distance))) if cache else 37.0
	var end := (from-Vector2(0,height*visible+3*sin(time*4.0))).round()
	var stone := FLAME if can_heal else GOLD
	for i in 6:
		var t := fposmod(i*0.311+time*0.84,1.0)
		var mote := from.lerp(end,t)
		mote.x += sin(time*5.0+i*12.0)*5.0
		c.draw_rect(Rect2(mote.round(),Vector2(2,2)),Color(stone,sin(PI*t)*visible))
	Gleam.glow(c,end,84,Color(stone,0.37*visible))
	var row := (2 if cache else 1) if can_heal else 0
	var frame: int = [0,0,1,2,4,4,3,2,1][posmod(floori(time*10.0),9)]
	var rect := Rect2(end-Vector2(34,15),Vector2(69,31))
	c.draw_texture_rect_region(OFFERING,rect,Rect2(frame*69,row*31,69,31),Color(Color.WHITE,visible))


# The articulated press travels the last two thirds of the distance in the
# last five ticks. The spikes meet the road on the first damaging frame.
static func machine(c: CanvasItem, kind: String, floor_at: Vector2, half: float, u: float,
		clock: float, report: bool, release := -1.0) -> void:
	if floor_at.x < -half-96 or floor_at.x > 1376+half:
		return
	var iron := kind == "ironfall"
	var light: Color = HUES[kind]
	var fade := 1.0 if release < 0 else 1.0 - smoothstep(0.2,1,release)
	var lift := 168.0 if report else 259.0
	if iron:
		lift *= 1.0 - pow(u,4)
		if release >= 0:
			lift = release*release*151.0
	else:
		lift += 7*sin(clock*3)+14*sin(u*PI)-26*u*u
	var base := (floor_at-Vector2(0,lift)).round()
	var focus := base-Vector2(0,50 if iron else 52 if kind=="prism" else 32 if kind=="silence" else 43)
	var pulse := 0.88+0.12*cos(clock*18)
	if iron:
		for x in [-34,34]:
			_chain(c,base+Vector2(x,-90),fade)
	if release<0:
		if kind=="prism":
			Gleam.draw(c,Gleam.LAMP,base.lerp(floor_at,0.5),14+30*u,lift*1.9,Color(light,0.48))
			# A dark keyline keeps the blue stroke distinct on the ice court.
			c.draw_line(base,floor_at,Color("050e38dc"),10)
			c.draw_line(base,floor_at,Color("2286eb"),6)
			c.draw_line(base,floor_at,Color("a2faff").lerp(IVORY,u*u),2)
			for i in 3:
				var at := base.lerp(floor_at,fposmod(clock*1.6+i/3.0,1.0))
				var tips := PackedVector2Array([at+Vector2(-6,-5),at+Vector2(0,2),at+Vector2(6,-5)])
				c.draw_polyline(tips,Color("04174f"),6)
				c.draw_polyline(tips,Color("c4faff"),2)
				Gleam.draw(c,Gleam.SHARD,at,8,29,Color(IVORY,0.9))
		elif not iron:
			_fall(c,base,floor_at,half,u,kind=="blight",light,clock)
	Gleam.glow(c,focus,147+u*35,Color(light,fade*0.42))
	_prop(c,IDS[kind],base,Color(1,1,1,fade))
	Gleam.glow(c,focus,54,Color(light,fade*pulse*0.55))
	Gleam.star(c,focus,12+24*u*pulse,Color(IVORY,fade*0.90))


static func _chain(c: CanvasItem, start: Vector2, fade: float) -> void:
	var bottom := start.y+3
	var top := 49
	var x := start.x
	for i in range(0, int(bottom)-top, 12):
		var y := bottom-i
		var a := fade*smoothstep(top,top+100,y)
		var span := 4 if i%24==0 else 2
		c.draw_line(Vector2(x,y-12),Vector2(x,y-3),Color(CHAIN,a),span*2+3)
		c.draw_rect(Rect2(x-span,y-12,span*2,13),Color("996950",a),false,2)
		c.draw_rect(Rect2(x-span,y-11,2,4),Color("e7b875",a))


static func _fall(c: CanvasItem, start: Vector2, end: Vector2, half: float,
		u: float, venom: bool, tint: Color, time: float) -> void:
	for i in 7 if venom else 3:
		var t := fposmod(i*0.421+time*1.9,1)
		var p := start.lerp(end,t)
		if venom:
			p.x += (sin(53*i)*0.53+sin(4*time+2*i)*0.27)*half*t
			Gleam.draw(c,Gleam.SHARD,p,11,18,Color(tint,0.72+0.25*u))
		else:
			Gleam.draw(c,Gleam.RUNE,p,44+half*1.8*t,11+t*21,Color(tint,sin(PI*t)*0.75))
