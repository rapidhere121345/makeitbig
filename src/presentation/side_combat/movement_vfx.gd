extends RefCounted
## Fast gold streaks follow the scarf. Only a protected slide carries
## the jade crescent from the Ranger's cape around the leading shoulder.
const Light := preload("res://src/presentation/side_combat/gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const JADE := Color("46f7cf")
const PEARL := Color("ddfff1")
const EMBER := Color("f66925")
const SUN := Color("ffd762")
const NIGHT := Color("103953")


static func dash(c: CanvasItem, feet: Vector2, facing: int, u: float, distance: float) -> void:
	var span := minf(278,distance)
	if span<3:
		return
	var flare := sin(u*PI)
	var strength := 1.0-u*0.55
	var root := feet+Vector2(-20*facing,-56-18*flare)
	var back := -float(facing)
	Light.draw(c,Light.LAMP,root+Vector2(back*34,0),144,81,Color(EMBER,0.55*strength))
	# Scarf, shoulder and ankle bunch together on takeoff and spread aloft.
	for j in 3:
		var start := root+Vector2(0,[-13,-2,32][j])
		var length: float = span*[0.74,1.0,0.63][j]
		_ribbon(c,start,back,length,j*2.1,u,Color(EMBER,strength*(1.0-0.12*j)),SUN)
	# A trail ends where the previous feet were, never behind a blocked wall.
	for i in 13:
		var t := fposmod(i*0.619+u*0.28,1.0)
		var point := root+Vector2(back*span*t,-22+posmod(i*33,55)+sin(i+5*u)*9)
		var alpha := (1.0-t)*strength
		Light.draw(c,Light.FLASH,point,15+6*(i%6),4+i%3,Color(SUN,alpha))
		if i%3==0:
			Light.star(c,point,10+i%5,Color(Light.IVORY,alpha))
	# Defensive effects never appear on a dash. Emphasise the push and landing.
	if u<=0.3 or u>=0.75:
		var foot := feet+Vector2((18 if u>0.5 else -26)*facing,-1)
		Ground.draw_pool(c,foot,57,EMBER,0.28)
		Light.draw(c,Light.FLASH,foot,113,16,SUN)
		for i in 9:
			var spark := foot+Vector2(back*(7*i+u*5),-4-posmod(i*29,16))
			Light.draw(c,Light.SHARD,spark,11,4,Color(SUN,0.9-0.07*i))


static func _ribbon(c: CanvasItem, base: Vector2, side: float, span: float, phase: float,
		age: float, low: Color, high: Color) -> void:
	var n := maxi(3,ceili(span/6.0))
	for i in n:
		var k := i/float(n)
		var y := base.y+(sin(5*age+k*7+phase)*11.0+6.0)*k
		var x := base.x+side*span*k
		var a := Vector2(x,y).round()
		var b := Vector2(roundf(x+side*span/n),y)
		var w := absf(b.x-a.x)+1.0
		var strength := (1-k)*low.a
		var h := roundf(1+7*(1.0-k))
		var p := Vector2(minf(a.x,b.x),a.y)
		c.draw_rect(Rect2(p-Vector2(0,2),Vector2(w,h+4)),Color(low,strength*0.66))
		c.draw_rect(Rect2(p,Vector2(w,h)),Color(high,strength))
		if i*2<n:
			c.draw_rect(Rect2(p,Vector2(w,2)),Color(Light.IVORY,strength))


static func dodge(c: CanvasItem, feet: Vector2, facing: int, u: float) -> void:
	var age := roundi(u*4)
	var body := feet+Vector2(facing*[5,8,11,9,9][age],-42)
	var size := Vector2([61,62,72,74,61][age],50.0+sin(u*PI)*2.0)
	var fade := 0.90+0.10*sin(u*PI)
	Ground.draw_pool(c,feet,78,JADE,0.27)
	var wing := body+Vector2(facing*(size.x-5),-3)
	Light.draw(c,Light.LAMP,wing,97,147,Color(JADE,0.60))
	# Displaced inner contour leaves a thin crescent. The far side stays
	# open so even the shallowest pose is clear through the ward.
	# Contiguous two-pixel scanlines give the crescent a smooth stepped
	# edge without the alternating gaps of a chain of particles.
	var radius := int(size.y)
	for row in range(-radius,radius,2):
		var band := float(row+1)/radius
		var edge := sqrt(maxf(0.0,1.0-band*band))
		var x := roundf(size.x*edge)
		var width := maxf(1.0,roundf(10.0*edge*edge))
		var outer := body+Vector2(facing*x,row)
		var inner := outer-Vector2(width*facing,0)
		var left := Vector2(minf(outer.x,inner.x),outer.y)
		c.draw_rect(Rect2(left-Vector2(1,0),Vector2(width+2,2)),Color(NIGHT,0.85))
		c.draw_rect(Rect2(left,Vector2(width,2)),Color(JADE,fade))
		c.draw_rect(Rect2(outer-Vector2(1+facing,0),Vector2(2,2)),PEARL)
		if width>5:
			c.draw_rect(Rect2(inner-Vector2(1,0),Vector2(2,2)),Color(PEARL,0.73))
	for i in 7:
		var angle := (i/7.0+u*0.22)*TAU
		var p := body+Vector2(cos(angle)*facing,sin(angle))*(size+Vector2(8,3))
		Light.star(c,p,7+4*(i%3),Color(PEARL,0.9))
	var stone := wing+Vector2(7*facing,-4)
	Light.draw(c,Light.SHARD,stone,30,25,NIGHT)
	Light.draw(c,Light.SHARD,stone,24,21,PEARL)
	Light.draw(c,Light.SHARD,stone,16,14,JADE)
	Light.draw(c,Light.FLASH,stone,43,11,PEARL)
	Light.draw(c,Light.FLASH,feet+Vector2(-32*facing,0),138,10,Color(PEARL,0.86))


## A hit can throw the Ranger across the road in a single tick. Etch two
## heel marks between the actual impact and landing. The chips die away
## at those world positions even if the player is already running back.
static func skid(c: CanvasItem, start: Vector2, stop: Vector2, age: float, immortal: bool) -> void:
	var width := absf(stop.x-start.x)
	if width < 2 or age < 0 or age >= 16:
		return
	var dir := signf(stop.x-start.x)
	var soot := Color("201820")
	var burn := Color("e58351") if not immortal else JADE
	var light := Color("ffefd2") if not immortal else PEARL
	var heat := 1.0-smoothstep(0,7,age)
	var fade := 1.0-smoothstep(5,16,age)
	for track in 2:
		# Stop-start contact as the heels dig in. The trailing boot digs
		# deeper and the forward boot leaves only a few short scratches.
		var heel := start+Vector2(-dir*(12-22*track),-7+track*5)
		var marks := clampi(ceili(width/7.),1,10)
		for i in marks:
			if (i+track*2)%5==2:
				continue
			var p := (i+0.35)/marks
			var pos := (heel+Vector2(dir*width*p,(i+track)%3-1)).round()
			var amount := minf(width/marks,3.+(i*3+track)%5)
			var size := Vector2(roundf(amount),1.0)
			if dir < 0:
				pos.x -= size.x
			var weight := (0.45+0.5*p)*fade
			c.draw_rect(Rect2(pos,Vector2(size.x+1,2.+(i+track)%2)),Color(soot,weight*.93))
			c.draw_rect(Rect2(pos,size),Color(burn,weight*(.39+heat*.55)))
			if heat>0 and i%3==1:
				c.draw_rect(Rect2(pos+Vector2(-dir,-1),Vector2(2,2)),Color(light,heat))
	if heat>0:
		Light.draw(c,Light.FLASH,stop-Vector2(0,2),62,13,Color(light,heat))
		# Across the lower cloak, well below the draw arm and the health text.
		for i in 4:
			var y := -25-11*i
			var a := start+Vector2(0,y)
			var b := stop+Vector2(0,y+2*(i%2))
			var edge := a.lerp(b,clampf(age*.22+.13*(i%3),0,1))
			c.draw_line(edge.round(),b,Color(burn,.53*heat),3)
			c.draw_line(edge.round(),b,Color(light,.83*heat),1)
	for i in 17:
		var t := (age+float(i%3)*.33)/(6+i%8)
		if t>=1:continue
		var origin := start.lerp(stop,0.32+0.68*float((i*11)%17)/16.)
		var distance := (i*23)%43-10
		var height := (i*13)%30+8
		var drift := Vector2(dir*distance*t,-4.-4.*height*t*(1.-t))
		var pos := (origin+drift).round()
		var wide := 2.+i%4
		var color := light if i%4==0 else burn if i%2==0 else Color("978c84")
		c.draw_rect(Rect2(pos,Vector2(wide+1,3)),Color(soot,1.-t))
		c.draw_rect(Rect2(pos,Vector2(wide,2)),Color(color,1.-t*t))
