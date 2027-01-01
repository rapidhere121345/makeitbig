extends RefCounted
## The empty bronze setting rises after the last impact. A turning
## twenty-faced crystal settles into it, like the one in the following scene.
const Art := preload("res://src/presentation/art/art_sets.gd")
const Glow := preload("gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const BASE := preload(Art.NORTHSTAR_V01+"/actions/pedestal.png")
const GOLD := Color("ffc360")
const ICE := Color("b9ffff")
const WHITE := Color("fffde2")
const CYAN := Color("44dfff")
const INK := Color("070828")
const PHI := 1.618034
const VERTICES := [
	Vector3(-1,PHI,0),Vector3(1,PHI,0),Vector3(-1,-PHI,0),Vector3(1,-PHI,0),
	Vector3(0,-1,PHI),Vector3(0,1,PHI),Vector3(0,-1,-PHI),Vector3(0,1,-PHI),
	Vector3(PHI,0,-1),Vector3(PHI,0,1),Vector3(-PHI,0,-1),Vector3(-PHI,0,1)]
const TRIANGLES := [
	[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],
	[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],
	[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],
	[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]


static func draw(c: CanvasItem, origin: Vector2, foot: Vector2, age: int) -> void:
	if age<9:
		return
	var rise := smoothstep(10,31,age)
	var fall := smoothstep(28,66,age)
	var forged := smoothstep(14,35,age)
	var ring := foot+Vector2(0,roundf(49*(1.-rise)))
	var seat := ring-Vector2(0,38)
	var pulse := sin(age*.21)
	var at := (origin.lerp(foot-Vector2(0,87+3*pulse),fall)-Vector2(0,sin(fall*PI)*34)).round()
	var spark := 1.-smoothstep(0,15,absi(age-32))
	Ground.draw_contact(c,foot,Vector2(216,20),.92*rise)
	Glow.draw(c,Glow.FLASH,foot,397*rise,17,Color(GOLD,rise*.85))
	if rise>0:
		# Reveal the bronze from the floor up. The bottom never crosses it.
		var above := clampi(roundi(67-(ring.y-foot.y)),1,67)
		c.draw_texture_rect_region(BASE,Rect2(ring-Vector2(112,67),Vector2(224,above)),
			Rect2(0,0,224,above),Color(Color.WHITE,rise))
		Glow.draw(c,Glow.LAMP,seat,101,44,Color(CYAN,.53*rise))
	_scatter(c,origin,at,age)
	if forged<=0:
		return
	Glow.draw(c,Glow.LAMP,at,240,214,Color(INK,.86*forged))
	Glow.draw(c,Glow.LAMP,at,167+91*spark,162,Color(CYAN,(.61+.18*pulse)*forged))
	Glow.draw(c,Glow.RAY,at,66,255+104*spark,Color(ICE,.63*forged))
	Glow.draw(c,Glow.FLASH,at,93+456*spark,18,Color(WHITE,spark*.75))
	_facets(c,at,(38.+spark*5.)*forged,age*.046-fall*.35)
	if fall>0:
		_orbit(c,at,age,fall)
	Glow.star(c,at-Vector2(0,36*forged),19+15*spark,WHITE)


static func _facets(c: CanvasItem, center: Vector2, radius: float, angle: float) -> void:
	if radius<3.:
		return
	var turn := Basis(Vector3.RIGHT,.32)*Basis(Vector3.UP,angle)*Basis(Vector3.FORWARD,.41)
	var vertices := PackedVector3Array()
	var view := PackedVector2Array()
	for v in VERTICES:
		var p: Vector3 = turn*(v.normalized()*radius)
		vertices.append(p)
		view.append(center+Vector2(p.x,-p.y).round())
	for face in TRIANGLES:
		var a: int = face[0]
		var b: int = face[1]
		var d: int = face[2]
		var normal := (vertices[b]-vertices[a]).cross(vertices[d]-vertices[a]).normalized()
		if normal.z<.016 or absf((view[b]-view[a]).cross(view[d]-view[a]))<.5:
			continue
		var light := clampf(normal.dot(Vector3(-.46,.74,.55)),0.,1.)
		var ink := Color("1446ce").lerp(Color("5ff8ff"),light)
		if light>.81:
			ink = ink.lerp(WHITE,.52)
		var shape := PackedVector2Array([view[a],view[b],view[d]])
		c.draw_colored_polygon(shape,ink)
		shape.append(view[a])
		c.draw_polyline(shape,ICE,2.)


static func _scatter(c: CanvasItem, origin: Vector2, to: Vector2, age: int) -> void:
	# The 64 ticks leave the rim in groups of eight, converging on the socket.
	for i in 64:
		var start := 9+i%8
		if age<start or age>start+24:
			continue
		var t := (age-start)/24.
		var theta := TAU*i/64.-PI*.5
		var from := origin+Vector2.from_angle(theta+.71*t*t)*(158.+23.*sin(t*PI))
		var point := from.lerp(to,t*t).round()
		var tint := GOLD.lerp(ICE,t)
		c.draw_rect(Rect2(point-Vector2.ONE*2,Vector2(4,4)),tint)
		Glow.star(c,point,(23. if i%8==0 else 10.)*sin(PI*t),tint)


static func _orbit(c: CanvasItem, at: Vector2, age: int, amount: float) -> void:
	for arc in 2:
		var start := age*.126+arc*PI
		var hue := CYAN if arc==0 else ICE
		var last := at
		for i in 21:
			var point := (at+Vector2.from_angle(start+i*.106)*Vector2(85,24)).round()
			if i>0:
				c.draw_line(last,point,Color(hue,amount*i/20.),2)
			last = point
		Glow.star(c,last,14*amount,hue)
	for i in 15:
		var part := fposmod(i*.374+age*.022,1.)
		var x := cos(i*13.+part*3.)*(15+i*3.)
		var point := (at+Vector2(x,-122*part)).round()
		Glow.star(c,point,12*sin(PI*part)*amount,ICE)
