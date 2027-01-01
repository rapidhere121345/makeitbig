extends "miniature.gd"
## Hand-painted at one pixel for every two street pixels. The centre of
## the enamel plate is (32,16). Its feet land on the top of each stall.
const STEEL := "3a3951"
const IRON := "212137"
const RUST := "7c4232"
const GOLD := "e4a25a"
const SHADE := "4c2929"
const MOON := "d7eeff"
const FROST := "7c96c2"
const OAK := "905039"
const PINE := "12445a"
const BARK := "3b2130"
const BRASS := "b57139"
const COLD := "5bb3da"


func write(folder: String) -> bool:
	var atlas := Image.create(64*3,48*2,false,Image.FORMAT_RGBA8)
	for i in 6:
		img = Image.create(64,48,false,Image.FORMAT_RGBA8)
		match i:
			0: _board()
			1: _wardrobe()
			2: _chimney()
			3: _target()
			4: _obelisk()
			5: _gate()
		atlas.blit_rect(img,Rect2i(0,0,64,48),Vector2i(64*(i%3),48*(i/3)))
	return atlas.save_png(folder+"signboards.png")==OK


func _bolt(x: int,y: int,lit := true) -> void:
	box(x-1,y-1,3,3,INK)
	box(x-1,y-1,2,2,GOLD if lit else FROST)
	px(x-1,y-1,CREAM if lit else MOON)
	px(x,y,BRONZE if lit else STEEL)


func _batten(x: int,y: int,w: int) -> void:
	box(x-1,y-1,w+2,5,INK)
	box(x,y,w,3,SHADE)
	box(x,y,w,2,OAK)
	box(x,y,w,1,"c98751")
	for a: int in [x+1,x+w-2]:
		box(a-1,y,3,4,IRON)
		_bolt(a,y+1)


func _prop(x: int,y: int,a: int,b: int,metal := false) -> void:
	stroke(x-2,y-2,a-2,b-2,INK,5)
	stroke(x-1,y-1,a-1,b-1,STEEL if metal else SHADE,3)
	stroke(x-1,y-1,a-1,b-1,FROST if metal else GOLD)
	stroke(x,y-1,a,b-1,STEEL if metal else OAK)


func _snow(x: int,y: int,w: int) -> void:
	box(x-1,y,w+2,2,"4e587a")
	box(x,y,w,2,FROST)
	box(x+1,y,w-2,1,MOON)
	box(x+2,y-1,w/2,2,MOON)
	px(x+w-1,y,MOON)
	px(x+2,y+2,FROST)
	px(x+2,y+1,MOON)
	px(x+4,y-1,"fffafa")


func _tablet(tint: String, ice := false) -> void:
	# Octagonal bezel with a cool edge facing the sky and a warm
	# reflection under the stone. It stays put when the button expands.
	var light := COLD if ice else GOLD
	var edge := "316790" if ice else BRASS
	for i in range(12,7,-1):
		var bevel := i/2
		var color: String = [tint,IRON,edge,STEEL if ice else SHADE,INK][i-8]
		for y in range(-i,i+1):
			var over := maxi(0,absi(y)-i+bevel)
			box(32-i+over,16+y,1+2*(i-over),1,color)
	box(27,5,11,1,light)
	stroke(22,12,28,6,light)
	stroke(37,6,42,11,edge)
	box(22,12,1,8,light)
	box(27,26,11,1,edge)
	for y in [8,24]:
		_bolt(24,y,not ice)
		_bolt(40,y,not ice)
	px(27,5,MOON)
	px(28,5,CREAM)
	px(22,16,CREAM)


func _board() -> void:
	_prop(32,24,33,39)
	for s in [-1,1]:
		_prop(32+s*4,34,32+s*10,26)
		_bolt(32+s*3,35)
	_batten(19,24,27)
	_batten(16,9,33)
	for side: int in [18,46]:
		box(side-2,13,5,11,INK)
		box(side-1,13,3,10,"6f1c31")
		box(side-1,13,1,9,"ce4731")
		px(side,19,GOLD)
		px(side,22,INK)
		_snow(side-2,7,7)
	_tablet("321c32")
	_snow(26,3,13)


func _wardrobe() -> void:
	for side: int in [-1,1]:
		var foot := 32+side*27
		_prop(32+side*4,22,foot,39)
		box(foot-2,37,5,5,INK)
		box(foot-1,38,3,3,RUST)
		box(foot-1,39,3,1,BRASS)
		_bolt(foot,39)
		_snow(foot-2,36,4)
		_bolt(32+side*15,32)
		var x := 32+side*13
		box(x-2,13,5,13,INK)
		box(x-1,12,3,12,PINE)
		box(x-1,14,1,10,COLD)
		box(x-1,21,3,1,GOLD)
		px(x,23,INK)
	_batten(14,11,37)
	_snow(13,9,11)
	_snow(41,9,7)
	_tablet(PINE)
	_snow(26,3,11)


func _chimney() -> void:
	# Tempered iron legs extend to either side of the flue.
	for side: int in [-1,1]:
		var x := 32+side*9
		var end := x+3
		_prop(x,16,end,36,true)
		_prop(32+side*15,19,x+1,29,true)
		box(end-2,34,5,4,INK)
		box(end-1,35,3,1,STEEL)
		_bolt(end,35)
		_bolt(x+1,26,false)
		stroke(end,36,end+side,36,GOLD)
	_batten(25,36,21)
	_batten(16,17,33)
	for x in [15,47]:
		box(x,12,3,6,INK)
		box(x+1,13,1,4,"e06930")
		px(x+1,14,"ffdd6b")
	_tablet("391f24")
	box(28,27,9,1,"e47331")
	box(30,27,5,1,HONEY)


func _target() -> void:
	_prop(32,23,32,39)
	for s in [-1,1]:
		_prop(32+s*7,23,32+s*13,40)
		_bolt(32+s*11,33)
	_batten(20,26,25)
	for s: int in [-1,1]:
		var x := 32+s*15
		stroke(x-1,5,32-s*12,29,INK,3)
		stroke(x,6,32-s*12,30,GOLD)
		for j in 5:
			var vx := x-s*j
			var vy := 6+j
			stroke(vx-1,vy-1,vx-1,vy-4,INK,3)
			stroke(vx,vy,vx,vy-2,"ffebce")
			stroke(vx-1,vy,vx+3*s-1,vy,INK,3)
			stroke(vx,vy+1,vx+2*s,vy+1,"d7522d")
		stroke(x,6,x-6*s,12,BRASS)
		px(x,6,CREAM)
	_tablet("4f1c25")
	_snow(25,3,12)


func _obelisk() -> void:
	for side: int in [-1,1]:
		var x := 32+side*7
		stroke(32+side*12,19,x,30,INK,3)
		stroke(32+side*12,19,x,30,BRASS,2)
		stroke(x,30,32,37,INK,3)
		stroke(x,30,32,37,COLD,2)
		stroke(32+side*12,17,32+side*15,8,INK,2)
		stroke(32+side*12,17,32+side*15,8,COLD)
		_bolt(x,30,false)
	shape([29,26,32,36,35,26],"134378")
	box(32,27,1,7,"86ffff")
	px(32,32,MOON)
	_tablet("0b2545",true)
	_bolt(32,4,false)


func _gate() -> void:
	for side: int in [-1,1]:
		var x := 32+side*15
		_prop(x,16,32+side*21,12)
		_prop(x,16,32+side*21,20)
	_batten(12,15,41)
	for x in [16,48]:
		_bolt(x,16)
	_tablet(SHADE)
