extends "tower_joinery.gd"
## Six bounded walkways. The projected edge is identical to the proof
## floors but the structure beneath it changes with the tower machinery.
const Train := preload("res://src/presentation/art/gauge_train.gd")
const COG_BRONZE := ["0e0d19","191422","362330","513240","794641","ad6550","d08d56","ffcc74"]
const PATINA := ["0e0d19","101722","1c2731","2c3c43","405153","5b7468","83a78b","bcd8a6"]
const STAGES := {
	"archive":["060f20","0b1728","162f37","214741","216953","3d9882","68c29c","a2f9ce","fbffe2"],
	"loom":["170d24","23132b","411833","79203b","a62c44","ce4939","e7824b","ffc769","fff5c9"],
	"kiln":["0c091e","190f23","2f1931","562339","7d2a3a","b82f2c","ed5422","ffc046","fff5bf"],
	"vault":["0b0c24","111434","192247","192f52","215381","3c83a7","60c8d5","afffff","fff6e7"],
	"gauge":["0a111b","1c202c","322a38","50353c","744544","a86a4d","ecaf5d","f7d892","ffffd9"],
	"zero":["0a0a1b","12112a","1f1841","2e2053","4e387c","75539a","bb8adb","f5d3fa","ffffea"]
}


func write_spire(out: String) -> bool:
	for place in STAGES:
		k = place
		p = STAGES[place]
		rng.seed = 1227309+STAGES.keys().find(k)*651
		img = Image.create(LENGTH,DEPTH,false,Image.FORMAT_RGBA8)
		match place:
			"archive": _library()
			"loom": _saffron()
			"kiln": _basalt()
			"vault": _seabed()
			"gauge": _meridian()
			"zero": _zenith()
		if img.save_png(out+"halls/"+place+"_floor.png")!=OK:
			return false
	return _clockwork(out)


func _library() -> void:
	# Carved reading lofts. The dark shelving recedes under the brass rail.
	cloister()
	_foundation()
	paving()
	for x in range(-2,LENGTH,96):
		box(x-14,63,28,84,p[0])
		for y in [68,88,108,128]:
			var a := x-11
			while a<x+8:
				var w := n(2,5)
				var h := n(9,17)
				var col: String = [p[3],p[4],METAL[3],METAL[4],METAL[5]][n(0,4)]
				box(a,y+18-h,w-1,h,col)
				box(a,y+20-h,w-1,1,METAL[5])
				box(a,y+15,w-1,1,METAL[6])
				a+=w
			box(x-15,y+18,30,2,METAL[3])
			box(x-14,y+18,28,1,METAL[5])
		for step in [-14,11]:
			box(x+step,65,3,79,p[2])
			box(x+step,65,1,79,p[4])
		if posmod((x+2)/96,3)==1:
			for j in range(3):
				var at := x-39+j*8
				box(at,50,2,17+j*3,METAL[4])
				oval(at+1,67+j*3,3,4,p[3])
				px(at,66+j*3,METAL[7])
		for j in [0,17]:
			path([x+40+j,53,x+48+j,61,x+40+j,69,x+32+j,61,x+40+j,53],METAL[4],2)
			_rivet(x+40+j,61,p)
	for x in range(0,LENGTH,8):
		box(x,48,6,6,p[1])
		path([x,52,x+3,49,x+6,52],METAL[5])
		box(x+2,52,3,2,p[4])
	box(0,47,LENGTH,1,METAL[6])
	box(0,54,LENGTH,1,METAL[4])
	reading_lamps()
	# Group candles where the reader has left a book open. The rest of
	# the edge alternates empty space with rolls and small leaning piles.
	for group in [[55,3],[208,1],[344,2],[611,3],[749,1],[886,2]]:
		var x: int = group[0]
		for j in group[1]:
			var at: int = x+j*6
			var y := n(25,34)
			box(at-2,y,5,40-y,METAL[3])
			box(at-1,y,3,39-y,METAL[6])
			box(at,y,2,n(1,4),METAL[8])
			box(at,y-3,1,5,METAL[1])
			oval(at,y-4,1,2,METAL[7])
			px(at,y-5,"ffffda")
			glow(at,y-3,18,25,"ff8629",.5)
			glow(at,40,28,10,"ff8a31",.17)
	for x in [16,186,232,372,478,523,637,719,837,903]:
		var count := n(1,4)
		var bottom := 39
		for j in count:
			var width := n(12,23)
			var h := n(4,6)
			var at: int = x-width/2+n(-2,2)
			var binding: String = [p[4],METAL[4],"8d3a2c","2a4162"][n(0,3)]
			box(at-1,bottom-h,width+2,h+1,METAL[1])
			box(at,bottom-h+1,width,h-1,binding)
			box(at,bottom-h,width,1,METAL[5])
			if j%3!=0:
				box(at+3,bottom-h+1,width-3,h-2,METAL[6])
				box(at+2,bottom-h+1,width-3,1,"f2c88e")
			else:
				for edge in [1,3,width-3]:
					box(at+edge,bottom-h+1,1,h-2,METAL[6])
			bottom-=h
		if x%2==0:
			# Protruding crimson silk bookmark.
			var edge: int = x+4
			box(edge,bottom+2,3,44-bottom,"5c2431")
			box(edge+1,bottom+2,1,43-bottom,"c04a31")
			px(edge+1,45,METAL[6])
	for i in 19:
		var at := n(0,LENGTH)
		var row := n(37,40)
		path([at,row,at+5,row-1,at+11,row],METAL[6])
		box(at+2,row-1,5,1,"e3c18d")


func _saffron() -> void:
	warp_threads()
	paving()
	box(0,46,LENGTH,9,p[0])
	for i in range(0,LENGTH,4):
		box(i,46,3,7,p[2])
		box(i,49,3,3,p[4])
		box(i,47,3,1,p[6])
	for x in range(-6,LENGTH,115):
		for j in 116:
			var bend := float(j)/115.
			var low := roundi(56+28*sin(PI*bend))
			box(x+j,54,1,low-52,p[1])
			box(x+j,low-19,1,18,p[2])
			box(x+j,low-15,1,10,p[3])
			box(x+j,low-4,1,2,METAL[5])
			box(x+j,low-3,1,1,METAL[6])
			brocade(x+j,j,low)
			if j%5==2:
				box(x+j,low,1,3,METAL[5])
		for side in [-1,1]:
			var a: int = x+side*6
			path([a,46,a-15*side,84,a,119,a+6*side,103,a,61],p[1],6)
			path([a,46,a-15*side,84,a,119],p[4],3)
			path([a-1,46,a-15*side-1,84,a-1,119],METAL[6])
		shape([x-14,54,x+14,54,x+13,95,x,112,x-13,95],p[2])
		shape([x-10,55,x+11,55,x+9,94,x,108,x-9,94],p[3])
		box(x-6,57,4,41,p[4])
		path([x-11,55,x-10,94,x,106,x+10,94,x+11,55],METAL[5])
		for d in [0,4]:
			path([x-9,83+d,x,91+d,x+9,83+d],METAL[6])
		path([x,62,x-7,74,x+7,74,x,62],METAL[6])
		path([x,83,x+7,70,x-7,70,x,83],METAL[6])
		_rivet(x,72,METAL)
		_rivet(x,51,METAL)
		for i in n(4,13):
			var at := x+n(-21,19)
			var y := 39-n(0,6)
			path([at,y,at+12,y-1,at+23,38],p[n(2,5)])
		if posmod((x+6)/115,3)!=2:
			box(x-3,24,7,15,p[2])
			box(x-3,29,7,2,METAL[6])
			_rivet(x,24,METAL)
		else:
			for j in range(-11,18,8):
				var y := n(28,33)
				box(x+j,y,6,39-y,p[4])
				box(x+j-1,y,8,1,p[6])
				for z in range(y+2,38,2):
					box(x+j,z,5,1,METAL[5])
	box(0,45,LENGTH,1,METAL[6])


func _basalt() -> void:
	magma_chamber()
	var x := -5
	while x<LENGTH:
		var w := n(8,21)
		var deep := n(14,45)+roundi(20*(1+cos(x*.063)))
		var bottom := 45+deep
		var tip := x+n(2,w-2)
		var y := n(32,38)
		shape([x,42,tip,y,x+w,42],p[2])
		stroke(x,42,tip,y,p[4])
		shape([x,42,x+w+1,42,x+w,bottom-9,tip,bottom,x,bottom-13],p[0])
		shape([x+1,45,tip,45,tip,bottom-3,x+1,bottom-15],p[n(1,2)])
		soot(x,tip,w,bottom)
		stroke(x+1,52,x+1,bottom-15,p[3])
		path([x+w-1,46,x+w-2,52,x+w-2,n(55,bottom-11)],p[n(3,5)])
		if n(0,2)==1:
			path([x,57,tip,62,tip-4,70,tip+1,79],p[5],2)
			path([x,57,tip,62,tip-4,70],p[7])
		x+=w
	paving()
	for j in range(0,LENGTH,52):
		var at := j+n(-8,13)
		var h := n(5,19)
		path([at-7,47,at+1,49,at,51+h,at+4,55+h],p[4],3)
		path([at-7,47,at+1,49,at,51+h],p[6],2)
		path([at-7,47,at,49,at,51+int(h*.4)],p[8])
	for j in range(0,LENGTH,12):
		box(j,48,9,3,p[3])
		box(j,48,7,1,p[5])
		if n(0,4)==1:
			px(j+6,48,p[7])


func _seabed() -> void:
	# Shell-inlaid blocks above the reservoir. A ribcage curving around
	# each pool repeats the silhouette of the fossil in the far vault.
	grotto()
	box(0,45,LENGTH,13,p[0])
	for x in range(-6,LENGTH+3,104):
		for d in 104:
			var wave := roundi(-sin(PI*d/104.)*9.)
			box(x+d,51,1,16+wave,p[1])
			box(x+d,65+wave,1,3,p[2])
		for side in [-1,1]:
			for j in range(5,42,8):
				var point: int = x+side*j
				var y := 62+int(j*.3)
				var rib := [point,y-12,point-6*side,y+3,point-2*side,y+n(21,27),point+13*side,y+37]
				path(rib,p[0],5)
				path(rib,p[3],3)
				path(rib,p[4])
			for i in n(1,8):
				var at: int = x+side*n(3,29)
				var h := n(3,13)
				path([at,38,at-side*3,38-h/2,at+side*3,38-h],p[3],2)
				px(at+side*3,38-h,p[6])
		shape([x-18,49,x+18,49,x+8,79,x,106,x-8,79],p[1])
		path([x-17,49,x-8,72,x,98,x+8,72,x+17,49],p[3],3)
		path([x-13,49,x,81,x+13,49],p[5])
		oval(x,58,9,13,p[2])
		oval(x,58,6,9,p[4])
		oval(x-1,58,3,6,p[6])
		box(x-2,54,3,2,p[8])
		for i in 4:
			oval(x,81+i*6,3-i/2,3,p[3])
		nautilus(x)
		for j in range(0,50,10):
			var point := x+35+j
			var h := n(6,19)
			box(point,58,2,h,p[4])
			box(point+1,58,1,h-2,p[6])
	paving()
	for x in range(-5,LENGTH,13):
		path([x,51,x+6,54,x+13,51],p[5],2)
		box(x+4,48,5,3,p[3])
		px(x+5,49,p[7])


func _clockwork(out: String) -> bool:
	var rows := 0
	for i in Train.TEETH.size():
		rows += Train.frames(i)/Train.COLUMNS
	img = Image.create(Train.COLUMNS*Train.CELL,rows*Train.CELL,false,Image.FORMAT_RGBA8)
	for i in Train.TEETH.size():
		for step in Train.frames(i):
			var center := Train.cell(i,step).get_center()
			var angle := Train.angle(i,step if i==0 else -step)
			_wheel(center,Train.TEETH[i],angle,PATINA if i==1 else COG_BRONZE)
	return img.save_png(out+"halls/clockwork.png")==OK


func _wheel(center: Vector2i, teeth: int, phase: float, metals: Array) -> void:
	var radius := 1.5*teeth
	for y in range(-33,34):
		for x in range(-33,34):
			var v := Vector2(x,y)
			var r := v.length()
			if r>radius+2.4:
				continue
			var a := v.angle()-phase
			var edge := r-radius
			var pitch := absf(wrapf(a*teeth,-PI,PI))
			var flank := pitch+edge*.22
			if edge>-2.5 and flank>1.47:
				continue
			# Every fifth tooth on the large wheel lines up with a spoke.
			var spoke := absf(sin(a*2.0))*.5*r
			if r>4.8 and edge<-6.6 and spoke>1.75:
				if teeth<15 or spoke>4. or edge<-9.:
					continue
			var key := 4 if y<0 else 3
			if edge>1.7 or (edge>-2.5 and flank>1.08):
				key = 6 if y<1 else 2
			elif edge>-2.5:
				key += 1
			elif edge<-5.5:
				key = 2 if spoke>1.0 else 4
			elif edge<-4.3:
				key = 5
			elif edge<-3.8:
				key = 1
			if absi(x-y)>radius*1.1 and key>2:
				key+=1
			if r<=5.:
				key = 1 if r>4. else 5 if r>2.8 else 2 if r>1.4 else 6
			px(center.x+x,center.y+y,metals[key])


func _meridian() -> void:
	for x in range(Train.FIRST,LENGTH,Train.PITCH):
		box(x-12,44,25,107,p[0])
		box(x-10,44,16,107,p[2])
		box(x-7,44,4,107,p[3])
		for y in [73,78,84,86,117,131]:
			box(x-14,y,28,5,p[1])
			box(x-14,y,26,2,p[4])
		# Bridge brackets stay in front of the gear train. Leave an
		# opening around the meshing teeth below the main shaft.
		for axle in Train.PIVOTS:
			var a: int = x+axle.x
			var h: int = axle.y
			var anchor := x if axle.x<64 else x+Train.PITCH
			var down := 14 if h>110 else -17
			stroke(anchor,h+down,a,h,p[0],4)
			stroke(anchor,h+down,a,h,p[3],2)
			stroke(anchor,h+down,a,h,p[5])
			oval(a,h,6,6,p[0])
			oval(a,h,5,5,p[3])
			_rivet(a,h,METAL)
		box(x-5,21,11,21,p[1])
		box(x-3,25,6,14,p[4])
		_rivet(x,23,METAL)
		for step in 12:
			var d := step*10
			var y := 29+roundi(7*sin(PI*float(step)/12))
			box(x+d,y,10,1,p[3])
			px(x+d,y,p[6])
	box(0,43,LENGTH,20,p[0])
	paving()
	for i in range(0,LENGTH,5):
		var major := posmod(i,50)==0
		var w := 2 if major else 1
		var h := 10 if major else 5 if posmod(i,10)==0 else 3
		box(i,49,w,h,p[5] if major else p[4])
		if major:
			box(i-1,49,w+2,2,p[7])
	box(0,59,LENGTH,1,p[4])
	box(0,60,LENGTH,1,p[3])


func _zenith() -> void:
	# At the summit the masonry thins to a thread of inlaid starlight.
	# Small metallic fragments below follow the pattern of the outer seal.
	outer_orbit()
	paving()
	box(0,45,LENGTH,4,p[1])
	box(0,48,LENGTH,1,METAL[6])
	for x in range(-3,LENGTH,128):
		for layer in 3:
			var width := 62-16*layer
			var level := 49+layer*4
			box(x-width,level,width*2,4,p[2])
			box(x-width,level,width*2,1,p[4])
			box(x-width+7,level+1,width*2-14,1,p[3])
		for side in [-1,1]:
			path([x-47*side,49,x-34*side,66,x-16*side,63,x,91],p[0],4)
			path([x-47*side,49,x-34*side,66,x-16*side,63,x,91],METAL[5])
			for i in range(1,4):
				var at: int = x+side*i*13
				var d := (4-i)*n(5,10)
				box(at,60,1,d,p[4])
				oval(at,60+d,2,3,p[5])
				px(at,60+d,p[8])
		shape([x-18,50,x,42,x+18,50,x,87],p[0])
		path([x,44,x-16,51,x,84,x+16,51,x,44],METAL[5])
		path([x,47,x-10,54,x,74,x+10,54,x,47],p[4])
		shape([x-6,55,x,48,x+6,55,x,70],p[6])
		shape([x-6,55,x,48,x,70],p[4])
		px(x,50,p[8])
		sunstone(x)
		var tail := n(96,123)
		box(x,86,1,tail-85,p[4])
		oval(x,tail,2,3,METAL[6])
		px(x,tail,METAL[8])
		shape([x+50,37,x+64,22,x+78,37,x+76,39,x+52,39],p[1])
		path([x+50,37,x+64,22,x+78,37],p[4])
		_rivet(x+64,32,METAL)
	for x in range(0,LENGTH,4):
		if n(0,8)==1:
			box(x,42,3,1,p[7])
