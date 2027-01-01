extends RefCounted
## Native cursor art. The same tip and angle mark a cold arrow and a lit
## interactable. The sight has a clear centre so the aimed pixel stays visible.
const ARROW := [
	"##",
	"#W###",
	"#WWWG###",
	".#WIIIGG###",
	".#IQWIIIIIG###",
	".#IGQWIIIIIIHG###",
	"..#IGQWIIHHHHHBBM##",
	"..#IHGQWHHGGM###",
	"..#HGGGQWGM#",
	"...#HGBBQW#",
	"...#HGBMBWI#",
	"...#HGB#.BWI#",
	"....#GB#..BWI##...#",
	"....#GB#...BWI#..#J#",
	"....#BM#....BWI##JJ#",
	".....#M#....#BWIJIJ#",
	".....##......#BJWJM#",
	".....#.......#JIJWG#",
	"............#JJJMGWG#",
	"...........#JJMM##GWI#",
	"............###...#GI#",
	"...................##",
]
const INK := Color("060b17")
const HOT := Color("fffbe7")
const GOLD := Color("ffc666")
const JADE := Color("42f9de")
const SHAPES := [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_CROSS]
const PALETTE := {
	"#":INK, "W":HOT, "I":Color("ffe7a3"), "H":GOLD, "G":Color("dc8733"),
	"B":Color("733c25"), "M":Color("253042"), "Q":Color("fff1bc"), "J":Color("ba7135")
}
const LIT := {
	"H":Color("87fff2"), "G":JADE, "B":Color("167a84"), "M":Color("143556"),
	"Q":Color("7fedf3"), "J":JADE, "I":Color("ddfff4")
}
var _scale := 0


static func resolution(size: Vector2i) -> int:
	return 2 if mini(size.x,roundi(size.y*16.0/9.0))>=2400 else 1


static func hotspot(shape: int, zoom: int) -> Vector2:
	if shape==Input.CURSOR_CROSS:
		return Vector2(14,14)*zoom
	return Vector2(1,1)*zoom


static func sprite(shape: int, zoom: int) -> Image:
	var sprite_size := 29 if shape==Input.CURSOR_CROSS else 24
	var img := Image.create_empty(sprite_size,sprite_size,false,Image.FORMAT_RGBA8)
	if shape==Input.CURSOR_CROSS:
		_sight(img)
	else:
		var lit := shape==Input.CURSOR_POINTING_HAND
		for y in ARROW.size():
			for x in ARROW[y].length():
				var key: String = ARROW[y][x]
				if key!=".":
					img.set_pixel(x,y,LIT.get(key,PALETTE[key]) if lit else PALETTE[key])
		if lit:
			for dot in [Vector2i(19,6),Vector2i(7,18)]:
				_glint(img,dot)
	if zoom==2:
		img.resize(sprite_size*2,sprite_size*2,Image.INTERPOLATE_NEAREST)
	return img


static func _glint(img: Image, point: Vector2i) -> void:
	for axis in [Vector2i.RIGHT,Vector2i.DOWN]:
		for i in range(-2,3):
			var p: Vector2i = point+axis*i
			img.set_pixelv(p,HOT if i==0 else JADE if absi(i)==1 else INK)


static func _sight(img: Image) -> void:
	const CENTER := Vector2i(14,14)
	for y in 29:
		for x in 29:
			var dx := absi(x-CENTER.x)
			var dy := absi(y-CENTER.y)
			var radius := roundi(sqrt(dx*dx+dy*dy))
			var offset := mini(dx,dy)
			var distance := maxi(dx,dy)
			if offset>=1 and radius in [8,9,10]:
				img.set_pixel(x,y,GOLD if radius==9 and offset>=2 else INK)
			if offset<=1 and distance>=3:
				img.set_pixel(x,y,(HOT if distance<=7 else JADE) if offset==0 and distance in range(4,14) else INK)
			if dx+dy==13 and offset==6:
				img.set_pixel(x,y,HOT)


func refresh(window: Window, use_system: bool) -> void:
	var factor := 0 if use_system else resolution(window.size)
	if _scale==factor:
		return
	if factor==0:
		clear()
		return
	_scale = factor
	for shape in SHAPES:
		Input.set_custom_mouse_cursor(ImageTexture.create_from_image(sprite(shape,_scale)),shape,hotspot(shape,_scale))


func clear() -> void:
	if _scale>0:
		for shape in SHAPES:
			Input.set_custom_mouse_cursor(null,shape)
		_scale = 0
