extends "messenger.gd"
## Oren's bench, the things the haulers leave by the door, and the
## signal tied to the walking mount. Kept close to the page's centre.
const LEATHER := "8e4025"
const THREAD := "f0b465"
const SHADE := "3f2031"
const LUGGAGE := ["satchel","twins","chalk","mittens","boots","knee","ribbon"]


func write(folder: String) -> bool:
	for i in LUGGAGE.size():
		begin(49+i)
		match i:
			0: satchel()
			1: samples()
			2: chalk()
			3: gloves()
			4: boots()
			5: knee()
			6: ribbon()
		finish(false)
		if img.save_png(folder+"chronicle/"+LUGGAGE[i]+".png")!=OK:
			return false
	return true


func _workroom() -> void:
	hall(false)
	pane(4,12,52,51)
	table(68)
	for i in range(12,56,17):
		timber(i,53,18,18)
		stroke(i+2,55,i+14,68,CINDER,3)
		stroke(i+2,55,i+14,68,BRONZE,1)
	lantern(202,52)
	glow(19,64,116,72,"306dca",0.29)
	dust(false,37)


func _buckle(x: int,y: int,r: int) -> void:
	box(x-r-2,y-r-2,2*r+5,2*r+5,INK)
	box(x-r,y-r,2*r+1,2*r+1,HONEY)
	box(x-r,y-r,2*r,2,CREAM)
	box(x-r+2,y-r+3,2*r-4,2*r-5,CINDER)
	box(x-r+2,y,2*r-4,r-3,LEATHER)
	stroke(x,y-r+1,x,y+3,HONEY,2)
	box(x,y-r+1,1,r,CREAM)


func _strap(x: int,y: int,height: int) -> void:
	box(x-7,y,15,height,INK)
	box(x-5,y,11,height-1,"602638")
	box(x-4,y,7,height-2,"a44d28")
	for yy in range(y+1,y+height-1,4):
		px(x-4,yy,THREAD)
		px(x+3,yy,THREAD)
		if yy%3==0:
			box(x,yy,2,2,INK)


func satchel() -> void:
	_workroom()
	oval(127,96,61,6,INK)
	oval(110,95,52,4,SHADE)
	for side in [-1,1]:
		var x: int = 120+side*42
		oval(x,61,10,28,INK)
		oval(x,60,8,25,"723644")
	box(82,31,78,66,INK)
	box(84,32,73,61,LEATHER)
	for y in [52,76,92]:
		box(84,y,71,3,"52202b")
	# A patched fox-red flap over the main compartment.
	shape([79,36,98,25,141,27,161,38,158,57,119,68,81,57],INK)
	shape([81,37,98,27,140,29,158,38,156,55,119,64,84,56],"bb5d30")
	shape([81,37,98,27,140,29,157,39,114,36],"d9873c")
	path([83,41,85,53,117,61,152,53],THREAD)
	for x in [96,143]:
		_strap(x,32,58)
		_buckle(x,66,7)
		oval(x,39,7,4,"799ac0")
		oval(x,36,8,4,ICE)
		for j in 4:
			var left: int = x+n(-6,6)
			box(left,38,1,n(1,8),"e3faff")
	wing_seal(120,48)
	box(104,69,31,21,SHADE)
	box(105,70,29,17,"88352b")
	box(104,70,30,6,BRONZE)
	rivet(118,77,3)
	# A wool bedroll roped to the pack.
	box(74,14,96,13,INK)
	box(76,15,91,10,"4972a2")
	box(77,16,85,3,ICE)
	for x in [96,143]:
		_strap(x,12,17)
	oval(165,20,7,7,INK)
	oval(165,20,5,5,ICE)
	oval(165,20,3,3,COLD)
	gild(91,38)
	glow(107,39,69,33,"68eaff",0.14)
	glow(203,78,79,43,"ff9034",0.28)


func _quiver(x: int,blue: bool) -> void:
	var c := "227380" if blue else LEATHER
	var edge := TEAL if blue else THREAD
	oval(x,100,30,4,SHADE)
	for i in 5:
		var dx: int = x-19+i*9
		var y := 15+n(0,8)
		var a := 2-i
		stroke(dx,y,dx+6*a,62,INK,4)
		stroke(dx+1,y,dx+6*a,62,HONEY,2)
		shape([dx-2,y,dx+5,y+2,dx+7+a,y+14,dx+2,y+18,dx-4+a,y+12],INDIGO)
		shape([dx-2,y,dx+3,y+2,dx+4+a,y+14,dx-2+a,y+11],edge)
		stroke(dx,y,dx+4*a,y+20,CREAM)
	shape([x-23,42,x+23,42,x+17,98,x+8,102,x-12,102,x-20,97],INK)
	shape([x-19,44,x+20,44,x+15,96,x-17,96],c)
	shape([x-19,44,x+11,44,x-9,94,x-16,94],"3298ac" if blue else "d77833")
	for y in [42,48,92]:
		var w := 23 if y<50 else 19
		box(x-w,y,w*2,6,INK)
		box(x-w+2,y+1,w*2-4,4,BRONZE)
		box(x-w+1,y+1,w*2-3,1,HONEY)
		box(x-w+3,y+2,w,1,CREAM)
	path([x-13,62,x,85,x+15,62],THREAD)
	if blue:
		shape([x-15,66,x,52,x+14,66,x,82],INK)
		shape([x-13,66,x,54,x+12,66,x,79],HONEY)
		shape([x-9,66,x,58,x+9,66,x,76],"113869")
		shape([x-8,65,x,58,x+1,66,x,74],TEAL)
		path([x-7,64,x,59,x+5,64],ICE)
		gild(x-3,62)
		glow(x,67,30,26,"12e8e7",0.31)
	else:
		wing_seal(x,68)


func samples() -> void:
	_workroom()
	_quiver(93,false)
	_quiver(155,true)
	lantern(56,77,false)
	glow(153,40,55,40,"20bfcf",0.22)


func chalk() -> void:
	hall()
	table(16)
	# A single streak across the buckle. The split end is still in reach.
	shape([28,71,184,25,222,32,238,48,218,62,40,106],INK)
	shape([31,73,185,28,218,34,234,47,216,60,43,101],LEATHER)
	path([39,76,188,32,215,37,226,47,212,54,46,96],BRONZE,3)
	for x in range(43,214,5):
		var y:=96-roundi(x*0.275)
		box(x,y-10,2,1,THREAD)
		box(x+3,y+10,2,1,THREAD)
		if x>163 and x%2:
			rivet(x,y,3)
	for outline in [0,2,3,6]:
		var w: int = 32-outline
		path([127-w,57,146,53-w/3,153,72,115-w/2,87-outline,127-w,57],INK if outline%2==0 else HONEY,5)
	_buckle(125,63,19)
	for x in [102,149]:
		rivet(x,63,4)
	path([108,50,113,60,117,63,140,85],"c2b1ba",5)
	path([108,49,113,59,117,62,140,84],"fff7e3",4)
	for i in 43:
		var x:=n(104,148)
		px(x,x-50-n(6,14),CREAM)
	stroke(165,88,194,78,INDIGO,8)
	stroke(165,87,194,77,"cbd8ef",6)
	stroke(165,86,194,76,"fffde7",3)
	lantern(47,41,false)
	gild(128,44)
	glow(113,64,98,49,"ff7833",0.15)


func _fire() -> void:
	oval(191,64,40,38,"582a2c")
	oval(191,64,30,31,INK)
	box(161,63,60,26,INK)
	for j in range(0,180,18):
		var angle := deg_to_rad(j+9)
		var p := _polar(191,64,35,-angle)
		oval(p.x,p.y,7,6,"583e45")
		oval(p.x,p.y+2,6,4,"45293a")
	for i in range(170,215,8):
		var top := n(42,68)
		shape([i-6,84,i,top,i+3,top+10,i+9,48,i+6,78,i+5,87],"e44b18")
		shape([i-5,83,i+1,top+9,i+4,79,i+1,85],HONEY)
		shape([i-5,83,i+1,72,i+4,82,i+1,85],CREAM)
	box(158,82,66,5,INDIGO)
	for x in range(165,220,13):
		stroke(x,73,x-1,89,INK,3)
		px(x,74,CREAM)
	glow(188,68,70,66,"ff5811",0.56)
	glow(193,74,33,23,"ff9a2e",0.69)


func ribbon() -> void:
	washing_line()
	# The same signal that Oren fastens to the proxy's knee.
	shape([103,36,123,35,143,64,151,69,147,73,156,84,138,83,118,59],INK)
	shape([108,37,121,37,137,59,149,68,144,71,151,81,139,80,117,54],"8a1530")
	path([117,39,135,65,143,68,143,73,147,78],"ff3032",4)
	path([118,38,129,52,134,63,147,68],"ff8240",2)
	shape([98,35,119,35,117,53,108,68,105,87,91,81,85,85,94,54],INK)
	shape([99,37,116,37,114,54,105,69,102,84,92,78,89,81,96,54],"bc1724")
	shape([100,38,114,38,109,59,100,70,97,80,91,76,97,58],"fe3326")
	path([99,47,102,38,112,38,107,54,101,62],"ff873f",2)
	path([104,47,100,60,94,65,95,75],"a52026",2)
	for x in [104,113]:
		box(x-2,30,5,13,INK)
		box(x-1,31,3,10,BRONZE)
		box(x,31,2,8,HONEY)
		px(x,36,CREAM)
	oval(119,92,39,4,"3b1725")
	glow(156,65,67,66,"ff8022",0.30)
	dust(false,44)


func washing_line() -> void:
	hall()
	table(86)
	pane(3,14,43,47)
	_fire()
	path([14,25,117,37,155,37,245,18],INK,4)
	path([14,25,117,37,155,37,245,18],THREAD)


func gloves() -> void:
	washing_line()
	for xx in [91,134]:
		var dir := -1 if xx==91 else 1
		var x: int=xx
		var c:= "792c39"
		oval(x,66,14,24,INK)
		oval(x,65,12,22,c)
		oval(x+1,68,10,17,"b53531")
		oval(x+dir*12,62,6,10,INK)
		oval(x+dir*12,61,5,8,"cd4a2e")
		box(x+dir*8-3,57,5,9,c)
		box(x-12,43,24,15,c)
		for j in range(3):
			path([x-10,67+j*4,x,71+j*4,x+10,67+j*4],HONEY if j==1 else "db6341")
		for dx in range(-8,11,4):
			box(x+dx,60+int(dx%3),1,2,"ff8150")
		box(x-15,38,30,11,INK)
		for i in range(-12,14,4):
			oval(x+i,42,4,5,"aea0a2")
			oval(x+i,40,3,4,"fdedcc")
		box(x-2,29,5,13,INK)
		box(x-1,30,3,10,BRONZE)
		box(x,30,2,9,HONEY)
		px(x,35,CREAM)
		gild(x+14,57,"ffda76")
	for x in [88,138]:
		box(x,88,1,4,ICE)
		px(x+1,90,"ffffff")
		oval(x,97,7,2,"344665")
		box(x-3,96,4,1,"6ca7cc")
	dust(false,61)
	glow(156,65,55,68,"ff8022",0.30)


func boots() -> void:
	hall()
	table(78)
	box(9,0,93,80,"211c39")
	box(16,0,74,79,"32223a")
	for x in range(22,100,14):
		box(x,1,2,78,"1e1429")
		box(x+2,0,1,79,"673336")
	for y in [24,56]:
		box(9,y,51,6,INK)
		box(10,y,47,1,BRONZE)
		for i in [21,34,50]:
			rivet(i,y+3,2)
	shape([85,0,93,0,93,77,175,93,113,93,85,81],"5390cb")
	box(89,0,4,80,ICE)
	for i in 13:
		box(n(112,167),n(90,98),n(3,8),1,"a6dcf2")
	glow(88,48,67,60,"4cbdff",0.28)
	for num in 2:
		var x:=151-num*39
		var y:=32+num*9
		oval(x+14,y+53,37,6,INK)
		shape([x-16,y,x+16,y,x+16,y+29,x+40,y+38,x+43,y+51,x-15,y+51],INK)
		shape([x-13,y+2,x+13,y+3,x+13,y+29,x+38,y+39,x+41,y+46,x-12,y+47],"643340")
		shape([x-12,y+3,x+4,y+3,x+6,y+31,x+26,y+42,x-9,y+42],LEATHER)
		oval(x+26,y+42,15,6,"a44524")
		path([x+9,y+33,x+22,y+40,x+33,y+39],HONEY)
		for i in range(-12,13,5):
			oval(x+i,y+1,4,5,"89716d")
			oval(x+i,y-1,4,4,"e5c697")
			px(x+i,y-2,CREAM)
		for yy in [24,34]:
			box(x-14,y+yy-5,30,5,SHADE)
			box(x-13,y+yy-5,27,1,THREAD)
		_buckle(x+5,y+20,5)
		box(x-14,y+44,54,4,"321828")
		box(x-12,y+45,49,1,THREAD)
	lantern(220,67,false)
	dust(false,28)


func knee() -> void:
	_workroom()
	for x in [91,117]:
		pipe(x,17)
		clamp_ring(x,12,17)
		clamp_ring(x,100,17)
	path([32,95,111,61,171,26],INK,14)
	path([34,96,111,62,171,27],"55547f",10)
	path([34,97,112,63,171,28],ICE)
	oval(112,62,31,31,INK)
	for i in 16:
		_spoke(111,61,i*PI/8,23,30,INK,7)
		_spoke(112,62,i*PI/8,23,30,"995338",5)
	oval(112,62,26,26,HONEY)
	oval(112,62,24,24,"895033")
	oval(112,62,21,21,INK)
	for i in 6:
		_spoke(111,60,i*PI/3,7,22,BRONZE,4)
		var p:=_polar(112,62,24,i*PI/3)
		rivet(p.x,p.y,2)
	oval(112,62,12,12,"123c65")
	oval(112,62,9,9,TEAL)
	oval(112,62,6,6,ICE)
	gild(112,62,"eaffff")
	glow(112,62,43,30,"20cafa",0.3)
	# A red strip on the passing knee gives Oren a way to count its steps.
	shape([122,43,143,55,168,42,161,49,168,51,151,62,173,65,188,83,177,78,176,87,158,76,141,73,128,67],INK)
	shape([126,48,142,58,160,47,157,54,144,62,166,64,181,78,173,75,173,81,151,71,129,69],"ca242c")
	path([126,48,132,57,147,65,166,66,178,76],"ff7c3b",2)
	oval(141,62,6,6,"842032")
	oval(143,60,4,4,"ea3830")
	px(144,58,HONEY)
	glow(159,69,46,23,"ff4127",0.25)
