extends "hearth.gd"
## The same dial on three watches. Its scratch stays in the same place,
## while the red needle drops two notches, then returns to the mark.
const COLD := "476289"
const TEAL := "74edf5"
const PIPE := ["241936","592e2a","854026","cf7741","fcb75e","a85334","651e29","381730","162139"]


func write(folder: String) -> bool:
	for mark in ["needle","watch","joint","holding","tongs"]:
		begin(19)
		match mark:
			"needle": dial_room(false)
			"holding": dial_room(true)
			"watch": cold_meal()
			"joint": casing()
			"tongs": tools()
		finish(mark=="needle" or mark=="watch")
		if img.save_png(folder+"chronicle/"+mark+".png")!=OK:
			return false
	return true


func rivet(x: int, y: int, r: int) -> void:
	oval(x,y,r+1,r+1,INK)
	oval(x,y,r,r,"623334")
	oval(x,y-1,r-1,r-1,BRONZE)
	path([x-r+1,y-1,x-1,y-r+1,x+1,y-r+1],HONEY)
	px(x-r+2,y-r+2,CREAM)


func pipe(x: int, width: int) -> void:
	box(x-2,0,width+4,H,INK)
	for i in width:
		var j := i*PIPE.size()/width
		box(x+i,0,1,H,PIPE[j])
	for i in 32:
		box(n(x,x+width-1),n(0,H),1,n(2,14),"763539" if i%3 else "412536")
	box(x+3,0,1,H,"a45e44")
	for j in 8:
		box(x+width/2,n(0,H),1,n(7,15),"ffc27d")


func clamp_ring(x: int, y: int, width: int) -> void:
	box(x-4,y-1,width+8,12,INK)
	box(x-3,y,width+6,8,"76392c")
	box(x-2,y+2,width+2,4,"4d2b3a")
	box(x-3,y,width+5,1,"363859")
	box(x+1,y,width/2,1,HONEY)
	box(x+3,y+6,width/2,1,BRONZE)
	for i in range(1,width,9):
		rivet(x+i,y+4,2)


func brass(x: int,y: int,w: int,r: int) -> void:
	box(x,y-r-2,w,2*r+4,INK)
	for i in 2*r:
		box(x,y-r+i,w,1,PIPE[i*PIPE.size()/(2*r)])
	box(x,y-r,w,1,"8c6762")
	box(x,y+r*2/3,w,1,"225268")
	for i in mini(86, w/2):
		box(n(x,x+w-3),n(y-r,y+r),n(2,10),1,"462032" if i%2 else BRONZE)
	for i in range(x+15,x+w-12,47):
		box(i,y-r-2,9,2*r+4,INK)
		box(i+1,y-r-1,6,2*r+2,"312539")
		box(i+1,y-r,1,2*r-1,"926346")
		box(i+2,y-1,5,3,BRONZE)
		px(i+3,y-1,CREAM)


func _polar(x: int,y: int,r: int,angle: float) -> Vector2i:
	return Vector2i(x+roundi(r*cos(angle)),y+roundi(r*sin(angle)))


func _spoke(x: int,y: int,a: float,start: int,end: int,paint: String,wide:=1) -> void:
	var u := _polar(x,y,start,a)
	var v := _polar(x,y,end,a)
	stroke(u.x,u.y,v.x,v.y,paint,wide)


func dial(x: int,y: int,r: int,settled: bool) -> void:
	var tiny := r<30
	oval(x+2,y+3,r+3,r+4,INK)
	for i in 8:
		oval(x,y,r+2-i,r+2-i,[INK,"43304a","e8943e","955032","ad5840","552638","110f26","253357"][i])
	var edge := r-6
	oval(x,y,edge,edge,"10213b")
	oval(x,y+1,edge-2,edge-2,"512630" if settled else "193e5a")
	oval(x,y+2,edge-4,edge-5,"291731" if settled else "162841")
	for i in 42:
		var w := PI*(1.0+i/70.0)
		_spoke(x,y,w,r-2,r-1,CREAM if i%4 else HONEY)
	for i in 8:
		var u := _polar(x,y,r-2,i*TAU/8)
		rivet(u.x,u.y,2)
	var tick_base := 0.786*PI
	for tick in 23:
		var a := tick_base+0.204*tick
		var ink := "f68148" if tick<6 else HONEY if tick>16 else CREAM if settled else TEAL
		_spoke(x,y,a,edge-2,edge-(4 if tick%2 else 7),ink)
		if tick>=6 and tick<=15:
			_spoke(x,y,a,edge,edge,CREAM)
	var scratch := tick_base+7*0.204
	_spoke(x,y,scratch,edge-2,edge+3,CREAM,2)
	var needle := scratch if settled else scratch-2*0.204
	_spoke(x,y,needle,-roundi(r*0.24),r-10,"66132a",4)
	_spoke(x,y,needle,-roundi(r*0.24),r-10,"ff4139",2)
	_spoke(x,y,needle,1,r-9,"ffdf92")
	oval(x,y,5,5,INK)
	rivet(x,y,4)
	px(x-1,y-1,CREAM)
	if not tiny:
		for i in 8:
			var sx := x-10+i*3
			box(sx,y+12,2,5,"ae674c" if settled else "437088")
			box(sx,y+12,2,1,CREAM if i==3 else ICE)
		glow(x,y,edge,edge,"ffc237" if settled else "3ecdfb",0.27)
		gild(x+13,y-24)
		gild(x-27,y-19)


func machinery(warm: bool) -> void:
	hall(warm)
	pane(6,11,47,54)
	for x in [67,79,210,240]:
		pipe(x,9)
		for y in [13,85]:
			clamp_ring(x,y,9)
	brass(52,86,W-52,9)
	brass(0,105,W,8)
	glow(15,57,119,85,"348bd3",0.4)
	glow(180,72,133,92,"f76f2d",0.24 if warm else 0.1)


func dial_room(warm: bool) -> void:
	machinery(warm)
	brass(78,53,166,9)
	brass(63,28,181,4)
	for y in [43,64]:
		box(177,y,10,5,INK)
		box(177,y,7,1,HONEY)
		px(182,y+2,HONEY)
	pipe(116,28)
	clamp_ring(116,19,28)
	clamp_ring(116,99,28)
	dial(130,60,37,warm)
	lantern(195,66)
	glow(94,79,56,50,"f96c23" if warm else "1f97ff",0.29)
	glow(134,43,89,120,"fa6d24" if warm else "63b9ff",0.12)
	dust(not warm,41)


func cold_meal() -> void:
	machinery(false)
	pipe(161,21)
	clamp_ring(161,14,21)
	brass(110,52,98,5)
	dial(172,50,25,false)
	table(80)
	# The bowl has sat on the log for long enough to cool.
	shape([56,65,147,69,163,95,66,101],INK)
	shape([57,65,144,68,158,92,68,95],"915234")
	shape([61,64,142,66,155,90,68,92],"ddb369")
	for i in range(5):
		path([65+i,66+i*5,132,65+i*5,148,67+i*5],"aa6a42")
	oval(108,87,36,5,CINDER)
	oval(100,80,21,9,INK)
	oval(99,68,31,20,INK)
	oval(99,67,29,18,"285183")
	for i in range(9):
		box(79+i*4,75,2,4,"79c7ea")
	oval(98,65,32,11,"052036")
	oval(98,65,30,9,ICE)
	oval(98,64,28,8,"286193")
	oval(98,65,26,6,"a8562c")
	oval(99,64,23,4,"cb7d3a")
	box(85,64,19,1,"ebad70")
	px(81,64,CREAM)
	path([110,65,141,43],INK,5)
	path([111,65,141,43],"bb6a37",3)
	path([111,65,141,43],HONEY)
	oval(110,66,5,2,BRONZE)
	glow(98,67,34,16,"df5830",0.14)
	lantern(45,71,false)
	glow(146,91,150,79,"39579d",0.29)
	dust(true,32)


func casing() -> void:
	machinery(false)
	brass(0,72,W,21)
	for x in [91,121,157]:
		box(x-7,39,27,62,INK)
		for i in range(55):
			box(x-6,41+i,24,1,PIPE[i/7])
		box(x-5,42,2,50,"746779")
		box(x+5,45,6,45,INK)
		for y in [47,68,88]:
			rivet(x+6,y,5)
		box(x-4,54,7,1,HONEY)
		box(x+11,58,6,2,CREAM)
	for i in 15:
		px(n(97,131),n(59,74),ICE)
	path([89,65,104,63,116,64,135,60],"f5deb7",2)
	path([110,68,125,66],CREAM)
	path([106,61,111,67],CREAM)
	lantern(196,37)
	glow(152,94,110,36,"225bd6",0.33)
	dust(false,41)


func tools() -> void:
	machinery(true)
	box(29,32,189,9,INK)
	box(29,32,186,7,"974b2b")
	box(31,32,182,1,HONEY)
	for x in [79,102,135,166]:
		rivet(x,36,3)
		stroke(x,37,x-3,48,INK,3)
		stroke(x,37,x-3,48,HONEY)
	for x in [78,144,163]:
		box(x,46,7,38,INK)
		box(x+1,46,4,33,"c48948")
		box(x+2,49,1,29,CREAM)
		for i in 4:
			box(x-1,70+i*3,9,2,"75363a")
	# Broad blue steel hammer, dividers, two chisels.
	shape([55,46,70,46,77,50,87,48,94,42,100,49,92,61,68,64,54,63],INK)
	shape([57,48,69,48,77,52,88,50,94,45,97,49,91,57,68,61,57,60],"6480aa")
	box(57,56,15,4,COLD)
	box(56,47,3,14,ICE)
	path([58,48,68,48,78,53,89,50],ICE)
	for direction in [-1,1]:
		var x: int = 114+direction*8
		path([x,43,114,61,x,87],INK,6)
		path([x+1,43,115,61,x+1,87],"8293be",3)
		path([x+1,43,115,61,x+1,87],ICE)
	rivet(116,63,4)
	for x in [143,162]:
		box(x,45,10,13,"5778a7")
		box(x,45,10,3,ICE)
		box(x+2,48,2,8,ICE)
	gild(58,48)
	lantern(197,57)
	dust(false,52)
