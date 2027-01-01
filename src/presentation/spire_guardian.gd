extends RefCounted
## The six Spire bodies share the same strike tick as the ground warning.
## Only the silhouettes are pickable. Afterimages, glints and the depth
## dial never contribute to hit testing.
const Art := preload("res://src/presentation/art/art_sets.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Regalia := preload("res://src/presentation/proof_regalia.gd")
const DIR := Art.NORTHSTAR_V01+"/actions/"
const CELL := Vector2(448,352)
const INK := Color("0a0c24")
const WHITE := Color("fffee6")
const BRASS := Color("ffd887")
const GEMS := {"archive":Color("69ffb0"),"loom":Color("ffbf58"),"kiln":Color("ff752f"),
	"vault":Color("98e7ff"),"gauge":Color("dbff9d"),"zero":Color("d59bff")}
const ATLAS := {
	"archive":preload(DIR+"archivist.png"),
	"loom":preload(DIR+"weaver.png"),
	"kiln":preload(DIR+"embercoil.png"),
	"vault":preload(DIR+"cantor.png"),
	"gauge":preload(DIR+"horologist.png"),
	"zero":preload(DIR+"infinite.png"),
}
const LIGHTS := {
	"archive":[Vector2(-27,-46),Vector2(-15,-26),Vector2(-21,-36),Vector2(-26,-37),Vector2(-9,-81)],
	"loom":[Vector2(-4,7),Vector2(-6,7),Vector2(4,-100),Vector2(-3,6),Vector2(-12,-1)],
	"kiln":[Vector2(-45,-70),Vector2(-45,-26),Vector2(-48,-83),Vector2(-144,7),Vector2(-39,-75)],
	"vault":[Vector2(42,5),Vector2(37,14),Vector2(34,13),Vector2(-72,-17),Vector2(16,4)],
	"gauge":[Vector2(18,-114),Vector2(-90,-48),Vector2(37,-115),Vector2(-103,-43),Vector2(52,-101)],
	"zero":[Vector2(-1,-21),Vector2(0,-12),Vector2(0,-22),Vector2(0,-18),Vector2(1,-29)],
}


static func region(frame: int) -> Rect2:
	return Rect2(Vector2(frame%3,frame/3)*CELL,CELL)


static func hover(tick: int) -> float:
	return 161.0+roundf(sin(tick/15.0)*7)


static func draw(canvas: CanvasItem, run, feet: Vector2, tick: int, foe: Dictionary,
		pick: Actors.Silhouette) -> void:
	var id: String = run.id
	var sheet: Texture2D = ATLAS[id]
	var hue: Color = GEMS[id]
	var left := int(foe.until)-tick
	var frame := Regalia.pose_index(left) if int(foe.until)>0 else 0
	var center := (feet-Vector2(0,hover(tick))).round()
	var facing := 1 if foe.dir<0 else -1
	var rising := 1.-smoothstep(4.,17.,left) if left>0 else 0.
	var spell := 1.0-smoothstep(0,6,-left) if left<=0 and int(foe.until)>0 else 0.
	var surge := 1.-smoothstep(0,12,tick-int(run.notice_tick)) if run.last_notice=="" else 0.
	var strength := .22+.08*sin(tick*.21)+.3*rising
	var point := center+Vector2(roundf((rising*6.-spell*9.)*facing),roundf(-8.*rising+7.*spell))
	# There is no screen shake. The body recoils within its own footprint.
	point.y -= roundf(surge*5)
	Gleam.glow(canvas,point,407,Color(INK,.78))
	Gleam.glow(canvas,point,353,Color(hue,strength*.45))
	_aura(canvas,point,tick,id,rising,spell)
	var flash := minf(.4,(.18 if int(foe.flash)>tick else 0.)+.19*spell+.32*surge)
	var tint := Color(1.+flash,1.+flash,1.+flash)
	pick.source = region(frame)
	pick.destination = Rect2(point-CELL*.5,Vector2(CELL.x*facing,CELL.y))
	pick.sheet = sheet
	canvas.draw_texture_rect_region(sheet,pick.destination,pick.source,tint)
	var glow: Vector2 = LIGHTS[id][frame]
	_beacon(canvas,point+glow*Vector2(facing,1),hue,strength,rising,spell)
	if id=="archive":
		var delta: Vector2 = [Vector2(38,0),Vector2(36,0),Vector2(39,0),Vector2(46,0),Vector2(31,15)][frame]
		_beacon(canvas,point+(glow+delta)*Vector2(facing,1),hue,strength,rising,spell)
	if id=="zero":
		# The sky and wings retain the record. Only lit dial marks can
		# feed the next cast. Keep the old high water mark in pale blue.
		var active: int = run.retained.depth if run.retained!=null else 0
		_dial(canvas,center,active,tick,surge,1.,run.ledger.peak.depth)


static func _beacon(c: CanvasItem, at: Vector2, hue: Color, light: float, prime: float, blast: float) -> void:
	Gleam.glow(c,at,62+42*prime+60*blast,Color(hue,light+blast*.66))
	if prime>0:
		Gleam.star(c,at,24*prime,Color(hue,.92))
	if blast>0:
		Gleam.draw(c,Gleam.FLASH,at,78+146*blast,9,Color(hue,blast))
		Gleam.star(c,at,57*blast,WHITE)


static func fallen(canvas: CanvasItem, run, feet: Vector2, tick: int, age: float, direction: int) -> void:
	var id: String = run.id
	var hue: Color = GEMS[id]
	var start := (feet-Vector2(0,hover(tick))).round()
	var facing := 1 if direction<0 else -1
	var fade := 1.-smoothstep(.42,.94,age)
	var center := start+Vector2(0,roundf(34*smoothstep(0,.65,age)))
	var tint := Color.WHITE.lerp(hue,.47*age).darkened(.33*age)
	if id=="zero":
		_dial(canvas,start,run.ledger.peak.depth,tick,fade,fade)
	Gleam.glow(canvas,center,383,Color(hue,.35*fade))
	var dest := Rect2(center-CELL*.5,Vector2(CELL.x*facing,CELL.y))
	canvas.draw_texture_rect_region(ATLAS[id],dest,region(5),Color(tint,fade))
	for i in 23:
		var u := smoothstep(i*.011,.95,age)
		var radius := 21+i%8*11
		var delta := Vector2.from_angle(i*2.399)*radius*(1.+u*.8)
		var where := (start+delta-Vector2(0,u*u*177)).round()
		Gleam.star(canvas,where,15.*sin(u*PI),hue)


static func _aura(c: CanvasItem, center: Vector2, tick: int, id: String, prime: float, blast: float) -> void:
	var hue: Color = GEMS[id]
	var time := tick/30.
	if id=="vault":
		for i in 3:
			var beat := fposmod(time*.64+i/3.,1.0)
			var radius := 78.+120.*beat+prime*15.
			var fade := (.29+.34*blast)*sin(beat*PI)
			# Echoes travel along the pipes under the skin of the vault.
			c.draw_arc(center,radius,PI*.08,PI*.92,42,Color(hue,fade),2)
			c.draw_arc(center,radius*.93,PI*1.08,PI*1.92,42,Color(hue,fade),2)
	elif id=="loom":
		for i in 3:
			var tilt := time*.28+i*TAU/3.
			var thread := PackedVector2Array()
			for j in 41:
				var a := (j-20)*PI*.05
				var at := Vector2(cos(a)*(140+prime*41),sin(a)*(54+prime*10))
				thread.append((center+at.rotated(tilt)).round())
			c.draw_polyline(thread,Color(BRASS,.28+.19*prime),1.5)
			Gleam.draw(c,Gleam.SHARD,thread[0],8,13,Color(WHITE,.8))
	if id=="zero":
		return
	for i in (23 if id=="kiln" else 10):
		var u := fposmod(i*.673+time*(.43 if id=="kiln" else .19),1.)
		var angle := (time*.74+i*2.4)
		var ring := 122+22*sin(i*19.3)+12*blast-19*prime
		var step := Vector2(cos(angle)*ring,(.5-u)*282)
		var where := center+step.round()
		var fade := sin(u*PI)
		if id=="archive":
			var height := 2+4*absf(cos(3*angle))
			c.draw_rect(Rect2(where,Vector2(6,height)),Color(BRASS,fade))
			c.draw_rect(Rect2(where+Vector2(2,1),Vector2(6,height+1)),Color(WHITE,fade))
		elif id=="gauge":
			var radius := 8+2*(i%3)
			Gleam.glow(c,where,27,Color(hue,fade*.54))
			Gleam.draw(c,Gleam.RUNE,where,radius,radius,Color(BRASS,fade))
		elif id=="kiln":
			c.draw_rect(Rect2(where,Vector2(2,3+i%5)),Color(hue,fade))
			Gleam.draw(c,Gleam.SHARD,where,6,12,Color(BRASS,fade))
		else:
			Gleam.star(c,where,12*fade,hue)


## A complete circuit is reached at 64 applications of F. The wheel
## lights for the number of applications, even with a different seed.
static func _dial(c: CanvasItem, point: Vector2, depth: int, tick: int, flash: float, fade := 1., record := 0) -> void:
	var done := mini(depth,64)
	var pulse := 1.-cos(tick*.26)
	for i in 64:
		var ray := Vector2.from_angle(TAU*i/64.-PI*.5)
		var v := (point+ray*149).round()
		var major := i%8==0
		var outer := (point+ray*(164 if major else 157)).round()
		var hue := BRASS if i<done else Color("83b4e6") if i<record else Color("997bb7")
		c.draw_line(v,outer,Color(INK,fade),6 if major else 5)
		c.draw_line(v,outer,Color(hue,fade),3 if major else 2)
		if major:
			Gleam.draw(c,Gleam.RUNE,outer,13,13,Color(hue,fade))
		if i==done-1 or (major and done==64):
			var size := 21+6*pulse+32*flash
			Gleam.glow(c,outer,size*1.8,Color(BRASS,fade*.87))
			Gleam.star(c,outer,size,Color(WHITE,fade))
