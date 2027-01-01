extends "causeway.gd"
## Floors use the same line of contact in every trial. Project the narrow
## upper face in front of a darker back row and a bevel facing the viewer.
## Save a separate pen stroke for the binding on the shadow side.

func paving() -> void:
	var x := -11
	var row := 0
	while x<LENGTH:
		var w := n(21,46)
		var shine := n(3,5)
		var back := 36+n(0,2)
		var end_x := x+w
		box(x,back,w,46-back,p[0])
		box(x+1,back,w-3,2,p[2])
		box(x+1,back,w/2,1,p[3])
		box(x,back+1,3,1,p[4])
		box(x-2,39,w,4,p[1])
		box(x,39,w-2,1,p[3])
		box(x-1,40,w-2,2,p[shine])
		box(x-2,41,w-2,2,p[shine-1])
		box(x-2,42,w-2,1,p[shine+1])
		box(x-1,42,n(3,w/2),1,p[shine+2])
		box(end_x-10,40,n(2,6),1,p[shine-1])
		box(end_x-5,41,2,1,p[2])
		if row%3==1 and w>=29:
			# Mortise under a small brass clasp.
			box(end_x-12,40,4,6,p[1])
			stroke(end_x-9,39,end_x-11,42,METAL[5])
			box(end_x-11,42,2,3,METAL[6])
			px(end_x-11,42,METAL[8])
		else:
			var nick := n(7,w-6)
			box(x+nick,41,n(2,5),1,p[3])
			box(x+nick-1,42,3,2,p[2])
			px(x+nick-1,42,p[4])
			px(x+nick+2,42,p[6])
		box(x-1,44,w/2,1,p[3])
		box(x-1,44,n(2,7),1,p[4])
		x = end_x
		row += 1


func cloister() -> void:
	for x in range(-2,LENGTH,96):
		# A second rib in the book gallery catches reflected candlelight.
		for half in [0,48]:
			var at: int = x+half
			for t in 48:
				var d := absf((t-24.0)/24.)
				var y := 75+roundi(18.*(1.-sqrt(1.-d*d)) + d*11.)
				box(at+t,51,1,y-48,"081224")
				box(at+t,y-6,1,5,"0d2835")
				px(at+t,y-3,"1a4444")
				if t%7==0:
					box(at+t,y-6,1,6,"091420")
			box(at-3,87,7,57,"091222")
			box(at-2,85,2,59,"10303b")
			for y in [81,84,87,107,132]:
				box(at-5,y,11,1,"234340")
		for side in [-1,1]:
			var u: int = x+side*14
			path([u,80,u+side*9,69,u+side*26,67],p[0],6)
			path([u,80,u+side*9,69,u+side*26,67],METAL[3],3)
			path([u,77,u+side*9,67,u+side*26,66],METAL[5])
			box(u+side*9-3,68,7,4,p[1])
			px(u+side*9,69,METAL[6])


func reading_lamps() -> void:
	for x in range(142,LENGTH,192):
		# Closed book-shaped hinge and an oil lamp on a fine suspension.
		box(x-1,63,3,21,p[0])
		box(x,64,1,18,METAL[4])
		path([x-6,87,x,80,x+6,87,x,97,x-6,87],METAL[3],3)
		path([x-6,87,x,80,x+6,87],METAL[6])
		oval(x,88,3,5,METAL[4])
		oval(x,88,2,4,METAL[7])
		box(x-1,86,2,4,"fff8bb")
		glow(x,88,16,20,"ff7b32",.18)
		px(x,98,METAL[7])
	for x in range(-2,LENGTH,96):
		for side in [-1,1]:
			var at: int = x+side*14
			box(at-3,62,7,4,METAL[3])
			box(at-2,62,5,1,METAL[6])
			px(at-1,63,METAL[7])
			box(at,68,1,59,p[3])
			for h in [75,92,109]:
				box(at-1,h,3,2,METAL[4])
				px(at-1,h,METAL[6])


func warp_threads() -> void:
	# The back warp is in shade. The shuttle is sewn into the front band.
	for x in range(-6,LENGTH,115):
		for side in [-1,1]:
			for n_thread in 8:
				var far: int = x+side*(38+n_thread*6)
				var near: int = x-side*(1+2*n_thread)
				stroke(near,58,far,145,"2b142b" if n_thread%3 else "411a30")
				stroke(near,54,near,144,"1c1127")
		for i in 21:
			var y := 87+i*3
			box(x-9,y,n(17,20),1,"461931")


func brocade(x: int, dx: int, y: int) -> void:
	var u := float(dx)/115.0
	var folds := sin(PI*u*9.0+1.3*sin(u*TAU))
	var line := roundi(folds*3.)
	# Shadows meet at the pinched pleats near the clasps.
	if line>=2:
		box(x,y-16,1,7+line,p[4])
		box(x,y-16,1,2,"c64343")
	elif line<0:
		box(x,y-18,1,8,p[2])
		box(x,y-6,1,2,p[3])
	if dx>10 and dx<105:
		var h := absi(posmod(dx+2,10)-5)
		px(x,y-13+h,METAL[5])
		px(x,y-7-h,METAL[6])
		if h==0:
			box(x,y-11,1,3,METAL[7])
	if dx%10==3:
		box(x,y,1,5,METAL[4])
		px(x,y+4,METAL[7])


func magma_chamber() -> void:
	# Keep a second bank of shards dark. Only isolated veins of the
	# hot rock are exposed in the gaps below the overhanging walkway.
	var x := -19
	while x<LENGTH:
		var width := n(6,16)
		var y := n(81,118)+roundi(13*cos(x*.047))
		var spike := x+n(2,width-2)
		shape([x,52,x+width,52,x+width,y-10,spike,y,x,y-3],"150f21")
		stroke(x+width-1,69,x+width-1,y-12,"32122c")
		path([x,y-3,spike,y,x+width-1,y-10],"5a2236")
		if n(0,4)==0:
			box(x+width-2,y-19,1,n(4,8),"b0342b")
			glow(x+width,y-12,17,24,"e73412",.21)
			px(x+width-1,y-12,p[6])
		x+=width+n(0,2)


func soot(x: int, tip: int, width: int, bottom: int) -> void:
	var lip := bottom-9
	for edge in range(0,width-2,3):
		var y := n(51,maxi(52,lip))
		box(x+edge,y,2,n(2,7),p[2])
		px(x+edge+1,y,p[3])
	stroke(tip,bottom-7,tip,bottom-1,p[3])
	path([x+1,bottom-13,tip,bottom-2,x+width-1,lip-1],p[4])
	if width>13:
		var y := n(52,maxi(54,lip-6))
		path([x+1,y,tip-1,y+4,x+width-3,y+1],p[3])
		path([tip-1,y+4,tip-3,y+9],p[4])
		stroke(x+2,y,tip-1,y+3,p[4])



func grotto() -> void:
	for x in range(-6,LENGTH+3,104):
		# Water in the gap between the ribs. Each distant reflection is
		# broken into short horizontal flats in the same three inks.
		for i in 102:
			var y := 73+roundi(28.*sin(PI*i/104.))
			box(x+i,54,1,y-53,"08152f")
		for i in 38:
			var d := n(29,78)
			var y := n(60,99)
			box(x+d,y,n(2,13),1,"112748" if i%4 else "133252")
			if i%5==0:
				box(x+d+5,y+2,5,1,"1b3e5c")
		for i in range(-37,38,11):
			var at := x+52+i
			var bottom := n(84,110)
			path([at,61,at-3,75,at+1,86,at,bottom],"0f213b",2)
			oval(at,bottom,2,3,"123957")
			px(at-1,bottom-1,"236278")
		shape([x+39,86,x+52,95,x+65,86,x+52,115],"0c193b")
		path([x+39,86,x+52,95,x+65,86],"24507e")
		path([x+43,94,x+52,111,x+61,94],"256389")


func nautilus(x: int) -> void:
	for s in [-1,1]:
		for i in 4:
			var ax: int = x+s*(9-i*2)
			var y := 61+5*i
			path([ax,y+5,ax+s*6,y-2,ax+s*12,y-4],p[3],2)
			path([ax,y+4,ax+s*6,y-3,ax+s*12,y-5],p[5])
			px(ax+s*12,y-5,p[6])
		path([x,104,x+s*6,84,x+s*6,74],p[4])
		stroke(x+s*3,101,x,112,p[5])
	path([x-5,56,x-2,51,x+3,52,x+4,58,x+2,62],p[7])
	glow(x,58,12,16,"4efbfb",.13)
	px(x,112,p[7])
	for i in 3:
		var dx := x+n(14,36)
		var dy := n(81,99)
		var r := n(1,2)
		oval(dx,dy,r,r,p[4])
		px(dx-1,dy-1,p[6])


func outer_orbit() -> void:
	# The constellation behind the pendants repeats at twice their pitch.
	for x in range(-3,LENGTH+16,128):
		for d in 128:
			var t := float(d)/128.
			var y := 66+roundi(sin(t*PI)*25.0)
			px(x+d,y,"361f54")
			px(x+d,y+2,"211840")
			px(x+d,69+roundi(9.*sin(t*PI)),"482752")
		for s in [-1,1]:
			for i in 2:
				var at: int = x+s*(28+8*i)
				var end_y := 124-9*i
				path([at,66,at-s*7,87,at,end_y],"2e2153")
				oval(at,end_y,1,1,"694689")
		var cx := x+64
		box(cx,71,1,37,"4c3175")
		path([cx,82,cx-8,91,cx,100,cx+8,91,cx,82],"66375b")
		shape([cx-4,90,cx,85,cx+4,90,cx,99],"764a83")
		stroke(cx,86,cx,94,p[6])
		box(cx-2,91,5,1,p[5])
		px(cx,91,p[7])
		px(cx,109,p[6])


func sunstone(x: int) -> void:
	# The facet catches the last light as the guardian opens its wings.
	shape([x-5,55,x,48,x+5,55],p[7])
	path([x-5,55,x,58,x+5,55,x,70,x-5,55],p[5])
	stroke(x+1,59,x+1,65,p[7])
	px(x,49,p[8])
	box(x-1,54,3,1,p[7])
	box(x-1,85,3,1,METAL[7])
	for s in [-1,1]:
		path([x+s*16,52,x+s*31,53,x+s*40,48],METAL[4])
		path([x+s*16,52,x+s*25,58,x+s*42,58],p[4])
		path([x+s*11,65,x+s*29,61,x+s*40,58],p[5])
		for j in range(15,39,5):
			px(x+s*j,54,p[4])
		for j in range(3):
			var u: int = x+s*(21+j*7)
			var cy := 49+3*j
			path([u,cy,u+3*s,cy-1,u+6*s,cy],METAL[5])
		box(x+s*32,50,1,4,METAL[5])
		px(x+s*32,50,p[7])
	glow(x,55,12,19,"b477fc",.15)
