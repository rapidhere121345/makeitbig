extends "miniature.gd"
## The supply and return line under Hearthside, bolted into the rock.
## The stone covers split the street into six independently heated reaches.
const LENGTH := 2560
const DEPTH := 68
const COLD := ["070c22","151535","1d2142","303157","45486a","676b88","7e8fb6","afcae7"]
const WARM := ["0d0d22","231829","432136","65313a","894632","bd6934","eba25b","ffdc8f"]
const SUPPORT := ["0c102a","211c39","382a45","513348","745162","996a5d","ce9666","ffe2ab"]
const BREAKS := [0,352,784,1280,1592,2096,2560]
var metal: Array
var thaw: bool


func write(output: String) -> bool:
	var sheet := Image.create(LENGTH,DEPTH*2,false,Image.FORMAT_RGBA8)
	for row in 2:
		img = Image.create(LENGTH,DEPTH,false,Image.FORMAT_RGBA8)
		thaw = row==1
		metal = WARM if thaw else COLD
		_cylinder(0,LENGTH,33,[0,1,1,2,2,1,0,1])
		_cylinder(0,LENGTH,16,[0,1,2,3,3,2,2,1,1,1,1,1,0,1,0])
		for bay in BREAKS.size()-1:
			rng.seed = 11445 + 663*bay
			_line(BREAKS[bay],BREAKS[bay+1],bay)
		sheet.blit_rect(img,Rect2i(0,0,LENGTH,DEPTH),Vector2i(0,row*DEPTH))
	return sheet.save_png(output+"mains.png")==OK


func _line(start: int,stop: int,bay: int) -> void:
	var inset := 10 + (bay*9)%17
	var a := start+inset
	var b := stop-18
	# Pipe shadow broken by the old grate below.
	box(a,20,b-a,28,"07091a97")
	for x in range(a,b-11,7):
		box(x,29,3,14,"0d132c")
		box(x,29,1,9,"282038")
	_cylinder(a,b,33,[0,2,3,4,2,1,0,1])
	_cylinder(a,b,16,[0,3,4,5,4,3,4,3,2,1,1,1,0,1,0])
	for i in (b-a)*2:
		var px_x := n(a+2,b-2)
		var y := n(18,28)
		if y<=23:
			box(px_x,y,n(1,3),1,metal[n(2,4)])
		else:
			px(px_x,y,metal[n(1,2)])
	for i in 7:
		var x := n(a+12,b-42)
		var w := n(8,31)
		box(x,19,w,1,metal[6])
		box(x+2,18,w/2,1,metal[5])
		box(x,29,w-5,1,metal[3])
		if thaw and i%2==0:
			box(x+3,21,w/3,1,metal[5])
	for x in range(a+54,b-23,79+bay%3*14):
		_clamp(x)
	for x in [a+3,b-6]:
		_joint(x)
	# The front plate is broken by the keyed arches at each joint.
	for x in [a-1,b+1]:
		_stone(x)
	if not thaw:
		for i in 4:
			_ice(n(a+15,b-22),n(6,18))
			if i%2==0:
				_frost(n(a+44,b-26))


func _cylinder(x: int,end: int,y: int,tones: Array) -> void:
	for i in tones.size():
		box(x,y+i,end-x,1,metal[tones[i]])


func _clamp(x: int) -> void:
	box(x-4,12,9,34,"070e28")
	box(x-3,13,6,31,SUPPORT[3])
	for i in [13,23,32,40]:
		box(x-2,i,3,4,SUPPORT[2 if i==23 else 4])
	for j in [15,31]:
		box(x-6,j,13,7,INK)
		box(x-5,j+1,11,4,SUPPORT[4])
		box(x-5,j+1,9,1,SUPPORT[6])
		_bolt(x,j+3)
	box(x-3,24,6,1,metal[2])
	box(x-3,27,6,1,metal[1])


func _bolt(x: int,y: int) -> void:
	box(x-2,y-1,5,3,SUPPORT[1])
	box(x-1,y-2,3,5,SUPPORT[1])
	box(x-1,y-1,3,3,SUPPORT[5])
	box(x-1,y-1,2,1,SUPPORT[7])


func _joint(x: int) -> void:
	box(x-9,12,18,32,INK)
	for i in [-8,-2,4]:
		for j in [14,32]:
			box(x+i,j,5,12,SUPPORT[3])
			box(x+i+1,j,2,11,SUPPORT[4])
			box(x+i,j,5,2,SUPPORT[5])
			box(x+i+1,j,2,1,SUPPORT[6])
	box(x-11,25,22,8,SUPPORT[0])
	box(x-9,26,18,5,SUPPORT[2])
	for d in [-6,0,6]:
		_bolt(x+d,28)

func _stone(x: int) -> void:
	for i in 4:
		var r: int = [10,8,7,3][i]
		var y := 8+i*10
		box(x-r,y,2*r+1,12,COLD[0])
		box(x-r,y,2*r-1,9,COLD[1])
		box(x-r+2,y,2*r-4,1,COLD[3])
		box(x-r+2,y+1,r,3,COLD[2])
	box(x-6,20,13,15,SUPPORT[0])
	box(x-5,21,10,12,SUPPORT[2])
	_bolt(x-1,26)
	_ice(x,7,10)


func _ice(x: int,r: int,y := 16) -> void:
	var z := n(0,2)
	for i in range(-r,r+1):
		var d := roundi((1-absf(i/float(r)))*(4+z))+n(0,1)
		var h := y-d
		box(x+i,h,1,d+3,COLD[3])
		box(x+i,h,1,d,COLD[4])
		box(x+i,h,1,2,COLD[6 if i<0 else 5])


func _frost(x: int) -> void:
	for i in range(3,10,3):
		var d := n(5,17)
		box(x+i,39,3,4,COLD[3])
		box(x+i,40,2,d*2/3,COLD[4])
		box(x+i,40,1,d,COLD[6])
