extends RefCounted
## The residents' news, told along the road. The same milestones light
## the windows, move the tabby and bring hot water to the east gate.
const Ground := preload("res://src/presentation/grounding_effects.gd")
const PACK := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const MAINS := preload(PACK+"/mains.png")
const GOODS := preload(PACK+"/cargo.png")
const DISTRICTS := [0,352,784,1592,2560]
enum Kind { VALVE, DIAL, VENT, SLED, FRUIT, FOX, KETTLE, SCARF, LANTERN }
const HARDWARE := {
	155:Kind.VENT, 352:Kind.VALVE, 784:Kind.DIAL, 1180:Kind.VENT,
	1592:Kind.VALVE, 2096:Kind.DIAL, 2340:Kind.VENT,
}


static func _piece(c: CanvasItem,kind: int,at: Vector2,tint := Color.WHITE) -> void:
	var extent := Vector2(160,72)
	var uv := Vector2(160*(kind%3),160*(kind/3)+44)
	c.draw_texture_rect_region(GOODS,Rect2(at.round()-extent/2,extent),Rect2(uv,extent),tint)


static func _street_item(c: CanvasItem,kind: int,p: Vector2,w: int,h: int) -> void:
	if p.x < -80 or p.x > 1360:
		return
	Ground.draw_contact(c,p-Vector2(0,2),Vector2(w,10),0.61)
	_piece(c,kind,p-Vector2(0,h/2),Color("efeafa"))


static func front(c: CanvasItem,scroll: float,time: float,stage: int) -> void:
	if stage>=1:
		var kettle := Vector2(roundf(190-scroll),517)
		_street_item(c,Kind.KETTLE,kettle,42,32)
		if kettle.x>-22:
			_steam(c,kettle+Vector2(16,-19),time*0.72)
		var sash := Vector2(roundf(2275-scroll),502)
		_street_item(c,Kind.SCARF,sash,28,48)
	if stage>=2:
		_street_item(c,Kind.SLED,Vector2(2102-scroll,496),102,52)
	if stage==4:
		_street_item(c,Kind.FRUIT,Vector2(2140-scroll,509),52,29)
		_street_item(c,Kind.FOX,Vector2(954-scroll,506),50,30)


static func _steam(c: CanvasItem,p: Vector2,time: float) -> void:
	for i in 7:
		var t := fposmod(time+i*0.142,1.0)
		var at := p+Vector2(9*t+3*sin(13*t-time*8),-30*t)
		var w := 1+roundi(t*3)
		c.draw_rect(Rect2(at.round()-Vector2(w,0),Vector2(2*w,3)),Color("c4daff",0.47*(1-t)))


static func below(c: CanvasItem,scroll: float,time: float,stage: int) -> void:
	var heat: int = DISTRICTS[stage]
	var cam := roundi(scroll)
	for hot in [false,true]:
		var left := maxi(cam,0 if hot else heat)
		var right := mini(cam+1280,heat if hot else 2560)
		if right>left:
			c.draw_texture_rect_region(MAINS,Rect2(left-cam,544,right-left,68),
				Rect2(left,68 if hot else 0,right-left,68),Color("eee4df" if hot else "a4aee4"))
	for pipe: int in HARDWARE:
		var kind: int = HARDWARE[pipe]
		var p := Vector2(pipe-cam,564)
		if p.x< -66 or p.x>1346: continue
		var hot := pipe<=heat
		var hum := time*2+pipe*0.2
		if hot:
			Ground.draw_pool(c,p,108,Ground.AMBER,0.18+0.03*sin(hum))
		var casing := Color("f8dcc9") if hot else Color("555d94")
		if kind==Kind.VENT and not hot:
			casing = Color("322f6e")
		var valve := kind==Kind.VALVE and hot and stage<4
		var cycle := fposmod(time+pipe*0.031,6.5)
		var knock := valve and cycle<0.94 and fposmod(cycle,0.35)<0.075
		_piece(c,kind,p+Vector2.UP if knock else p,casing)
		if kind==Kind.DIAL:
			_gauge(c,p+Vector2(-1,1),hot,stage,hum)
		if kind==Kind.VENT and hot:
			Ground.draw_pool(c,p,64,Ground.AMBER,0.18+0.06*sin(hum+2))
		if valve and cycle>=1 and cycle<2.15:
			_steam(c,p-Vector2(13,10),cycle-1)


# The dial rests at its low stop until this section fills.
static func _gauge(c: CanvasItem,center: Vector2,hot: bool,stage: int,time: float) -> void:
	var paper := Color("f5bc8c") if hot else Color("817ca3")
	c.draw_circle(center,10,paper)
	for i in 11:
		var axis := Vector2.from_angle(-3.58+0.4*i)
		c.draw_line(center+(axis*8).round(),center+(axis*10).round(),Color("342439"),1)
	var angle := -3.52
	if hot:
		angle = -0.58 if stage==4 else -1.27+0.11*sin(time)
	var arm := Vector2.from_angle(angle)
	c.draw_line(center-(arm*4).round(),center+(arm*9).round(),Color("9f2229" if hot else "381d43"),2)
	c.draw_circle(center,2.5,Color("4a1626"))
	c.draw_rect(Rect2(center-Vector2.ONE,Vector2(2,2)),Color("ec7954" if hot else "965c66"))


static func festival(c: CanvasItem,scroll: float,time: float) -> void:
	for j in 14:
		var u := fposmod(time*0.027+j*0.173,1.0)
		var p := Vector2(57+j*121+24*sin(time*0.35+j)-scroll*0.36,310-u*352).round()
		var fade := sin(u*PI)
		if p.x < -48 or p.x > 1328: continue
		Ground.draw_pool(c,p,68,Ground.AMBER,fade*0.32)
		_piece(c,Kind.LANTERN,p,Color(1,1,1,fade))
