extends "hearth.gd"
## Small story scenes. Keep key gestures inside x = 72..184, y = 30..98,
## the intersection of the observation tile and the wide journal picture.
const NAMES := ["stool", "cart", "salvage", "ledger", "board", "forge",
	"supper", "threshold", "cores", "delivery", "bow", "spire"]


func write(folder: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(folder + "chronicle") != OK:
		return false
	var pages := [stool, cart, salvage, ledger, board, forge,
		supper, threshold, cores, delivery, bow, spire]
	for i in pages.size():
		begin(i)
		pages[i].call()
		finish(i in [1, 4, 7, 9, 11])
		if img.save_png(folder + "chronicle/" + NAMES[i] + ".png") != OK:
			return false
	return true


func stool(nearer := false) -> void:
	hall()
	pane(4, 9, 42, 46)
	table()
	# A blue sliver of winter through the heavy door.
	oval(168, 35, 41, 37, INK)
	box(127, 33, 83, 50, INK)
	oval(168, 35, 34, 30, "413043")
	box(134, 35, 69, 45, "40273a")
	for j in range(138, 203, 8):
		var top := 8 + int(pow(j - 168, 2) / 63.0)
		box(j, top, 1, 80 - top, "271422")
		box(j+1, top, 1, 80 - top, "694040")
	for j in [29,65]:
		box(162, j, 44, 5, INK)
		box(164, j, 40, 1, "89656a")
		for k in [168, 178, 190]:
			px(k, j+2, HONEY)
	shape([135,30,150,9,150,80,135,80],"4cabe8")
	box(136, 64, 14, 16, "8ad6ee")
	pine(142,75,32,"234a80",ICE)
	box(135,77,15,4,"edfbfd")
	box(150,10,2,71,"96e5ff")
	shape([135,80,150,80,236,120,184,117],"4478b1")
	shape([135,80,151,80,211,105,189,104],"80ccf2")
	for j in range(6):
		box(140 + 8*j, 81 + 4*j, 14 + n(0, 15), 1, ICE)
	glow(145,56,45,95,"1c9cf9",0.41)
	oval(162,49,5,7,"180e28")
	oval(162,50,4,4,BRONZE)
	oval(161,49,2,2,HONEY)
	px(160,48,CREAM)
	brush_x = 14 if nearer else 0
	oval(116,98,51,6,CINDER)
	oval(113,96,36,5,INK)
	for leg in [[115,62,122,88],[128,63,135,96],[97,64,90,95]]:
		path(leg,INK,7)
		path(leg,"934229",4)
		path(leg,"e89a49",1)
	path([94,83,119,80,132,84],INK,4)
	path([94,83,119,80,132,84],BRONZE,2)
	oval(115,65,26,8,CINDER)
	box(89,59,53,8,CINDER)
	oval(115,62,26,7,BRONZE)
	oval(115,59,26,7,HONEY)
	oval(115,60,24,6,"a4572e")
	for j in range(55,66,2):
		box(n(97,103),j,n(11,26),1,"ec9345")
	# A red blanket has been pulled from the far edge.
	shape([99,56,115,51,131,54,137,63,128,79,131,87,116,85,109,81,112,68],"711c2f")
	shape([100,56,121,51,135,55,131,63,123,67,123,80,118,78,114,65],"c92b37")
	path([103,55,116,53,126,55,115,59,118,74],"ff7350",2)
	path([128,61,124,66,125,76],"952031",2)
	path([112,77,118,80,129,82],HONEY,2)
	for j in range(113,130,3):
		box(j,81+(j-113)/4,1,n(2,5),HONEY)
	brush_x = 0
	lantern(73, 72, false)
	glow(97, 63, 52, 50, "f67819",0.38)
	dust(false, 42)


func wheel(x: int, y: int, r: int) -> void:
	oval(x,y,r+2,r+2,INK)
	oval(x,y,r,r,"955034")
	oval(x,y,r-2,r-2,INDIGO)
	for j in 10:
		var a := j * TAU / 10.0
		var u := x + roundi((r-1)*cos(a))
		var v := y + roundi((r-1)*sin(a))
		stroke(x,y,u,v,BRONZE,2)
		px(u,v,HONEY)
	oval(x,y,4,4,CINDER)
	oval(x,y,3,3,HONEY)
	oval(x,y,2,2,BRONZE)
	px(x-1,y-1,CREAM)


func cart() -> void:
	winter(true)
	shape([78,74,99,74,190,128,20,128,56,116,112,103],"526194")
	shape([74,76,90,75,132,105,56,120,125,102],"c0cafa")
	oval(145, 93, 63, 6,"303c71")
	oval(128, 93, 47, 4,INDIGO)
	stroke(130,66,219,91,INK,5)
	stroke(130,65,217,90,"a36142",2)
	# A covered cart, tilted roadward.
	shape([86,68,88,46,96,34,115,31,165,37,174,52,173,70],INK)
	shape([88,58,92,43,100,35,116,33,165,39,164,62],"b69078")
	shape([93,46,99,37,109,33,166,39,159,46],"ffe3ae")
	shape([90,58,102,51,115,57,146,57,151,61],"a45e46")
	for u in [107,126,145,161]:
		path([u-8,59,u-6,45,u,35+(u-104)/9],CINDER,2)
		px(u-5,43,CREAM)
	oval(163,55,10,16,CINDER)
	oval(164,56,8,14,INK)
	shape([85,57,157,61,181,58,179,76,154,79,87,76],INK)
	for j in range(3):
		var y := 58 + j * 6
		path([87,y,157,y+3,177,y+1],BRONZE,5)
		path([87,y,157,y+3,177,y+1],HONEY)
	for x in [91,119,149,172]:
		box(x,57,4,21,CINDER)
		box(x,56,2,18,"bd7440")
		px(x+1,60,CREAM)
	wheel(106,79,13)
	wheel(151,81,13)
	lantern(177,52,false)
	for j in range(10):
		box(n(88,163),n(92,96),n(3,9),1,ICE)
	glow(120,53,90,70,"ff8449",0.19)


func bench() -> void:
	hall()
	pane(21, -2, 59, 55)
	table(65)
	glow(80,59,70,37,"315bc8",0.36)
	lantern(212,52,false)
	dust(false, 28)


func salvage() -> void:
	bench()
	for i in 4:
		_crate(15+i*8,44-i*8,30)
	_cog(200,85,18)
	oval(134,90,77,8,INK)
	for j in range(8):
		var x := 73 + int(j / 2) * 8
		var y := 22 + (j%2)*14 + n(0,7)
		stroke(x,y,x+63,y+34,INK,4)
		stroke(x,y,x+64,y+34,"cd8040",2)
		shape([x,y,x+1,y-6,x+15,y+2,x+15,y+10,x+10,y+11,x-1,y+6],"397e97")
		shape([x,y,x+1,y-6,x+14,y+2,x+13,y+7],"abdaf8")
		stroke(x-2,y-2,x+21,y+10,CREAM)
	# Diagonal embossed brass quiver with a turquoise cabochon.
	shape([100,72,124,32,187,68,173,96,161,97],INK)
	shape([104,70,126,37,185,69,171,94,160,94],"54252c")
	shape([109,66,126,37,184,69,171,81],"974632")
	shape([122,51,127,38,183,69,179,75],"cc773b")
	for j in range(3):
		path([119+j*4,63-j*5,132+j*3,56-j*4,145+j*3,76-j*4,164+j*4,71-j*3],BRONZE)
	for x in [0,10,57]:
		var y := int(x*0.48)
		path([121+x,35+y,102+x,68+y],CINDER,7)
		path([121+x,35+y,102+x,68+y],HONEY,4)
		path([122+x,36+y,103+x,69+y],CREAM)
	for j in range(0,37,6):
		px(146+j/2, 46+j/3,CREAM)
	shape([128,66,145,52,161,66,145,80],CINDER)
	shape([131,66,145,54,159,66,145,78],HONEY)
	shape([134,66,145,56,156,66,145,76],"12475e")
	shape([134,66,145,56,149,62,143,70],"48dccf")
	path([136,64,145,57,149,60],"dbffec")
	gild(137,62)
	glow(144,64,23,22,"12b2cc",0.42)
	for k in 14:
		var x := n(48,112)
		var y := n(76,98)
		oval(x,y,4,2,BRONZE)
		box(x-3,y-2,7,2,HONEY)
		px(x,y-2,CREAM)


func ledger() -> void:
	bench()
	# Loose plans and wax stamps.
	shape([51,43,95,53,98,82,52,89],"985233")
	path([59,55,77,59,86,65],"daa85f",2)
	oval(129,97,91,9,INK)
	shape([78,31,129,34,173,31,190,94,133,102,62,96],CINDER)
	shape([75,34,129,37,174,35,186,92,130,98,65,91],"ab6a38")
	for offset in [6, 4, 2, 0]:
		path([69,83+offset,97,82+offset,129,90+offset,160,83+offset,185,84+offset],"e9ad6a",2)
	shape([78,33,103,31,130,37,129,90,106,83,66,84],"dda66c")
	shape([129,37,151,31,171,32,185,84,158,82,129,90],"ffdb8a")
	path([129,39,129,88],"995637",2)
	path([80,33,104,32,127,38,150,32,170,33],"ffe1a4")
	for j in range(8):
		var x := 83-j
		var y := 42+5*j
		path([x,y,x+18,y,x+26,y+1,x+n(30,40),y+2],"a0664c")
	for pos in [[148,47],[140,58],[159,58],[137,71],[148,70],[158,70],[170,70]]:
		oval(pos[0],pos[1],2,2,"864134")
	for branch in [[140,58,148,47,159,58],[137,71,140,58,148,70],[158,70,159,58,170,70]]:
		path(branch,"943d26")
	path([123,36,125,98,120,103],"a12338",4)
	oval(77,74,7,7,"a8232a")
	oval(77,74,4,5,"6c1d28")
	gild(74,71,HONEY)
	# Ink and quill.
	oval(184,83,14,5,CINDER)
	oval(184,73,11,12,"121730")
	oval(181,73,5,8,"1b4875")
	box(176,60,17,6,BRONZE)
	box(177,61,13,1,CREAM)
	shape([185,54,187,39,194,31,196,36,198,27,211,16,218,11,214,29,205,36,208,36,201,43,197,43,198,46],"b6d5de")
	shape([186,53,190,40,194,31,196,36,200,26,217,13],"f5e8bb")
	path([183,62,192,44,205,27,217,14],CREAM)
	glow(114,38,66,63,"ff9426",0.23)
	dust(false, 38)


func board() -> void:
	winter()
	oval(128,100,72,4,"273a67")
	for x in [83,170]:
		box(x,37,11,64,INK)
		box(x+2,39,6,58,"804136")
		box(x+6,38,1,58,"c8753b")
		oval(x+6,99,12,4,"5082bc")
		oval(x+6,97,11,3,ICE)
	box(75,31,114,53,INK)
	for j in range(35,81,7):
		box(78,j,108,6,"723635")
		box(80,j,104,1,"bd6935")
		for i in range(6):
			box(n(79,171),j+n(1,5),n(3,12),1,CINDER)
	shape([64,38,130,8,197,38,193,43,130,17,68,43],INK)
	path([69,40,130,13,194,40],"8d4329",3)
	path([64,37,130,7,196,36],"638ad6",6)
	path([64,34,130,6,196,34],"cff5ff",5)
	for j in range(66,198,6):
		var y := int(8 + absf(j-130)*0.46)
		box(j,y,n(1,3),n(4,7),"ccedff")
		px(j,y+8,ICE)
	# Crossed arrows under a snow-covered gable.
	path([117,34,143,24],HONEY,2)
	path([117,24,143,34],HONEY,2)
	gild(130,29,CREAM)
	for sheet in [[89,46,19,21],[139,50,23,24],[111,37,25,35]]:
		var x:int = sheet[0]
		var y:int = sheet[1]
		var w:int = sheet[2]
		var h:int = sheet[3]
		box(x+1,y+2,w+2,h+2,CINDER)
		box(x,y,w,h,"c97941")
		box(x+1,y+1,w-2,h-5,"e6ae65" if x!=111 else "ffe29a")
		box(x+1,y+1,w-1,1,CREAM)
		for j in range(y+5,y+h-6,4):
			box(x+4,j,n(5,w-6),1,"aa5835")
		oval(x+w-5,y+h-6,4,4,"7c1f2f")
		oval(x+w-5,y+h-7,3,3,"d54228")
		px(x+w-6,y+h-8,CREAM)
		px(x+w/2,y+2,INK)
	stroke(175,35,175,42,INK,2)
	lantern(175,58,false)
	glow(130,62,62,45,"dc8134",0.33)
	dust(true,38)


func forge() -> void:
	hall()
	table(94)
	# A brick arch frames the brightest heat.
	oval(86,66,56,60,INK)
	oval(86,66,48,52,"8d3925")
	oval(86,68,45,49,"431f2c")
	for i in range(12):
		var a := PI + i * PI/11.0
		stroke(86 + int(48*cos(a)),66 + int(52*sin(a)),86 + int(56*cos(a)),66 + int(60*sin(a)),"6e3333",2)
		px(86 + int(47*cos(a)),66 + int(51*sin(a)),HONEY)
	box(41,58,91,35,"522131")
	for j in 34:
		var x := n(45,121)
		var y := 74 + n(1,12)
		var h := n(12,46)
		shape([x-5,y,x+1,y-h/2,x-2,y-h,x+6,y-h/2,x+8,y],"c63e1a" if j < 18 else "f7791e")
		shape([x,y,x+1,y-h/3,x+5,y],HONEY)
	glow(84,59,92,72,"ff6313",0.65)
	box(90,92,87,34,"331b25")
	for j in range(92,177,6):
		box(j,94,n(1,3),n(16,34),"23192b")
		box(j+3,94,1,n(3,22),"64283a")
	box(90,89,88,8,"452836")
	box(92,92,83,3,INK)
	box(88,101,90,4,INK)
	box(88,101,58,1,"783141")
	for j in range(95,175,14):
		px(j,102,HONEY)
	oval(131,90,44,5,"965137")
	# Steel anvil and horn, edge-lit in vermilion.
	shape([53,54,101,54,101,49,179,49,177,64,155,71,154,76,168,84,168,91,92,91,92,84,107,76,104,67,75,65],INK)
	shape([53,54,100,54,100,50,177,50,163,57,109,57,99,63,76,63],"5e3644")
	path([54,54,101,54,101,50,175,50],"ffbb52",2)
	path([55,55,78,63,100,65,108,73,103,78,91,84],"d24e24",2)
	shape([107,58,124,57,114,69,116,77,96,85,111,75,111,68],"572539")
	shape([140,83,156,80,164,84,100,86],"3f2c3d")
	box(109,60,62,1,"773c46")
	box(107,62,24,1,BRONZE)
	box(157,61,7,1,"633441")
	# White-hot stock held in tongs.
	path([92,46,148,49,186,45],"76202b",5)
	path([93,45,145,47,159,47],"ff5d15",4)
	path([97,45,148,47],"fffab1",2)
	path([153,48,177,44,210,28],INK,4)
	path([155,48,178,44,215,52],INK,4)
	oval(177,45,4,4,"2f2337")
	oval(176,44,2,2,"c76b38")
	glow(124,47,66,32,"ff3b09",0.62)
	glow(121,47,45,12,"ff9d37",0.8)
	# A hammer from the smith's right.
	path([134,18,193,5],"231222",7)
	path([137,15,193,4],BRONZE,2)
	shape([107,5,131,0,146,31,119,39],INK)
	shape([116,28,142,23,146,31,120,38],"783040")
	path([119,38,145,31],"ff9b25",2)
	path([111,7,117,25],"a85238",2)
	for j in 47:
		var x := n(73,182)
		var y := n(13,56)
		stroke(x,y,x+(x-125)/17,y-n(1,5),CREAM if j%4==0 else "fa861e")
	dust(false, 68)


func supper() -> void:
	hall()
	pane(138,-6,104,53)
	table(67)
	# Red runner with a stitched edge.
	shape([85,66,177,66,219,128,31,128],"771e36")
	for y in [77,108]:
		box(84,y,98,2,"b2473e")
	for x in range(65,194,9):
		path([x,113,x+4,110,x+8,113,x+4,116,x,113],"f5904a")
	oval(118,95,55,10,CINDER)
	# Bread with a cut edge.
	oval(185,86,32,6,"4e2025")
	oval(183,73,25,15,"9f4124")
	oval(184,70,24,12,"d27426")
	oval(198,74,14,12,"efaf56")
	oval(200,73,12,10,"ffde87")
	for x in [172,179,186]:
		path([x,60,x+5,64,x+8,70],HONEY,3)
		stroke(x+2,61,x+6,65,"7d3928")
	for j in 13:
		px(n(193,206),n(68,78),"cc7937")
	# A blue-glazed earthenware bowl of stew.
	shape([69,62,166,62,157,85,145,95,99,95,80,86],INK)
	shape([72,65,163,65,155,83,137,94,106,94,85,86],"263257")
	shape([74,65,90,69,99,84,116,92,98,90,84,83],"4a6381")
	path([75,69,90,75,109,77,134,76,159,71],"93c4bc",2)
	path([80,76,97,82,128,84,156,79],HONEY)
	for j in range(0,64,8):
		px(89+j, 79 + int(sin(j/64.0*PI)*5),CREAM)
	oval(117,61,49,14,"475e7d")
	oval(117,61,48,12,"d9d2ad")
	oval(117,61,45,10,"762728")
	oval(117,63,43,8,"cb4821")
	for i in range(39):
		var x := n(79,155)
		var y := n(58,66)
		oval(x,y,n(1,4),n(1,2),["8d3819", "ffd453", "9db548", "e59326"][i%4])
		if i%3==0:
			box(x-1,y-2,2,1,CREAM)
	path([142,61,179,30,182,31,145,63],"6d3325",3)
	stroke(141,60,179,29,"e89846",2)
	glow(125,55,61,29,"ff8120",0.30)
	for k in range(3):
		var x := 97+12*k
		path([x,54,x+4,48,x+3,42,x-2,36,x+3,28],"e7b497")
		path([x-3,50,x+1,46,x,42],"b08073")
	lantern(47,56,false)
	dust(false, 19)


func threshold() -> void:
	ramp(0,84,"493569","ffaa62",13)
	oval(124,51,28,28,"ffe5a3")
	for i in range(20):
		box(n(28,186), n(15,61), n(12,38), n(1,3), "fd9261")
	for i in range(47,204,25):
		hill(i, n(39,67), n(32,60),"966080","ffad77","583754")
	# The far arch and road are finally open.
	for i in range(54,201,11):
		box(i,n(51,65),4,31,"694069")
	box(53,69,154,4,"42365a")
	ramp(76,128,"c47779","34264c")
	for i in range(28):
		box(n(51,164),n(77,111),n(5,40),1,"694464")
	shape([121,74,129,74,158,125,80,125],"e89566")
	for j in range(15):
		box(n(107,133),n(81,112),n(1,15),1,CREAM)
	for sign_x in [-1,1]:
		var x: int = 126 + sign_x * 61
		var h: int = x - sign_x * 4
		box(0 if sign_x<0 else x,0,67,95,INDIGO)
		for j in 6:
			var dx: int = h + (5 - j) * 6 * -sign_x
			box(dx - 18, 8*j-6, 36, 12, INK)
			box(dx - 16, 8*j-6, 32, 8, "4a2840")
			box(dx - 13, 8*j+1, 26, 1, "a04d46")
			px(dx - 14 * sign_x,8*j, HONEY)
		for k in range(-2,88,12):
			box(x - 15,k,32,11,INK)
			box(x - 13,k,28,10,"3e3049")
			box(x - 14 * sign_x,k,2,11,"d97655")
			box(x - 10 * sign_x,k,1,9,BRONZE)
			box(x - 6 * sign_x,k,2,8,"6e3b4d")
		for k in [35,38,82]:
			box(x-20,k,40,3,INK)
			box(x-19,k,38,1,"734055")
			box(x-17*sign_x,k,5,1,"ffa34d")
		# Broken stone gauntlets in the snow.
		for i in range(10):
			var u: int = x + n(-26,20)
			var y := n(85,104)
			oval(u,y,n(14,23),n(3,6),INDIGO)
			oval(u,y-3,n(7,18),n(1,3),"aa8aa7")
		for i in range(4):
			var u: int = x + (18+i*6)*-sign_x
			var y := 77 + (i%2)*4
			box(u-4,y,9,16,INK)
			box(u-3,y+1,6,12,"7b3955")
			box(u-3,y+1,6,3,"f39850")
			box(u-2,y+6,6,1,"c56040")
			px(u,y+3,CREAM)
			oval(u,y+15,6,2,"df9aac")
	glow(126,48,89,73,"ff852b",0.40)
	dust(false, 47)


func _cog(x: int, y: int, r: int) -> void:
	for j in 16:
		var angle := TAU * j / 16
		box(x + roundi(cos(angle)*r) - 2, y + roundi(sin(angle)*r) - 2, 5, 5, "875134")
	oval(x,y,r,r,"bc7b36")
	oval(x,y+1,r-2,r-2,CINDER)
	oval(x,y,r-3,r-3,INK)
	for j in 6:
		var angle := TAU * j / 6
		stroke(x,y,x+roundi(cos(angle)*(r-2)),y+roundi(sin(angle)*(r-2)),BRONZE,2)
	oval(x,y,4,4,HONEY)
	oval(x,y,2,2,"653a29")


func cores() -> void:
	hall(false)
	table(94)
	for x in range(11,254,19):
		box(x,0,13,98,INK)
		box(x+2,0,8,97,"533240")
		box(x+3,0,2,96,"9e5a4a")
		box(x+5,0,3,94,"55333c")
		var y := n(21,49)
		box(x-1,y,14,6,"72403b")
		box(x,y,12,1,"e08350")
	for pair in [[46,75,29],[62,34,10],[80,50,11],[205,54,25],[179,80,11],[205,93,9],[227,82,6]]:
		_cog(pair[0],pair[1],pair[2])
	oval(128,101,83,7,INK)
	shape([81,94,81,30,101,12,154,12,176,32,176,94],INK)
	shape([85,98,85,33,101,15,154,15,172,33,172,98],"c58341")
	shape([87,97,87,34,103,17,152,17,170,34,170,97],"253144")
	box(93,38,71,54,INK)
	box(120,35,16,58,"423637")
	box(92,58,72,8,BRONZE)
	for u in [95,159]:
		for v in [31,90]:
			oval(u,v,3,3,BRONZE)
			oval(u-1,v-1,2,2,HONEY)
			px(u-1,v-1,CREAM)
	for x in [111,145]:
		for y in [44,76]:
			oval(x,y,16,16,INK)
			oval(x,y-1,14,14,HONEY)
			oval(x,y,13,13,BRONZE)
			oval(x,y,12,12,INK)
			oval(x,y,10,10,"0b6d91")
			oval(x,y-1,9,9,"47c5c6")
			oval(x,y,7,7,"ace3ee")
			oval(x-1,y-2,7,6,"fff9df")
			gild(x-4,y-4)
			glow(x,y,29,27,"03b1ef",0.65)
	gild(128,60,HONEY)
	box(72,97,113,6,INK)
	box(77,98,104,1,"b77349")
	glow(125,67,111,87,"039994",0.21)
	dust(true, 32)


func _crate(x: int, y: int, w: int) -> void:
	box(x-1, y-1,w+2,w+2,INK)
	box(x+1,y,w-2,w,"713126")
	for i in range(2,w,4):
		box(x+i,y,2,w,"95452c")
	path([x,y,x+w-2,y,x+w-2,y+w-2,x,y+w-2,x,y],BRONZE,2)
	path([x+1,y+w-3,x+w-4,y+1],HONEY,2)
	box(x,y,w,1,HONEY)
	for u in [x+1,x+w-2]:
		px(u,y+1,CREAM)
		px(u,y+w-2,CREAM)


func delivery() -> void:
	winter()
	# A loaded sledge by the storehouse, tied with red twine.
	box(0,0,94,87,INK)
	for j in range(0,87,7):
		box(1,j,89,6,"532938")
		box(2,j,82,1,"945042")
	box(80,0,9,82,"281528")
	box(88,0,2,80,HONEY)
	pane(8,-5,50,52)
	lantern(75,43)
	oval(45,90,53,10,"3f5ea2")
	oval(45,85,54,9,ICE)
	oval(132,97,67,6,"38477e")
	oval(138,95,56,3,INDIGO)
	for x in [102,142,170]:
		box(x,74,6,20,INK)
		box(x+2,74,2,17,"c76536")
	path([81,92,182,92,192,85,194,80],INK,5)
	path([82,92,181,92,191,85,193,80],"ed9c50",2)
	_crate(91,50,24)
	_crate(115,43,32)
	_crate(147,51,23)
	box(99,39,41,12,CINDER)
	oval(119,40,21,6,"dca669")
	box(102,40,36,7,"a77142")
	path([103,39,116,41,139,39],CREAM)
	oval(154,45,13,7,"dbaf68")
	oval(154,45,6,6,"9f613e")
	oval(154,45,4,4,"e4b465")
	oval(154,45,2,2,"7c453a")
	box(87,74,101,6,INK)
	box(88,74,99,2,BRONZE)
	box(91,74,94,1,HONEY)
	for k in [106,133,160]:
		path([k,32+k/20,k+6,78],"791737",4)
		path([k,32+k/20,k+6,78],"f13636",2)
		px(k+1,33+k/20,"ffaf54")
	path([91,68,134,56,172,65],"d73038",3)
	path([129,55,126,48,119,48,123,53,135,56,143,47,149,48,146,53,135,56],"f74a3d",2)
	gild(134,55)
	box(177,59,9,15,INK)
	box(179,62,5,9,HONEY)
	box(180,63,3,7,CREAM)
	glow(181,66,26,25,"ff6615",0.73)
	glow(89,58,59,69,"f77729",0.45)
	dust(true,55)


func bow() -> void:
	hall(false)
	table(5)
	# Rolled plans, showing the arc of a possible shot.
	shape([30,12,149,22,138,116,20,105],"844431")
	shape([29,11,146,21,135,112,16,100],"c2864a")
	path([30,10,150,20],CREAM,5)
	path([17,101,138,113],HONEY,5)
	for i in range(8):
		stroke(38,28+i*9,104,33+i*9,"b27748")
	path([30,87,38,80,45,75,55,73,70,74,101,82,111,88],"905739")
	# Armorer's indigo cloth.
	shape([109,9,222,4,244,128,128,128],"14314c")
	path([115,10,134,127],"4f89ab",3)
	path([112,10,132,127],"0d1939",2)
	# The arc and string.
	var curve := [47,87,60,77,72,52,82,45,95,41,113,39,130,40,152,36,168,37,183,42,204,70,216,77]
	path(curve,INK,8)
	path(curve,BRONZE,6)
	path(curve,HONEY,3)
	path(curve,CREAM)
	stroke(47,90,219,79,"5b3024",3)
	stroke(47,88,219,77,CREAM)
	for j in range(111,143,3):
		stroke(j,39,j+1,46,INK,3)
		stroke(j,38,j+1,45,"17899a",2)
		px(j,39,ICE)
	for j in [46,105,144,212]:
		var v := 82 if j==46 else (72 if j==212 else 39)
		shape([j-4,v+4,j+4,v-3,j+11,v+5,j+4,v+11],BRONZE)
		oval(j+4,v+3,4,4,HONEY)
		oval(j+4,v+3,2,2,"12abc7")
		gild(j+2,v+1)
	shape([52,65,61,59,80,59,75,65,80,70,61,71],"259eaa")
	stroke(51,65,198,60,INK,3)
	stroke(51,65,198,60,HONEY)
	shape([187,54,206,60,188,67,191,61],ICE)
	shape([192,61,205,60,189,66],"147486")
	glow(190,57,38,29,"06cedf",0.35)
	glow(81,62,79,68,"eb761c",0.25)
	dust(false,38)


func spire() -> void:
	ramp(0,84,"071039","267fc1",14)
	# Northern lights.
	for x in range(W):
		var base := 40 + roundi(14 * sin(x*0.027) + 3 * sin(x*0.13))
		var h := n(11,27)
		for k in range(h):
			var y := base-k
			if y < 0 or y >= H: continue
			var c := img.get_pixel(x,y)
			img.set_pixel(x,y,c.lerp(tone("24d5bf"),pow(1.0-k/float(h),1.7)*0.46))
	oval(137,39,29,29,"ffe6ba")
	oval(135,37,27,27,"fff0d1")
	glow(135,40,73,66, "ffe8ad",0.33)
	for x in [8,42,69,175,207,246]:
		hill(x,n(26,61),n(43,73),"386097","98c0f6","272954")
	shape([0,87,33,79,84,78,96,62,104,63,121,47,151,59,160,72,177,74,206,83,256,77,256,128,0,128],"1b2c5b")
	for castle in [[97,51,7],[110,35,10],[117,47,7],[130,22,14],[141,38,10],[151,47,7],[161,56,6]]:
		var x:int = castle[0]
		var y:int = castle[1]
		var w:int = castle[2]
		box(x-w/2,y,w,67-y,INK)
		box(x-w/2,y,2,67-y,"394777")
		shape([x-w/2-3,y,x,y-int(w*1.36),x+w/2+3,y],INK)
		path([x-w/2-3,y,x,y-int(w*1.36)],"8ebbee")
		box(x-1,y-w-9,1,10,INK)
		for v in range(y+3,65,7):
			if n(0,3)>0:
				box(x-1,v,2,3,HONEY)
				px(x-1,v,CREAM)
	box(123,54,10,13,BRONZE)
	box(125,55,6,13,CREAM)
	oval(128,55,3,3,CREAM)
	glow(128,60,34,29,"ff771a",0.65)
	path([128,66,117,72,144,81,93,95,119,116],HONEY,2)
	for x in range(-7,263,12):
		if x<88 or x>161:
			pine(x,107,n(33,76),INK,"496aa5")
		var y := 103 + int(sin(x*0.052)*7) + n(0,4)
		oval(x,y+12,22,13,INDIGO)
		oval(x,y+4,16,6,"517cb0")
		oval(x,y+2,n(12,16),3,ICE)
	dust(true,93)
