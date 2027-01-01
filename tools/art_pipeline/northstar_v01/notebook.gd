extends "chronicle.gd"
## Iven's diagrams are qualitative. He sketches the direction of growth,
## while measurements for a particular trial stay in the range.
const NOTES := ["fades","holds","branches","scrap","roster","warmth","supper_table"]


func write(folder: String) -> bool:
	for i in NOTES.size():
		begin(77+i)
		match i:
			0,1,2: chart(i)
			3: scrap()
			4: roster()
			5: moved()
			6: hall_meal()
		finish(false)
		if img.save_png(folder+"chronicle/"+NOTES[i]+".png")!=OK:
			return false
	return true


func quill(x: int,y: int) -> void:
	oval(x,y+18,17,5,INK)
	oval(x,y+10,12,10,INDIGO)
	box(x-8,y-2,14,10,INDIGO)
	box(x-8,y-3,17,4,BRONZE)
	box(x-7,y-2,13,1,HONEY)
	oval(x-5,y+9,3,5,"20538d")
	px(x-6,y+6,ICE)
	shape([x+2,y-6,x+20,y-42,x+40,y-52,x+31,y-37,x+34,y-39,x+25,y-23,x+22,y-26,x+14,y-13],INDIGO)
	shape([x+5,y-10,x+21,y-41,x+37,y-49,x+30,y-38,x+32,y-38,x+19,y-22,x+11,y-15],"5fb5c3")
	path([x+3,y,x+14,y-25,x+31,y-42],CREAM,2)
	path([x+13,y-25,x+22,y-40,x+34,y-48],ICE)
	gild(x-5,y-2)


func chart(sample: int) -> void:
	table(4)
	pane(4,5,44,35)
	oval(134,101,81,11,INK)
	for i in 4:
		shape([63+i*4,20+i*2,175+i*4,16+i*3,187+i*2,87+i*4,65+i*2,96+i*3],
			["481d2e","c6763b","864231","e6aa5a"][i])
	box(70,27,111,72,CINDER)
	box(72,29,107,66,"996035")
	box(74,30,104,64,"0e2139")
	for y in range(36,93,10):
		box(76,y,100,1,"203951")
	for x in range(76,176,10):
		box(x,32,1,60,"203951")
	path([82,38,82,86,170,86],"6a8b9c")
	for i in 8:
		box(88+i*11,86,1,3,ICE)
	# The faint straight mark is the same reference in all three.
	for i in range(84,175,5):
		box(i,64,2,1,"a8896a")
	var pen: String = [ICE,CREAM,"81ffcf"][sample]
	var last:=Vector2i(87,64)
	for i in 8:
		var dy:=roundi(16*(1.0-exp(-i*0.55))) if sample==0 else 0 if sample==1 else -roundi(1.2*(pow(1.54,i)-1))
		var tip:=Vector2i(87+i*11,64+dy)
		stroke(last.x,last.y,tip.x,tip.y,pen,2)
		oval(tip.x,tip.y,3,3,INK)
		oval(tip.x,tip.y,2,2,pen)
		px(tip.x,tip.y,"f8fff8")
		glow(tip.x,tip.y,13,10,pen,0.25)
		last=tip
	# Chalk and a small sandglass.
	stroke(92,99,128,95,INDIGO,6)
	stroke(92,99,128,95,ICE,4)
	stroke(92,99,128,95,CREAM)
	for y in [46,80]:
		box(42,y,26,6,INK)
		box(44,y,22,2,HONEY)
	for x in [43,64]:
		box(x,51,2,28,BRONZE)
		box(x,53,1,23,CREAM)
	shape([46,53,63,53,56,64,63,78,47,78,54,64],"494965")
	shape([49,55,61,55,55,65,55,75],HONEY)
	shape([46,78,55,72,63,78],HONEY)
	gild(59,53)
	quill(196,76)
	lantern(18,74,false)
	glow(175,40,114,58,"27679d",0.13)
	dust(false,20)


func scrap() -> void:
	bench()
	oval(117,98,78,9,CINDER)
	shape([67,23,113,30,136,25,179,26,173,98,118,94,69,104],INK)
	shape([69,22,112,29,141,25,176,26,170,94,123,91,68,100],"e4c283")
	path([120,33,125,90],"a65932",2)
	for j in 6:
		stroke(85,36+j*8,111,38+j*8,"af7e50")
	shape([42,61,61,49,78,55,83,50,117,55,111,68,114,83,101,83,96,96,69,97,63,100,49,95],BRONZE)
	shape([43,63,62,51,75,57,81,52,114,57,109,69,111,81,99,81,95,93,66,97,61,95,50,93],"ebb760")
	for x in [78,151]:
		var d:=62 if x<100 else 45
		for pair in [[0,0,-10,10],[0,0,10,10],[-10,10,-16,21],[-10,10,-5,21],[10,10,5,21],[10,10,16,21]]:
			var p:=Vector2i(x+pair[0],d+pair[1])
			var q:=Vector2i(x+pair[2],d+pair[3])
			stroke(p.x,p.y,q.x,q.y,"883627",2)
			oval(q.x,q.y,3,3,"873024")
			oval(p.x,p.y,3,3,"9a2f27")
			px(p.x,p.y,CREAM)
	quill(194,70)
	dust(false,30)


func roster() -> void:
	hall()
	pane(2,25,48,43)
	for j in range(36,98,10):
		box(51,j,158,10,INK)
		box(55,j+1,148,8,"71342b")
		box(59,j+2,134,1,BRONZE)
	box(75,22,99,82,INK)
	box(77,24,96,79,"b17434")
	shape([86,24,168,21,169,99,158,94,136,101,122,97,85,101],"f1c982")
	for y in range(37,95,9):
		for j in range(2):
			for x in range(94,147,9):
				box(x,y+j,n(5,9),1,"9d6645")
		box(156,y-1,5,4,BRONZE)
	for y in [45,54,63]:
		stroke(92,y+4,164,y-4,"772332",3)
		stroke(91,y+3,163,y-5,"d13a2e")
	for x in [93,161]:
		oval(x,30,4,4,CINDER)
		oval(x,29,3,3,"bd4f24")
		px(x-1,28,CREAM)
	lantern(197,64)
	dust(false,36)

func moved() -> void:
	stool(true)
	glow(89,61,128,124,"e05416",0.28)
	glow(156,93,76,61,"ff7633",0.19)
	dust(false,22)


func broth(x: int,y: int,r: int,base: String,glaze: String) -> void:
	oval(x+3,y+8,r+6,5,CINDER)
	oval(x+1,y+6,r,6,INK)
	oval(x,y+2,r+1,9,INK)
	oval(x,y+2,r,8,base)
	for j in range(5):
		box(x-r+3+j*3,y+4,1,2+n(0,2),glaze)
	oval(x,y,r+2,6,INK)
	oval(x,y,r+1,5,glaze)
	oval(x,y,r,4,base)
	oval(x,y+1,r-1,3,"ce5320")
	oval(x-3,y,r/2,2,HONEY)
	for i in 6:
		box(x+n(-7,6),y+n(0,1),3,1,"ffcb69" if i%3 else "812826")
	px(x-6,y+4,CREAM)


func hall_meal() -> void:
	hall()
	pane(37,6,61,51)
	pane(166,6,56,51)
	lantern(133,39)
	table(56)
	shape([95,56,162,56,203,127,38,127],"742431")
	for x in [96,99,158,161]:
		var side:=1 if x>120 else -1
		stroke(x,56,x+side*45,127,HONEY)
	for y in range(59,123,9):
		for x in range(88-y/4,171+y/5,6):
			px(x,y,"bb3623")
	broth(109,57,12,"6b4560","f0b888")
	broth(153,57,13,"1f4975",ICE)
	broth(67,71,15,"a64f24",HONEY)
	broth(198,72,15,"414576",ICE)
	oval(131,80,40,8,CINDER)
	oval(127,77,39,8,"964626")
	oval(127,76,38,7,HONEY)
	oval(126,74,35,7,"642334")
	# A loaf with three angled cuts.
	oval(127,71,26,10,CINDER)
	oval(126,68,25,9,"b05022")
	oval(124,66,22,7,"ed872d")
	oval(122,64,18,5,"ffbe5e")
	for i in range(3):
		var x := 111+i*10
		path([x,61,x+4,63,x+8,69],"b0431c",3)
		path([x+2,60,x+8,64,x+10,69],"ffde89",2)
	for i in 14:
		px(n(110,136),n(66,72),CREAM)
	glow(128,51,86,56,"ff7141",0.22)
	broth(91,92,17,"194568",ICE)
	broth(162,94,18,"af4c1f",HONEY)
	for x in [67,144,198]:
		path([x,61,x+1,56,x-3,51,x-4,48,x-1,44],"cb9274")
		path([x+4,57,x+4,54,x+1,49],"936666")
	for x in [45,207]:
		oval(x,98,7,3,CINDER)
		stroke(x,98,x-11,119,CINDER,4)
		stroke(x,97,x-11,118,HONEY,2)
		oval(x,97,6,3,HONEY)
		oval(x,96,5,2,"c66a32")
	dust(false,45)
