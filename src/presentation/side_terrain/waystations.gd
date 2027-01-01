extends RefCounted
## A second bank between the vista and the nearby trees. Place each site
## in road coordinates so that a retreat really returns to the same place.
const River := preload("waterways.gd")
const WORKS := River.WORKS
const MACHINERY := preload(River.SET+"mechanisms.png")
enum { SAFFRON, SKIFF, WHARF, LOOKOUT, MILL, ARCH, LIFT, WINDMILL, BELFRY }
const BANK := 0.32
const LEDGE := 505
const SUMMIT := LEDGE-78
const SITES := [
	[[1280,WHARF,2], [2068,LOOKOUT,3], [3956,WHARF,3], [5822,LOOKOUT,2], [7250,WHARF,2]],
	[[223,ARCH,2], [1510,MILL,3], [3266,ARCH,3], [4540,MILL,2], [5650,ARCH,2], [7350,MILL,3]],
	[],
	[[565,WINDMILL,3], [1934,BELFRY,3], [3892,WINDMILL,2], [5056,BELFRY,2], [6630,WINDMILL,3]],
	[],
]
const HAULS := [[130,1190,3,2],[2500,3760,2,3],[4550,5410,3,3],[6650,7790,2,3]]


static func draw(c: CanvasItem, region: int, camera: float, time: float) -> void:
	if region<2:
		River.traffic(c,region,camera,time)
	var passed := roundi(camera*BANK)
	if region==2:
		for row in HAULS:
			if row[1]-passed>=-240 and row[0]-passed<=1520:
				_lift(c,row,passed,time)
	for spot in SITES[region]:
		var x: int = spot[0]-passed
		if x < -240 or x>1520:
			continue
		var kind: int = spot[1]
		var scale: int = spot[2]
		var top := LEDGE
		if kind in [WINDMILL,BELFRY,LOOKOUT]:
			_terrace(c,x,2 if kind==LOOKOUT else 0)
			top = SUMMIT
		_place(c,kind,x,scale,top)
		match kind:
			WHARF:
				_smoke(c,Vector2(x-7*scale,LEDGE-77*scale),time,scale)
			MILL:
				var hub := Vector2(x+21*scale,LEDGE-29*scale)
				var frame := floori(time*10)%12
				c.draw_texture_rect_region(MACHINERY,Rect2(hub-Vector2(34,32)*scale,Vector2.ONE*64*scale),
					Rect2(frame*64,288,64,64))
				River.foam(c,hub,time,scale)
			WINDMILL:
				var hub := Vector2(x+7*scale,top-60*scale)
				var frame := floori(time*8)%24
				c.draw_texture_rect_region(MACHINERY,Rect2(hub-Vector2.ONE*48*scale,Vector2.ONE*96*scale),
					Rect2(frame%8*96,frame/8*96,96,96))
			BELFRY:
				_smoke(c,Vector2(x+30*scale,top-11*scale),time,scale,Color("25132f"))


static func _terrace(c: CanvasItem, x: int, kind: int) -> void:
	c.draw_texture_rect_region(MACHINERY,Rect2(x-240,LEDGE-96,480,96),Rect2(256+kind*160,352,160,32))


static func _place(c: CanvasItem, id: int, x: int, scale: int, base: int) -> void:
	var span := 96*scale
	var source := Rect2((id%3)*96,(id/3)*96,96,96)
	c.draw_texture_rect_region(WORKS,Rect2(x-span/2,base-span,span,span),source)


# Each winding house supports one continuously loaded, sagging wire rope.
static func _rope_point(a: Vector2, b: Vector2, f: float) -> Vector2:
	return (a.lerp(b,f)+Vector2(0,152.0*f*(1.0-f))).round()


static func _lift(c: CanvasItem, row: Array, passed: int, time: float) -> void:
	var left: int = row[0]-passed
	var right: int = row[1]-passed
	var a := Vector2(left+5*row[2],SUMMIT-69*row[2])
	var b := Vector2(right+5*row[3],SUMMIT-69*row[3])
	var last := a
	for i in range(1,41):
		var p := _rope_point(a,b,i/40.0)
		if p.x>=0 and last.x<=1280:
			c.draw_line(last,p,Color("322242"),3)
			c.draw_line(last-Vector2.DOWN,p-Vector2.DOWN,Color("956899"),1)
		last = p
	for i in 6:
		var fraction := fposmod(time/38.0+i/6.0,1.0)
		var p := _rope_point(a,b,fraction)
		if p.x < -36 or p.x>1316:
			continue
		var ink := Color(Color.WHITE,smoothstep(0,0.032,minf(fraction,1.0-fraction)))
		var cell: int = (i+row[2])%8
		c.draw_texture_rect_region(MACHINERY,Rect2(p-Vector2(22,6),Vector2(48,48)),
			Rect2(32*cell,352,32,32),ink)
	_terrace(c,left,1)
	_terrace(c,right,1)
	_place(c,LIFT,left,row[2],SUMMIT)
	_place(c,LIFT,right,row[3],SUMMIT)


static func _smoke(c: CanvasItem, source: Vector2, time: float, scale: int, smoke := Color("daccd5")) -> void:
	for i in 22:
		var age := fposmod(time*0.32+i/22.0,1.0)
		var x := age*age*29+sin(i*4.7+time)*age*3
		var radius := (1.1+3.7*age)*scale
		var pos := source+Vector2(x,-28*age)*scale
		var hue := Color(smoke,0.29*(1.0-age))
		c.draw_rect(Rect2((pos-Vector2.ONE*radius).round(),Vector2(roundf(2*radius),roundf(radius))),hue)
		c.draw_rect(Rect2((pos-Vector2.ONE*radius*0.8).round(),Vector2.ONE*roundf(1.6*radius)),hue)
