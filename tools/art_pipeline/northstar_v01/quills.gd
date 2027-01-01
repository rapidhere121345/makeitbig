extends RefCounted
## Nine marks for Iven's trial ledger. Columns record an unknown, single
## or double release. Frost, gold and jade match the three growth states.
const W := 28
const INK := Color("0b0f1c")
const STONE := Color("38425e")
const BRASS := Color("ad7443")
const SUN := Color("ffe59f")
const HUES := [
	["374778","6593dc","aadfff","f0f6ff"],
	["96432d","dc802b","ffce5a","fff7c1"],
	["135876","16ad97","82ffd2","ecffef"],
]
var _page := Image.create(W*3,W*3,false,Image.FORMAT_RGBA8)
var _start: Vector2i


func write(folder: String) -> bool:
	for tone in 3:
		for arrows in 3:
			_start = Vector2i(arrows,tone)*W
			_rim()
			var ramp := PackedColorArray()
			for swatch in HUES[tone]:
				ramp.append(Color(swatch))
			if arrows==0:
				_gem(ramp)
			elif arrows==1:
				_bolt(ramp)
			else:
				_fork(ramp)
	return _page.save_png(folder+"quills.png")==OK


func _plot(x: int,y: int,c: Color) -> void:
	_page.set_pixel(x+_start.x,y+_start.y,c)


func _rim() -> void:
	for y in range(1,27):
		for x in range(1,27):
			var d := Vector2(x-13.5,y-13.5).length()
			if d>12.6:
				continue
			var c := INK
			if d>10.62 and d<11.72:
				c = BRASS if y>6 else SUN
			elif d>9.1 and d<10.3:
				c = STONE
			elif d<9.0:
				c = Color("162542") if x+y<27 else Color("1d3451")
			_plot(x,y,c)
	for x in [2,24]:
		_plot(x,13,SUN)
		_plot(x+1,14,BRASS)


func _fork(h: PackedColorArray) -> void:
	# One feather divides into two shafts.
	var half := [
		"......000000..",
		"....00233330..",
		"..0023344430..",
		".02334444430..",
		".0023444330...",
		"...02430320...",
		"..02430020....",
		".02430.00.....",
		"02430.........",
		"3430..........",
		"430...........",
		"30............",
		"30............",
		"30.00.........",
		"30230.........",
		"32430.........",
		"24320.........",
		"4320..........",
		"320...........",
		"20............",
		"0.............",
	]
	for y in half.size():
		for x in 14:
			var mark: String = half[y][x]
			if mark==".":
				continue
			var hue := INK if mark=="0" else h[int(mark)-1]
			_plot(14+x,3+y,hue)
			if x>0 or y>=9:
				_plot(13-x,3+y,hue.darkened(0.09))


func _bolt(h: PackedColorArray) -> void:
	# Two-tone feather, bright shaft and hollow steel barb.
	var pattern := [
		"...........00000",
		"........00033330",
		"......0023444430",
		".....02334444430",
		"....003334443320",
		".......02443320.",
		"......02430320..",
		".....02430020...",
		"....02430.00....",
		"..002430........",
		".012430.........",
		".0243020........",
		".2430220........",
		"1240220.........",
		"210220..........",
		"10110...........",
	]
	for y in pattern.size():
		for x in 16:
			var mark: String = pattern[y][x]
			if mark==".":
				continue
			var px := x+8-floori((y+1)*0.35)
			var py := y+roundi(y*0.34)+3
			var hue := INK if mark=="0" else h[int(mark)-1]
			_plot(px,py,hue)
			if y<15 and roundi((y+1)*0.34)>roundi(y*0.34):
				_plot(px,py+1,hue)


func _gem(h: PackedColorArray) -> void:
	for y in range(-7,8):
		for x in range(-6,7):
			var d := absi(x)*1.3+absi(y)
			if d<=7.0:
				_plot(14+x,14+y,h[3 if d<2.6 else 0 if d>=5.1 else 2 if x<=y else 1])
