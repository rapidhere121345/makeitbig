extends RefCounted
## The gift leaves the prop, but its timber and stone stay in the world.
## All measurements here follow the 80 px cells in the wayside atlas.
const Omens := preload("omens.gd")
const Gleam := preload("gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const GOLD := Color("ffc85a")
const JADE := Color("66ffcf")
const HOT := Color("fffbe1")
const SHADE := Color("101526")
const TIMBER := Color("573039")
const BRASS := Color("c57c3a")


static func draw(c: CanvasItem, foot: Vector2, hero: Vector2, claim: Dictionary, age: float) -> void:
	var at := foot.round()
	var open := smoothstep(0.0,8.0,age)
	var dim := smoothstep(4.0,19.0,age)
	var tint := Color.WHITE.lerp(Color("9393ab"),dim)
	var source := at-Vector2(0,44 if claim.treasure else 68)
	Ground.draw_contact(c,at-Vector2(0,2),Vector2(116,20),0.68)
	if claim.treasure:
		_chest(c,at,open,tint)
	else:
		_lantern(c,at,open,tint)
	if age>=30:
		return
	var color := GOLD if claim.power else JADE
	var flare := sin(PI*clampf(age/14,0,1))
	Ground.draw_pool(c,at,88,color,0.43*(1.0-dim))
	Gleam.glow(c,source,101+76*flare,Color(color,0.46*(1.0-dim)))
	Gleam.draw(c,Gleam.FLASH,source,164*flare,41*flare,Color(HOT,0.88*flare))
	if claim.power:
		_gift(c,source,hero,age,true)
	if claim.healing:
		_gift(c,source,hero,age-2.0 if claim.power else age,false)


static func _chest(c: CanvasItem, at: Vector2, lift: float, tone: Color) -> void:
	# Back hinge at row 49. The outer cap recedes, exposing the brass rim
	# and the bevelled underside. The lock never moves off the front rail.
	var width := 88
	var span := 2*roundf(19*lift)
	var y := -46-span
	var cap := 2*roundf(13-10*lift)
	var start := at+Vector2(-44,y-cap)
	c.draw_texture_rect_region(Omens.ATLAS,Rect2(start,Vector2(width,cap)),Rect2(98,116,44,13),tone)
	if span>0:
		var rim := at+Vector2(-38,y)
		c.draw_rect(Rect2(rim,Vector2(76,span+2)),SHADE*tone)
		for i in range(2,int(span),2):
			var a := rim+Vector2(0,i)
			var edge := BRASS.darkened(0.33 if i>3 else 0.0)*tone
			c.draw_rect(Rect2(a+Vector2(2,0),Vector2(72,2)),edge)
			if i>=6 and i<span-4:
				c.draw_rect(Rect2(a+Vector2(6,0),Vector2(64,2)),TIMBER*tone)
				if i>=8:
					var wood := Color("2c1c29") if i%10>0 else SHADE
					c.draw_rect(Rect2(a+Vector2(10,0),Vector2(56,2)),wood*tone)
				for side in [4,66]:
					if i%14==6:
						c.draw_rect(Rect2(a+Vector2(side,0),Vector2(4,2)),GOLD*tone)
		if span>=16:
			_carving(c,rim,int(span),tone)
	c.draw_rect(Rect2(at+Vector2(-36,-46),Vector2(72,10)),Color("211624"))
	c.draw_rect(Rect2(at+Vector2(-32,-42),Vector2(64,6)),GOLD.lerp(SHADE,lift))
	c.draw_texture_rect_region(Omens.ATLAS,Rect2(at+Vector2(-44,-38),Vector2(88,38)),
		Rect2(98,133,44,19),tone)


# Echo the hammered straps, aqua stone and alternating grain of the lock.
static func _carving(c: CanvasItem, rim: Vector2, span: int, tone: Color) -> void:
	for i in range(8,span-6,2):
		var p := rim+Vector2(0,i)
		var lit := i%10==2
		var grain := Color("563039") if lit else Color("402433")
		for n in 3:
			var start := 10+18*n+(i*(n+3)%8)
			c.draw_rect(Rect2(p+Vector2(start,0),Vector2(6+2*n,2)),grain*tone)
		for post in [14,56]:
			c.draw_rect(Rect2(p+Vector2(post,0),Vector2(6,2)),SHADE*tone)
			c.draw_rect(Rect2(p+Vector2(post,0),Vector2(4,2)),Color("915330")*tone)
			if lit:
				c.draw_rect(Rect2(p+Vector2(post,0),Vector2(2,2)),GOLD*tone)
	if span<22:
		return
	var hub := rim+Vector2(38,span/2)
	for row in 5:
		var half := 2*(5-row)
		for sign_y in [-1,1]:
			var p := hub+Vector2(-half,row*sign_y*2)
			c.draw_rect(Rect2(p-Vector2(2,0),Vector2(half*2+4,2)),SHADE*tone)
			c.draw_rect(Rect2(p,Vector2(half*2,2)),(BRASS if sign_y==-1 else Color("985734"))*tone)
			if row<3:
				c.draw_rect(Rect2(p+Vector2(4,0),Vector2(half*2-8,2)),Color("145059")*tone)
	c.draw_rect(Rect2(hub-Vector2(2,2),Vector2(2,4)),JADE*tone)


static func _lantern(c: CanvasItem, at: Vector2, lift: float, tone: Color) -> void:
	c.draw_texture_rect_region(Omens.ATLAS,Rect2(at-Vector2(80,144),Vector2(160,160)),
		Rect2(160,80,80,80),tone)
	# The flame goes out inside the pointed arch. Leave the bronze cup
	# and the two candles around the steps.
	for i in 4:
		var half := 6+4*i
		var top := -92+6*i
		c.draw_rect(Rect2(at+Vector2(-half,top),Vector2(half*2,top*-1-54)),Color(SHADE,lift))
	for dx in [-12,-6,2,10]:
		var rise: int = 16 if absi(dx)>6 else 24
		c.draw_rect(Rect2(at+Vector2(dx,-58-rise),Vector2(4,rise)),Color("222039",lift))
	c.draw_rect(Rect2(at+Vector2(-2,-64),Vector2(4,6)),Color("372230",lift))
	c.draw_rect(Rect2(at+Vector2(-1,-64),Vector2(2,2)),Color("ec6630",0.75*lift))
	c.draw_rect(Rect2(at+Vector2(-12,-58),Vector2(24,2)),Color(TIMBER,lift))
	c.draw_rect(Rect2(at+Vector2(-8,-60),Vector2(16,2)),Color(BRASS.darkened(0.48),lift))


static func _gift(c: CanvasItem, source: Vector2, hero: Vector2, age: float, power: bool) -> void:
	var ink := GOLD if power else JADE
	var chest := hero-Vector2(0,66)
	var side := 1 if chest.x>source.x else -1
	var high := 54 if power else 88
	for i in range(12,-1,-1):
		var t := (age-2.0-i*0.42)/11.0
		if t<0 or t>1:
			continue
		var fade := 1.0-i/13.0
		var p := source.lerp(chest,t)-Vector2(0,high*4*t*(1-t))
		if absf(source.x-chest.x)<78:
			p.x -= side*42*sin(t*PI)
		p = p.snapped(Vector2(2,2))
		Gleam.glow(c,p,25+32*fade,Color(ink,0.32*fade))
		var width := 2+roundf(2*fade)*2
		c.draw_rect(Rect2(p-Vector2.ONE*width/2,Vector2.ONE*width),Color(ink,fade))
		if i==0:
			Gleam.star(c,p,26,HOT)
	if age<11 or age>26:
		return
	var land := (age-11)/15.0
	var bright := sin(PI*land)
	Gleam.glow(c,chest,166,Color(ink,0.36*bright))
	for side_x in [-1,1]:
		for i in 3:
			var p := hero+Vector2(side_x*((34 if power else 55)+18*sin(PI*land)+7*i),-12-(80+10*i)*land-i*16)
			p = p.snapped(Vector2(2,2))
			if power:
				Gleam.draw(c,Gleam.SHARD,p,8+7*bright,18+14*bright,Color(ink,bright))
			else:
				c.draw_rect(Rect2(p-Vector2(5,1),Vector2(10,2)),Color(JADE,bright))
				c.draw_rect(Rect2(p-Vector2(1,5),Vector2(2,10)),Color(JADE,bright))
			Gleam.star(c,p,7+3*bright,Color(HOT,bright))
