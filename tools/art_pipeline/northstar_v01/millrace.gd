extends "miniature.gd"
## Paint each angle directly on the sprite grid. The windmill repeats every
## quarter turn and the waterwheel every eighth, both around fixed bearings.
const WALNUT := "22152a"
const SHALE := "30233a"
const PLUM := "533341"
const COPPER := "ba6949"
const CORD := "8c4540"
const KHAKI := "e1a86b"
const LIMESTONE := "ffda9a"
const PLANK := "905140"
const BRACE := "566082"
const COPING := "e9af73"


func write(output: String) -> bool:
	var atlas := Image.create(768,384,false,Image.FORMAT_RGBA8)
	for frame in 24:
		img = Image.create(96,96,false,Image.FORMAT_RGBA8)
		_sails(0.31+TAU*frame/96.0)
		atlas.blit_rect(img,Rect2i(0,0,96,96),Vector2i(frame%8,frame/8)*96)
	for frame in 12:
		img = Image.create(64,64,false,Image.FORMAT_RGBA8)
		_water(TAU*frame/96.0)
		atlas.blit_rect(img,Rect2i(0,0,64,64),Vector2i(frame*64,288))
	for frame in 8:
		img = Image.create(32,32,false,Image.FORMAT_RGBA8)
		_bucket(frame)
		atlas.blit_rect(img,Rect2i(0,0,32,32),Vector2i(frame*32,352))
	for ledge in 3:
		img = Image.create(160,32,false,Image.FORMAT_RGBA8)
		_terrace(ledge)
		atlas.blit_rect(img,Rect2i(0,0,160,32),Vector2i(256+ledge*160,352))
	return atlas.save_png(output+"passes/mechanisms.png")==OK


func _sails(phase: float) -> void:
	for y in 96:
		for x in 96:
			var pos := Vector2(x-48,y-48)
			var arm := Vector2.from_angle(phase+roundf((pos.angle()-phase)/(PI*0.5))*PI*0.5)
			var along := roundi(pos.dot(arm))
			var crosswise := roundi(arm.cross(pos))
			if along>=44 or crosswise < -1 or crosswise>10:
				continue
			var sun := arm.y<0.0 or arm.x>0.3
			if crosswise<=1:
				if along < 43:
					px(x,y,WALNUT if crosswise!=0 else (COPPER if sun else PLANK))
				continue
			if along<10:
				continue
			# Amber canvas on its thin, dark lattice. Leave the first rib
			# and the tip open to break the four solid rectangles.
			if (along-10)%4==0:
				px(x,y,PLUM if sun else WALNUT)
			elif crosswise==9 and along<=42:
				px(x,y,SHALE)
			elif along>14 and along<39 and crosswise<9:
				var linen := LIMESTONE if sun else KHAKI
				if along>35 or along==17 or crosswise==2:
					linen = CORD
				elif along%4==0 or crosswise==8:
					linen = COPPER
				px(x,y,linen)
	oval(48,48,5,5,WALNUT)
	oval(48,48,4,4,PLUM)
	oval(49,47,3,3,COPPER)
	oval(48,48,2,2,WALNUT)
	box(48,47,2,2,LIMESTONE)


func _water(angle: float) -> void:
	# The two rims sit a few pixels apart on a horizontal axle.
	for pass_index in 2:
		var near := pass_index==1
		for y in 64:
			for x in 64:
				var p := Vector2(x-(34 if near else 29),y-32)
				var r := p.length()
				if r>29.0:
					continue
				var a := p.angle()-angle
				var sun := p.y<2 and p.x>-13
				var spoke := absf(sin(4.0*a))*r*0.25
				var tread := fposmod(a/(TAU/16.0),1.0)
				var shade := ""
				if r>25 and tread<0.38:
					shade = COPING if sun and tread<0.18 else PLANK if sun else PLUM
				elif r>20.8 and r<26.0:
					shade = WALNUT if r<22 or r>24.5 else (PLANK if sun else PLUM)
					if spoke<1.2 and r>22.0 and r<24.0:
						shade = LIMESTONE if sun else COPPER
				elif spoke<1.62:
					shade = (WALNUT if spoke>0.75 else (COPPER if sun else PLANK))
				if not shade.is_empty():
					px(x,y,shade if near else SHALE)
	oval(34,32,6,6,WALNUT)
	oval(34,32,4,4,COPPER)
	oval(36,32,3,3,PLUM)
	box(35,30,3,2,COPING)


func _bucket(i: int) -> void:
	# A small grooved truck and a separate, loaded ore skip.
	stroke(5,15,14,3,WALNUT,2)
	stroke(16,4,24,15,WALNUT,2)
	oval(15,4,4,4,INK)
	oval(15,4,3,3,BRACE)
	oval(15,4,1,1,CREAM)
	if i%4!=0:
		for k in 5:
			var x := 8+k*4
			var y := 8+posmod(i*6+k*5,7)
			shape([x-3,17,x,y,x+4,17],"6d397c")
			stroke(x,y,x+2,15,"9f66cb")
			px(x,y,"fecfff")
	shape([2,16,29,16,25,28,20,30,9,30,5,28],INK)
	shape([4,18,27,18,24,27,9,27],PLUM)
	box(2,16,27,4,WALNUT)
	box(4,16,20,1,BRACE)
	box(17,16,11,1,"ffb68a")
	for x in [9,15,21]:
		box(x,19,2,9,SHALE)
		px(x,19,COPING)
	if i%4!=0:
		box(13,20,5,6,PLUM)
		box(14,20,3,5,"e88744")
		box(15,20,2,3,CREAM)


# A flat crest beneath each building and a succession of broken facets
# below it. A few projecting beams support the winding house.
func _terrace(index: int) -> void:
	rng.seed = 77325+index*47
	var tones: Array = [
		["20152e","302038","4e3045","734251","994d49","ba6d48"],
		["1d1839","292346","44335b","68497d","9563a2","ddd1fc"],
		["141e40","26345d","384e76","657fa9","adccf0","effaff"],
	][index]
	var left := 34 if index==0 else 45
	var right := 129 if index==0 else 116
	shape([1,32,14,19,left-7,16,left+2,9,right-5,10,right+6,16,152,25,159,32],tones[0])
	for i in 60:
		var x := n(11,148)
		var j := maxi(maxi(left-x, x-right),0)
		var top := clampi(8+n(-4,6)+floori(j*0.55),3,29)
		var w := n(4,12)
		var base := maxi(1,x-w)
		var ledge := n(1,3)
		shape([base,top+3,x-2,top,x+2,top+1,x+5,top+6,x+6,32,base-1,32],tones[0])
		shape([base,top+4,x-1,top,x+3,top+1,x+2,top+8,base,top+16],tones[ledge])
		path([base,top+5,x-3,top+1,x+3,top+1],tones[ledge+1])
		stroke(x+3,top+2,x+1,top+n(5,17),tones[1])
		if i%3==0:
			box(x-1,top,5,1,tones[5])
	if index==1:
		for x in [44,67,90,113]:
			stroke(x-12,7,x,26,WALNUT,3)
			stroke(x,25,x+11,8,WALNUT,3)
			box(x-1,6,5,26,SHALE)
			box(x+2,7,1,22,tones[3])
		box(26,6,109,5,WALNUT)
		box(25,6,110,1,tones[4])
		for x in range(28,132,9):
			box(x,5,4,7,PLUM)
			box(x,6,3,1,tones[4])
			px(x+2,7,COPING)
	else:
		for x in range(left-2,right,6):
			var y := n(4,6)
			box(x,y,8,6,tones[1])
			box(x,y,8,2,tones[4 if index==2 else 3])
			box(x,y,5,1,tones[5 if index==2 else 4])
		for x: int in [left-12,left-5,right+5,right+10]:
			var h := n(7,14)
			stroke(x,17,x+1,17-h,tones[1])
			for i in 9:
				var px0 := x+n(-4,4)
				var py := n(17-h,18-h/2)
				var w := n(1,4)
				box(px0,py,w,3,tones[n(1,3)])
				box(px0,py,w,1,tones[n(3,5)])
