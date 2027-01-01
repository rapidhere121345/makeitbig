extends "miniature.gd"
## Ten fixed-size combat bridges. The camera crosses 600 screen pixels,
## so no near detail needs to tile. The highest walkable pixel is y=512.
const LENGTH := 960
const DEPTH := 144
const TOP := 40
const METAL := ["0b091d","26162c","392539","533344","77444b","a15f46","cc8656","ffbf70","ffe690"]
const PALETTES := {
	"iron":["0d0b1d","1e142a","321c31","542938","7a3740","b44733","ee6932","ffac51","ffeb90"],
	"prism":["0a1128","0c2042","172e56","1a4674","2664a4","3f93c2","83c3e5","b3ecea","fff4fe"],
	"blight":["0b0b1b","181628","252436","384037","516045","768443","aabb4a","d4c55d","fff697"],
	"hush":["0c0c21","181635","302550","56396b","754d89","925c99","cc83af","e9b6b8","ffe6c6"]
}
var k: String
var p: Array


func write(out: String) -> bool:
	for site in PALETTES:
		k = site
		p = PALETTES[k]
		rng.seed = 471817+PALETTES.keys().find(k)*317
		img = Image.create(LENGTH,DEPTH,false,Image.FORMAT_RGBA8)
		_foundation()
		_capstones()
		match k:
			"iron":
				_smelter()
			"prism":
				_diamonds()
			"blight":
				_terrarium()
			"hush":
				_carillon()
		if img.save_png(out+"halls/"+k+"_floor.png")!=OK:
			return false
	return true


func _foundation() -> void:
	# Segmented iron arches. A tall, narrow opening under the player
	# lane keeps the horizon separate from the edge of the platform.
	for x in range(-2,LENGTH+1,96):
		for u in 96:
			var half := absf(float(u-48)/47.)
			var y := roundi(84.-sqrt(maxf(0,1-half*half))*24.)
			box(x+u,44,1,y-44,p[1])
			box(x+u,y-9,1,8,p[2])
			box(x+u,y-8,1,1,p[4])
			if u%7==2:
				box(x+u,y-8,1,8,p[1])
			box(x+u,y,1,6,p[0])
		box(x+40,58,16,9,p[0])
		shape([x+39,56,x+57,56,x+52,71,x+44,71],p[3])
		box(x+42,59,12,2,p[5])
		box(x+44,65,8,5,p[2])
	for x in range(-2,LENGTH+1,96):
		box(x-12,57,25,94,p[0])
		box(x-10,59,16,91,p[1])
		box(x-8,59,10,70,p[2])
		box(x-6,59,3,65,p[3])
		for y in [66,70,75,84,114,131]:
			box(x-13,y,26,5,p[0])
			box(x-12,y,24,3,p[2])
			box(x-12,y,13,1,p[4])
		for y in 14:
			px(x+n(-9,6),n(61,135),p[3])
	# Leaves the arch openings transparent all the way to the painting.
	box(0,44,LENGTH,12,p[0])
	for i in range(-3,LENGTH+1,16):
		box(i,48,15,6,p[2])
		box(i,48,15,1,p[4])
		box(i+1,49,8,2,p[3])
		box(i+11,51,3,2,p[1])
	box(0,55,LENGTH,1,p[3])
	box(0,58,LENGTH,1,p[0])


func _capstones() -> void:
	var x := -12
	while x<LENGTH:
		var w := n(18,39)
		var level := n(3,5)
		var y := TOP+n(-1,0)
		box(x-1,y-1,w+1,49-y,p[0])
		box(x,y,w-1,6,p[2])
		box(x+1,y,w-3,3,p[level])
		box(x+1,y,w-3,1,p[level+1])
		box(x+2,y,n(2,8),1,p[level+2])
		box(x+1,y+5,n(3,w-4),1,p[3])
		box(x+w-3,y+1,2,1,p[3])
		if n(0,1)==0:
			var at := x+n(2,w-6)
			box(at,y+1,3,1,p[3])
			box(at+2,y+2,2,2,p[2])
		x += w
	# A clean contact line between the caster and warning marks.
	box(0,43,LENGTH,1,p[2])
	box(0,44,LENGTH,1,p[3])


func _rivet(x: int,y: int,material: Array) -> void:
	oval(x,y,3,3,material[0])
	oval(x,y,2,2,material[4])
	box(x-1,y-2,3,2,material[6])
	px(x-1,y-1,material[8])


func _smelter() -> void:
	for x in range(-2,LENGTH+2,96):
		for v in range(-3,4):
			var at := x+v*10
			var height := n(8,16)
			box(at-5,29,9,13,p[0])
			box(at-4,30,7,10,p[2])
			box(at-4,30,7,1,p[4])
			box(at-2,32,3,6,p[0])
			box(at-1,33,2,4,p[5+absi(v)%2])
			if absi(v)<3:
				box(at-1,35,2,2,p[7])
			box(at-3,63,6,height,p[0])
			box(at-2,63,3,height-1,p[2])
			box(at-2,64,1,height-3,p[4])
		box(x-38,38,77,2,p[1])
		for side in [-1,1]:
			var a: int = x+side*23
			stroke(a,82,x,65,p[0],5)
			stroke(a,82,x,65,p[3],2)
		oval(x,80,16,16,p[0])
		oval(x,80,14,14,p[3])
		oval(x,80,11,11,p[1])
		for i in 8:
			var step := Vector2.from_angle(i*TAU/8)
			stroke(x,80,x+int(17*step.x),80+int(17*step.y),p[2],3)
			px(x+int(13*step.x),79+int(13*step.y),p[5])
		_rivet(x,80,METAL)
		for j in 8:
			var at := x+j*12
			box(at,48,11,7,p[1])
			box(at+1,49,10,3,p[3])
			_rivet(at+5,51,METAL)
		box(x+15,57,64,3,p[5])
		box(x+19,57,57,1,p[7])


func _diamonds() -> void:
	# Fracture the arches with an uneven frost line. Each hanging spear
	# reflects a small bright edge of the aurora.
	for x in range(0,LENGTH,4):
		var at := x+n(-2,2)
		var y := n(52,56)
		var drop := n(2,12)
		if n(0,4)==0:
			drop += n(9,26)
		var width := 1+int(drop*0.10)
		shape([at-width,y,at+width+1,y,at+1,y+drop],p[4])
		stroke(at-width,y,at,y+drop-2,p[6])
		box(at-width,y+1,1,n(1,5),p[7])
		box(at-width-1,y-1,width*2+2,2,p[5])
	for x in range(-2,LENGTH+1,96):
		for j in 4:
			var at := x-21+j*13+n(-4,5)
			var y := n(21,32)
			var tip := at+n(-8,8)
			shape([at-6,38,at-5,y+5,tip,y,at+5,y+6,at+8,38],p[2])
			shape([at-5,38,at-5,y+5,tip,y,at-1,38],p[4])
			stroke(tip,y,at-5,y+5,p[6])
			stroke(at-4,y+6,at-5,37,p[5])
		for near in [0,48]:
			var a: int = x+near
			shape([a-12,51,a,44,a+12,51,a,64],p[0])
			shape([a-8,51,a,46,a+8,51,a,60],p[3])
			shape([a-8,51,a,46,a+8,51],p[6])
			stroke(a,46,a,56,p[5])
			px(a,47,p[8])
			path([a-13,52,a,63,a+13,52],p[4])
	for j in 115:
		var x := n(0,LENGTH)
		var y := n(36,38)
		var w := n(4,15)
		box(x,y,w,39-y,p[5])
		box(x+1,y,w-2,1,p[6])


func _terrarium() -> void:
	for x in range(-2,LENGTH+1,96):
		for side in [-1,1]:
			var b := x+int(side)*n(4,10)
			var root := [x-4,134,b,106,x-3,90,b+12*side,71,b+side*28,60,b+side*38,53]
			for col in [0,2,3]:
				path(root,p[col],7-2*col)
			for i in 9:
				var a := x+int(side)*n(0,26)
				var h := n(2,15)
				shape([a-3,38,a-2,39-h/2,a-6*side,38-h,a+3,39],p[n(2,4)])
				stroke(a,38,a-6*side,39-h,p[4])
	# Trailing vines in front of the bridge face frame hidden wildflowers.
	for x in range(-10,LENGTH,7):
		var y := 49+n(-1,4)
		var drop := n(2,n(7,23))
		var bend := n(0,6)
		var at := x
		oval(x,y,6,3,p[3])
		oval(x,y-1,5,2,p[4])
		box(x-4,y-3,n(2,5),1,p[5])
		for u in drop:
			at = x+roundi(2*sin(bend+u*.26))
			box(at,y+u,2,1,p[2])
			if u%4 == 0:
				oval(at+1,y+u,2,2,p[3])
				box(at-1,y+u-1,2,1,p[5])
		if n(0,5)==1:
			_blossom(at,y+drop)
	for i in 225:
		var x := n(0,LENGTH)
		var y := n(34,38)
		shape([x-5,39,x-2,y,x+2,y+1,x+6,39],p[n(3,5)])
		if n(0,8)==0:
			_blossom(x,y-2)


func _blossom(x: int,y: int) -> void:
	oval(x,y,3,2,"862539")
	oval(x-1,y+1,2,2,"cf3548")
	box(x-1,y,4,2,"f97941")
	box(x-1,y-1,2,1,"ffcd63")
	px(x,y,"fff6bb")


func _carillon() -> void:
	# Broken snowy cornice. Bronze pendants form a row of softer bells
	# below each cracked keystone.
	for x in range(-2,LENGTH+1,96):
		for side in [-1,1]:
			var a: int = x+14*side
			var y := n(15,23)
			box(a-2,y,5,39-y,p[1])
			box(a-1,y,1,38-y,p[4])
			box(a-4,y-2,9,4,p[2])
			box(a-3,y-2,6,1,p[6])
			shape([x-9,38,x-6,27,x,18,x+6,27,x+9,38],p[0])
		path([x-6,36,x,25,x+6,36],p[4])
		_rivet(x,33,METAL)
		for i in 8:
			var at := x+12*i
			path([at-4,51,at,48,at+4,51,at,54,at-4,51],METAL[5])
			px(at-1,49,METAL[7])
		for i in range(-1,2):
			var at := x+48+i*18
			var end := 75+(9 if i==0 else n(0,5))
			box(at,61,2,end-61,p[0])
			for y in range(63,end,3):
				box(at-1,y,2,1,METAL[4])
			oval(at,end+10,2,2,METAL[4])
			oval(at,end,5,4,METAL[2])
			shape([at-5,end,at+5,end,at+6,end+6,at+9,end+9,at-9,end+9,at-6,end+6],METAL[2])
			box(at-4,end,3,6,METAL[4])
			box(at-3,end-2,2,5,METAL[5])
			box(at-8,end+7,17,2,METAL[4])
			box(at-7,end+7,9,1,METAL[6])
	for x in range(0,LENGTH,4):
		var y := 37+roundi(1.4*sin(x*.16))
		box(x,y,6,40-y,p[5])
		box(x,y-1,5,1,p[7])
		if n(0,6)==0:
			box(x,39,3,n(1,5),p[5])
