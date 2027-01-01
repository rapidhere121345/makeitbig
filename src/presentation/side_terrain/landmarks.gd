extends RefCounted
## Pass the near trees and the pilasters quickly. The background ridge and
## the battlements take much longer to cross than the intervening scrub.
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/passes/"
const LIGHT := preload("res://src/presentation/grounding_effects.gd")
const OUTER := preload(SET+"oldroad.png")
const WOOD := preload(SET+"spandrels.png")
const STONE := preload(SET+"remnants.png")
enum { FIR, ARCH, BIRCH, HOUSE, OAK, STACK, PILLAR, WILLOW, SPRING,
	CRANE, ORE, ADIT, WINDOW, FLAG, FLAME, WAGON, LAMP, CART,
	SPRUCE, WRECK, STAG, MAST, FISH, SMELTER, PICK, HUSK, ASH }
const MILES := 5152
# Each group is authored left to right. The sign of the span sets the facing.
const INDEX := [
	[[65,FIR,472],[222,FIR,-262],[1330,ARCH,366],[1798,SPRUCE,-340],[2260,WRECK,182],
	[2758,FIR,-318],[3080,LAMP,151],[3432,STAG,293],[3940,BIRCH,-310],[4630,ARCH,-258]],
	[[58,PILLAR,-262],[1170,SPRING,375],[1640,MAST,219],[2480,WILLOW,-412],
	[3350,LAMP,154],[3910,FISH,-250],[4775,WILLOW,328]],
	[[183,CRANE,472],[1175,SMELTER,-269],[1798,CART,185],[2635,ADIT,310],[3240,ORE,163],
	[3685,PICK,-276],[4250,CART,-174],[4850,ORE,193]],
	[[76,STACK,316],[1150,ASH,-396],[1720,WAGON,207],[2410,HOUSE,-417],
	[2940,OAK,247],[3480,STACK,-198],[4290,HUSK,345],[4800,WAGON,-153]],
	[],
]


# Across the full road the Ranger can pass more than fourteen thousand
# pixels of near scenery. Each stretch has its own spacing and landmarks.
const CROSSINGS := [
	[[335,SPRUCE,-422],[774,WRECK,206],[1720,FIR,336],[2110,BIRCH,-241],[2942,STAG,334],
	[3662,LAMP,-144],[3938,SPRUCE,320],[4860,FIR,-216]],
	[[332,MAST,298],[1148,FISH,-204],[1976,WILLOW,449],[2828,PILLAR,-178],
	[3160,ARCH,321],[3680,LAMP,151],[4410,SPRING,-312]],
	[[194,CRANE,-374],[1050,CART,196],[1420,ORE,-191],[2322,SMELTER,308],
	[3498,PICK,-286],[4204,LAMP,-133],[4816,CART,-151]],
	[[248,HUSK,336],[902,STACK,-260],[1328,WAGON,-186],[2265,ASH,396],
	[2992,LAMP,179],[3890,OAK,318],[4586,HOUSE,-266]],
	[],
]
const APPROACH := [
	[[192,ARCH,-302],[810,FIR,224],[1491,SPRUCE,455],[2260,LAMP,152],
	[3072,STAG,-267],[3938,BIRCH,341],[4306,WRECK,-168],[4880,SPRUCE,-236]],
	[[74,WILLOW,-328],[893,PILLAR,230],[1460,MAST,-273],[2462,ARCH,-307],
	[3092,FISH,286],[4118,WILLOW,366],[4700,PILLAR,-266]],
	[[310,PICK,302],[1070,ADIT,289],[1870,ORE,200],[2670,CRANE,397],
	[3192,CART,-173],[4064,SMELTER,-272],[4865,ORE,-151]],
	[[209,WAGON,168],[628,HUSK,-381],[1800,ASH,-362],[2646,STACK,-236],
	[3262,HOUSE,368],[3858,OAK,-210],[4470,ASH,296]],
	[],
]
const STRETCHES := [INDEX,CROSSINGS,APPROACH]
const SHEETS := [STONE,WOOD,OUTER]


static func _stamp(canvas: CanvasItem, id: int, x: float, size: int, y: int, hue: Color) -> void:
	if (x+absi(size)*0.5)<0 or (x-absi(size)*0.5)>1280:
		return
	var source := Rect2((id%3)*192,((id%9)/3)*192,192,192)
	var area := Rect2(roundf(x-absi(size)*0.5),y-absi(size),size,absi(size))
	# Icicles below the plinth and loose cords under the mast rest in the snow.
	if id in [STAG, MAST, WRECK]:
		area.position.y += roundi(absi(size)*0.05)
	canvas.draw_texture_rect_region(SHEETS[id/9],area,source,hue)


static func draw(c: CanvasItem, region: int, camera: float, t: float) -> void:
	# A few tall pines behind the ridge stand out most clearly during movement.
	if region==4:
		# Keep the windows at the two ends of the vista, leaving a silhouette
		# against the sky for the much larger encounters in this region.
		var drift := roundf(clampf((camera-10100.0)*0.004,-38,38))
		for sign_x in [-1,1]:
			var edge: int = 640-680*sign_x-roundi(drift)
			_stamp(c,WINDOW,edge,sign_x*323,506,Color.WHITE)
			_stamp(c,FLAG,edge+sign_x*73,sign_x*171,506,Color.WHITE)
			var torch_x: int = edge+sign_x*142
			_stamp(c,FLAME,torch_x,110,506,Color.WHITE)
			_fire(c,Vector2(torch_x,421),t*1.4+sign_x,33)
	if region==0:
		var wood := roundf(camera*0.35)
		for i in range(floori(wood/832.0),floori(wood/832.0)+3):
			var x := i*832-wood+110+posmod(i*153,239)
			var height := 180+posmod(i*73,128)
			var pine := Color("a9caed")
			if i%3==1:
				_stamp(c,BIRCH,x+156,207,506,pine)
			else:
				_stamp(c,FIR,x-83,-height+77,506,pine)
			_stamp(c,FIR,x+37,height,506,pine)
			if i%3==0:
				_stamp(c,FIR,x+149,-height+33,506,pine)
	var distance := roundf(camera*0.68)
	var start := floori((distance-264)/MILES)
	for step in range(start,start+2):
		for item in STRETCHES[posmod(step,STRETCHES.size())][region]:
			var x: float = item[0] + step*MILES-distance
			if x < -275 or x>1555:
				continue
			var id: int = item[1]
			var width: int = item[2]
			_stamp(c,id,x,width,506,Color.WHITE)
			var base := Vector2(x,506)
			match id:
				HOUSE:
					_fire(c,base+Vector2(-0.148*width,-0.114*abs(width)),t,23)
				LAMP:
					_fire(c,base+Vector2(0.17*width,-0.679*abs(width)),t,9)
				SPRING:
					_spring(c,base+Vector2(0.114*width,-0.605*abs(width)),t,width)
				ADIT:
					for s in [-1,1]:
						_fire(c,base+Vector2(s*0.224*width,-0.36*abs(width)),t+float(s),9)
				SMELTER:
					_fire(c,base+Vector2(0.009*width,-0.285*absi(width)),t,26)
				HUSK:
					_fire(c,base+Vector2(-0.172*width,-0.186*absi(width)),t,19)
				ORE, CART, PICK:
					_minerals(c,base,absi(width),t)


static func _spring(c: CanvasItem, spout: Vector2, t: float, size: float) -> void:
	var scale := size/192.0
	for i in 26:
		var u := fposmod(t*1.12+float(i)*0.27,1.0)
		var wave := Vector2(10*smoothstep(0.0,0.24,u)+posmod(i*3,17)-8,u*96.0)
		var p := (spout+wave*scale).round()
		var shine := Color("83ece9") if i%3==0 else Color("ffffff")
		c.draw_rect(Rect2(p,Vector2(2,4+posmod(i,9))),Color(shine,sin(u*PI)*0.55))
	for i in 10:
		var u := fposmod(t*2.0+i*0.11,1.0)
		var p := spout+Vector2(10+(i%2*2-1)*u*(10+i),96-sin(u*PI)*(4+i))*scale
		c.draw_rect(Rect2(p.round(),Vector2(3,3)),Color(Color("a5faff"),(1-u)*0.61))


static func _fire(c: CanvasItem, center: Vector2, t: float, size: float) -> void:
	var flicker := sin(t*4.1)*2+sin(t*8.5)*2.4
	LIGHT.draw_pool(c,center,2.8*size+flicker,Color("fb7721"),0.27)
	if size<16:
		c.draw_rect(Rect2(center.round()-Vector2(2,3),Vector2(5,6)),Color(Color("ffcf66"),0.6+flicker*0.08))
		return
	for i in 12:
		var u := fposmod(t*0.75+i*0.117,1.0)
		var x := size*0.5*sin(i+u*3)+size*0.3*u
		var y := -u*u*size*1.7
		var p := (center+Vector2(x,y)).round()
		c.draw_rect(Rect2(p,Vector2(2,4)),Color(Color("ffaa44"),(1-u)*0.88))


static func _minerals(c: CanvasItem, base: Vector2, size: float, t: float) -> void:
	var center := base-Vector2(0,size*0.34)
	var pulse := 0.45+0.39*sin(t*1.4)
	LIGHT.draw_pool(c,center,size*0.55,Color("9233ed"),0.09+pulse*0.2)
	for i in 8:
		var u := fposmod(t*0.29+i*0.123,1.0)
		var p := center+Vector2(sin(i*1.17)*0.28,-u*0.33)*size
		c.draw_rect(Rect2(p.round(),Vector2(3,3)),Color(Color("eda1ff"),sin(u*PI)*0.64))
