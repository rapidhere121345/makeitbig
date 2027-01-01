extends RefCounted
## Quiet motion behind play. No random stream, no engine time and no particles
## crossing a hero, a pickup, an attack warning or a damage figure.
const GOLD := Color("ffc163")
const CHAR := Color("221737")
const SMOKE := Color("9da3d4")


static func flock(c: CanvasItem, region: int, scroll: float, time: float) -> void:
	if region in [2,4]:
		return
	var clock := floorf(time*9.0)/9.0
	var lead := 1550.0-fposmod(scroll*0.066+clock*49.0+518.0*region+602.0,2490)
	if lead < -235 or lead>1300:
		return
	var tint := Color("#292242cf") if region!=3 else Color("#180e22dd")
	for i in 6:
		var x := lead+i*26+sin(time*1.4+i)*4+sin(i)*13
		var y := 208.0+32.0*sin(x*0.004+clock*0.16)+sin(i*1.3)*9+i*4
		var center := Vector2(x,y).round()
		var flap := roundi(sin((clock+i*0.12)*6.0)*3.0)
		c.draw_rect(Rect2(center,Vector2(4,2)),tint)
		for s in [-1,1]:
			var wing := center+Vector2(1+s*3,roundf(flap*0.5))
			c.draw_rect(Rect2(wing,Vector2(3,2)),tint)
			c.draw_rect(Rect2(wing+Vector2(s*2,roundf(flap*0.5)),Vector2(2,1)),tint)


static func carry(c: CanvasItem, region: int, scroll: float, time: float) -> void:
	var heat := region in [2,3,4]
	var clock := floorf(time*24)*0.04166667
	var count: int = [99,61,57,37,79][region]
	for i in count:
		var depth := 0.28+0.20*(i%4)
		var lift := fposmod(i*143.0+clock*(16+i%26),512.0)
		var sway := clock*(0.5+depth)+i
		var drift := clock*(depth*28-5)+sin(sway)*7+sin(lift*0.04+i)*5
		var x := fposmod(i*817.0+drift-scroll*depth,1312.0)-16.0
		var y := 512.0-lift if heat else lift+sin(sway)*6
		var pos := Vector2(x,y).round()
		var opacity := sin(lift*PI/512.0)*(0.35+0.44*depth)
		if region==3 and i%4==0:
			_leaves(c,x,lift,sway,opacity)
		elif heat and i%5!=0:
			var spark := Color("ff9b49") if region!=2 else Color("e4afff")
			c.draw_rect(Rect2(pos,Vector2(2,2+int(i%4==0)*2)),Color(spark,opacity))
			if i%6==0:
				c.draw_rect(Rect2(pos+Vector2(-1,3),Vector2(3,4)),Color(spark,opacity*0.24))
		else:
			var side := 1 if depth<0.4 else (3 if depth>0.8 else 2)
			var ink := Color("e2f5ff") if not heat else SMOKE
			c.draw_rect(Rect2(pos,Vector2(side,side)),Color(ink,opacity))
			if side==3:
				c.draw_rect(Rect2(pos+Vector2(1,-2),Vector2(1,6)),Color(ink,opacity*0.46))


static func _leaves(c: CanvasItem, x: float, lift: float, t: float, opacity: float) -> void:
	var p := Vector2(x+sin(t)*53,lift+13*cos(t)).round()
	var span := sin(t*3)*3
	c.draw_rect(Rect2(p,Vector2(4,3)),Color(Color("d85932"),opacity))
	c.draw_rect(Rect2(p+Vector2(roundf(span),-1),Vector2(4,2)),Color(GOLD,opacity+0.07))
