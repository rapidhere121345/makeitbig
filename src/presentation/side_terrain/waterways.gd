extends RefCounted
## The two trade routes have different waterlines. The wooden hull travels
## in world space. Its reflection breaks into short, offset ribbons.
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/passes/"
const WORKS := preload(SET+"tideworks.png")
const SALT := Color("ffc790")
const GLINT := Color("b8faff")


static func traffic(c: CanvasItem, region: int, camera: float, time: float) -> void:
	var winter := region==0
	var age := floorf(time*15.0)/15.0
	var speed := -8.0 if winter else 6.5
	# The skiff moves against the camera on its way to the landing.
	var first_x := 416 if winter else 1060
	var waterline := 450 if winter else 476
	var period := 3040 if winter else 2410
	var x := roundi(fposmod(first_x+age*speed-camera*0.11+380.0,period))-380
	if x < -212 or x>1492:
		return
	var span := 134 if winter else 168
	var y := waterline+roundi(sin(age*1.55)*1.6)
	var source_x := 0 if winter else 96
	var shape := Rect2(source_x,0,96,94)
	var side := -1 if winter else 1
	var glint := SALT if winter else GLINT
	var left := x-span/2
	# Amber or glacial water seen between the strips of reflected timber.
	for i in (10 if winter else 6):
		var ripple := age*1.85+i*7.3
		var length := roundi(span*(0.92-i*0.043))
		var offset := roundi(sin(ripple)*(2.0+i*0.74))
		var line := Rect2(x-length/2+offset,y+i*2,length,2)
		var shine := Color(Color.WHITE,(1-i*0.076)*0.47)
		c.draw_texture_rect_region(WORKS,line,Rect2(source_x,93-i*2,96,1),shine)
		if i%3==1:
			c.draw_rect(Rect2(x+offset*3,y+i*2,16+i*2,1),Color(glint,0.52))
	c.draw_texture_rect_region(WORKS,Rect2(left,y-span,span,span),shape)
	var stern := Vector2(x-side*(span*0.31),y)
	for i in 11:
		var distance := fposmod(age*16.0+i*11.35,96)
		var rise := floorf(sin(i*6.9+age*1.6)*2.0+i%4)
		var at := (stern+Vector2(-side*distance,rise)).round()
		c.draw_rect(Rect2(at,Vector2(7+i%9,2)),Color(glint,0.57*(1.0-distance/96)))
	c.draw_rect(Rect2(x+side*span*0.28,y-1,span*0.12,2),Color(glint,0.58))


static func foam(c: CanvasItem, hub: Vector2, time: float, scale: int) -> void:
	# The lowest paddle lifts out on the left as the mill turns clockwise.
	var bottom := hub+Vector2(-4*scale,26*scale)
	for i in 22:
		var age := fposmod(1.74*time+i*0.761,1.0)
		var t := 2.0*age-1.0
		var pos := bottom+Vector2(-age*(12+i%11)*scale,-(1.0-t*t)*(i%8)*scale)
		var extent := Vector2(2*(1+i%2),2+(i%3))
		c.draw_rect(Rect2(pos.round(),extent),Color(GLINT,0.72*(1.0-age*age)))
	for i in 7:
		var x := (i-3)*scale*6+sin(time*2.0+i*1.75)*scale*2
		c.draw_rect(Rect2(bottom.x+roundf(x),bottom.y+i%3*2,12+i,2),Color(GLINT,0.43))
