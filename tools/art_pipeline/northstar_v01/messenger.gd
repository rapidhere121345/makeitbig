extends "tower_watch.gd"
## Taren's old route. The winged brass stamp joins three different clues.
const ROUTE := ["tag","tracks","manifest","shackle","bullseye"]


func write(folder: String) -> bool:
	for i in ROUTE.size():
		begin(38+i)
		match i:
			0: freight()
			1: tracks()
			2: manifest()
			3: hinges()
			4: range_target()
		finish(i in [0,1,4])
		if img.save_png(folder+"chronicle/"+ROUTE[i]+".png")!=OK:
			return false
	return true


func timber(x: int, y: int,w: int,h: int, color := "7e3e2d") -> void:
	box(x,y,w,h,INK)
	box(x+1,y+1,w-2,h-2,color)
	box(x+1,y+1,w-3,1,"ab7045")
	for i in maxi(3,w/8):
		box(n(x+2,x+w-9),n(y+2,y+h-2),n(1,7),1,"562435")


func wing_seal(x: int,y: int) -> void:
	oval(x,y,15,15,INK)
	oval(x,y,13,13,"c37c43")
	oval(x,y,12,12,HONEY)
	oval(x,y,10,10,"802735")
	oval(x,y,9,9,"b42c24")
	for sign_x in [-1,1]:
		for j in 3:
			stroke(x+2*sign_x,y+j*2,x+(7-j*2)*sign_x,y-4+j*3,CREAM)
	shape([x-3,y-1,x,y-7,x+3,y-1,x,y+8],HONEY)
	box(x,y-2,1,6,CREAM)
	gild(x-8,y-9)


func freight() -> void:
	winter()
	# The ink on the ticket has worn off. Its brass stamp has survived.
	for i in 8:
		timber(50,23+i*12,158,12)
	for x in [55,177]:
		pipe(x,16)
		for y in [28,45,82,104]:
			rivet(x+7,y,3)
	path([97,19,110,36,125,48],INK,4)
	path([97,19,110,36,125,48],"d1a85e",2)
	shape([86,37,140,29,159,43,169,85,94,95],INK)
	shape([87,37,139,31,157,43,166,82,95,92],"bc7737")
	shape([89,38,136,33,154,45,163,79,98,89],"efcd87")
	oval(126,41,4,4,CINDER)
	oval(126,40,3,3,HONEY)
	oval(126,40,2,2,INK)
	path([123,31,124,41,130,37,129,27],INK,3)
	path([124,31,125,41,130,37,129,27],"d49645")
	for j in 13:
		var x:=n(102,123)
		var y:=n(53,79)
		stroke(x,y,x+n(4,10),y-1,"b2815f")
	path([150,74,151,89,146,86,146,92,137,83],"7e1627",4)
	wing_seal(145,66)
	for j in range(49,196,6):
		oval(j,24,8,n(3,9),"6897c6")
		oval(j,22,8,n(3,8),"c4f5ff")
	for x in [82,87,170,177]:
		shape([x-2,25,x+2,25,x,47],"82c9dc")
		stroke(x-1,26,x,37,ICE)
	glow(157,61,48,40,"ff942f",0.35)
	dust(true,72)


func tracks() -> void:
	winter(true)
	for x in [84,159,229]:
		box(x-12,54,23,31,INK)
		box(x-10,56,20,25,"38283d")
		path([x-17,61,x,45,x+17,61],INK,4)
		path([x-17,59,x,44,x+17,59],ICE,2)
		box(x-5,63,11,19,INK)
		box(x-4,65,8,1,HONEY)
		box(x+2,66,1,13,CREAM)
	ramp(76,H,"dcc5dc","476296")
	for j in range(79,H):
		for v in [77,99,113,135,149,171,185,207]:
			var offset := (j-80)*2.0
			var s := roundi(v+0.30*offset*float(v-140)/20.0)
			box(s,j,n(2,4),1,"484979")
			box(s+3,j,1,1,"899acb")
			if n(0,4):
				px(s-1,j,"fff5e2")
	for j in 140:
		box(n(0,W),n(78,H),n(1,4),1,"d2cde1")
	for x in [39,209]:
		box(x,18,6,84,INK)
		box(x+4,23,1,70,"9e6a51")
		box(x-17,29,27,5,INK)
		lantern(x-13,51)
		oval(x+2,102,15,4,"7d9cc6")
		oval(x-1,100,12,3,ICE)
		shape([x+7,28,x+15,29,x+16,71,x+9,61,x+8,77],"732136")
		box(x+9,31,3,28,"d24b38")
	glow(130,74,82,24,"ff7433",0.22)
	dust(true,90)


func manifest() -> void:
	hall()
	pane(168,12,72,50)
	table(20)
	shape([53,30,173,15,197,99,73,113],CINDER)
	shape([55,31,173,18,194,94,76,109],"ac6337")
	shape([59,29,170,20,190,91,76,104],"f1c977")
	for j in range(36,94,8):
		stroke(76,j,169,j-8,"bf8f64")
	for i in 18:
		var y := n(0,7)*8+33
		var x := n(80,141)
		stroke(x,y,x+n(1,14),y-1,"87603c")
	path([84,75,89,67,114,61,112,48,130,40,155,40],"62213c",2)
	for pos in [[84,75],[114,61],[130,40],[156,40]]:
		oval(pos[0],pos[1],4,4,"98203a")
		oval(pos[0],pos[1],2,2,CREAM)
	wing_seal(163,71)
	path([83,97,131,67,144,63,134,74,86,100],INDIGO,2)
	path([86,96,132,68,145,63],CREAM)
	shape([75,97,106,77,99,91,91,92,85,98],ICE)
	stroke(79,98,105,79,"445584")
	lantern(42,64,false)
	glow(180,58,39,46,"ffc329",0.31)
	dust(false,29)


func hinges() -> void:
	ramp(0,H,"314d79","cf964c")
	for x in range(0,255,19):
		box(x,0,18,H,INK)
		box(x+1,1,15,H,"473041")
		box(x+1,2,1,H,"95634e")
		for j in 16:
			box(n(x+1,x+16),n(0,H-2),1,n(2,15),"231c31")
	# The same hinge is tripled. A hairline of sunlight marks the open way.
	box(111,0,17,H,INK)
	box(115,0,7,H,"ff8f32")
	box(117,0,3,H,CREAM)
	for x in [97,132]:
		box(x,0,8,H,"271e30")
		box(x,0,1,H,"ee9040")
	for y in [33,61,89]:
		shape([40,y-1,69,y-9,108,y-5,107,y+8,69,y+11],INK)
		shape([45,y,69,y-7,107,y-3,107,y+4,69,y+8],"68617c")
		path([45,y,70,y-6,108,y-3],HONEY)
		shape([128,y-6,181,y-9,205,y,181,y+9,128,y+6],INK)
		shape([131,y-4,179,y-7,202,y,178,y+6,131,y+4],"4e5974")
		path([131,y-4,179,y-7,201,y],HONEY)
		for x in [70,88,147,177]:
			rivet(x,y,4)
		for x in [101,132]:
			box(x-3,y-8,9,17,INK)
			box(x-1,y-7,6,15,BRONZE)
			box(x,y-6,2,12,CREAM)
			box(x-1,y,6,1,CINDER)
	glow(117,53,63,103,"ff6b21",0.54)
	glow(117,68,14,89,"ffbf49",0.71)
	dust(false,52)


func range_target() -> void:
	winter()
	path([59,90,175,122],INDIGO,8)
	stroke(58,88,180,119,ICE,3)
	for side in [-1,1]:
		var xx: int = 154+side*18
		stroke(151,61,xx,95,INK,5)
		stroke(151,61,xx,95,BRONZE,3)
	for j in 8:
		var r := 31-j*4
		oval(148,58,r,r,[INK,BRONZE,CREAM,"a94128","f2cb7c","b63422",CREAM,"ce401c"][j])
	for i in 60:
		px(n(127,168),n(43,71),BRONZE)
	path([74,48,148,58],INK,4)
	path([75,49,148,59],"b47739",2)
	path([75,48,148,58],HONEY)
	shape([72,41,82,42,97,51,82,56,70,54,78,48],"2878a9")
	path([72,41,82,42,97,51],ICE)
	stroke(73,48,101,51,TEAL)
	lantern(194,66)
	gild(148,57)
	dust(true,52)
