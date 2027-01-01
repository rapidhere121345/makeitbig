extends "hearth.gd"
## The field stops at the brass rule. Its margins resemble an engraved
## night map. Each vignette keeps the mountain and stars near its centre,
## so a thin strip at 16:10 and a whole scene at 32:9 use the same ink.
const WIDTH := 640
const HEIGHT := 360
const HORIZON := 104
const NARROW := 40
const COLD := "294661"
const DARK := "080f1c"
const RIM := "172d43"
const STAR := "977449"


func write(folder: String) -> bool:
	var atlas := Image.create(WIDTH,HEIGHT+2*HORIZON+NARROW,false,Image.FORMAT_RGB8)
	for i in 4:
		rng.seed = 84901 + i*971
		var side := i < 2
		var w := WIDTH/2 if side else WIDTH
		var h := HEIGHT if side else HORIZON
		var origin := Vector2i(i*w,0) if side else Vector2i(0,HEIGHT+(i-2)*h)
		img = Image.create(w,h,false,Image.FORMAT_RGB8)
		_sky(w,h,side)
		if side:
			_tower(i)
		elif i==2:
			_north()
		else:
			_road()
		_print(w,h)
		atlas.blit_rect(img,Rect2i(0,0,w,h),origin)
	img = Image.create(WIDTH, NARROW, false, Image.FORMAT_RGB8)
	_sky(WIDTH, NARROW, false)
	_seal()
	_print(WIDTH, NARROW)
	atlas.blit_rect(img, Rect2i(0, 0, WIDTH, NARROW), Vector2i(0, HEIGHT + 2 * HORIZON))
	return atlas.save_png(folder+"engraved_margins.png")==OK


func _sky(w: int, h: int, side: bool) -> void:
	img.fill(Color(DARK))
	var dusk := Color("142840")
	var black := Color("091224")
	for y in h:
		var v := float(y)/h
		var t := smoothstep(.0,.8 if side else .99,v)
		var level := floorf(t*12)/12
		img.fill_rect(Rect2i(0,y,w,1),black.lerp(dusk,level))
	for i in w*h/191:
		var x := n(0,w-1)
		var y := n(0,h-1)
		px(x,y,["253952","193455","38516d"][n(0,2)])
		if i%13==0:
			box(x-1,y,3,1,COLD)
			box(x,y-1,1,3,COLD)
			px(x,y,"678197")
	if side:
		for band in 2:
			for x in w:
				var y := sin(.018*x + 2*band)*22+152+band*37
				var tail := floori(y+.65)
				var color := Color("397781") if band==0 else Color("644f86")
				var length := n(50,87)
				for k in length:
					var reach := (1.-float(k)/length)*(.45+.2*sin(x*.3)+.17*cos(x*.22))
					var amount := floorf(reach*11)/44.
					img.set_pixel(x,tail-k,img.get_pixel(x,tail-k).lerp(color,amount))


func _tower(index: int) -> void:
	glow(160,185,150,140,"335598",.24)
	for k in 10:
		hill(k*37-15,n(160,214),n(45,79),"182e49","284968","162640")
	if index==0:
		hill(169,176,97,"152940","325176","0e1b32")
	else:
		hill(132,162,109,"132339","294668","0e1d30")
		hill(179,183,84,"192c41","385878","101f32")
	box(0,237,320,123,"112337")
	for k in 56:
		pine(k*6,255+n(-18,5),n(12,47),RIM,"25435a")
	for k in 42:
		pine(k*8,273+n(-8,11),n(18,62),"0e1d33","20384e")
	box(0,269,320,91,"0c1b30")
	for k in 16:
		var x := n(0,307)
		var y := n(256,300)
		box(x,y,10,9,"0a1528")
		path([x-1,y,x+4,y-5,x+10,y+1],"263b50")
		px(x+3,y+3,"ba7436")
		if k%2: px(x+6,y+3,"9b6938")
		glow(x+4,y+3,9,8,"cf742a",.17)
	var spire := 148 if index==0 else 172
	box(spire-4,237,9,39,"0a1726")
	shape([spire-6,239,spire,218,spire+6,239],"0a1726")
	path([spire-6,239,spire,217,spire,213],"31465a")
	box(spire-2,240,1,4,STAR)
	box(spire+1,240,1,4,STAR)
	_board_walk(spire)
	var fronts := [76,109,127,176,212,242] if index==0 else [81,125,153,192,219,250]
	for x in fronts:
		pine(x,376,n(68,140),"091322","1a2d43")
	if index==0:
		_chart([135,91,147,79,152,62,168,72,187,74,180,91,163,102,148,129])
		_chart([187,74,176,56])
	else:
		_chart([142,78,171,66,183,91,180,111,155,105,134,127])
		_chart([142,78,155,105])
	_star(160,35,6)


func _board_walk(x: int) -> void:
	var y := 254
	while y<345:
		var nx := 160+n(-23,23)
		path([x,y,nx,y+8,x+1,y+3],"182940")
		for t in 3:
			px(x+n(-5,5),y+n(-2,4),"815434")
		x = nx
		y += 8


func _chart(points: Array) -> void:
	path(points,"333b45")
	for i in range(0,points.size(),2):
		_star(points[i],points[i+1],n(1,3))


func _star(x: int, y: int, r: int) -> void:
	box(x-r,y,2*r+1,1,STAR)
	box(x,y-r,1,2*r+1,STAR)
	if r>=4:
		shape([x-r,y,x-1,y-1,x,y-r,x+1,y-1,x+r,y,x+1,y+1,x,y+r,x-1,y+1],"907854")
	px(x,y,"d4b37a")
	glow(x,y,r*4,r*4,"b88a4a",.23)


func _seal() -> void:
	# The full compass loses its points at 16:10. Engrave a smaller one with
	# a low arc on either side for shallow margins.
	_chart([20,24,61,15,95,18,136,23,169,16,198,21,254,20])
	_chart([386,20,455,16,497,22,536,16,552,19,579,22,615,17])
	for side in [-1,1]:
		stroke(320+10*side,20,320+51*side,20,"67543e")
		path([320+31*side,20,320+23*side,16,320+19*side,16],"564a3c")
		path([320+31*side,20,320+23*side,24,320+19*side,24],"564a3c")
	_star(320,20,6)


func _north() -> void:
	_chart([27,65,58,57,74,34,85,58,115,64,176,41,195,52,232,43])
	_chart([386,59,445,39,497,62,536,43,552,58,579,44,615,38])
	_chart([497,62,520,81])
	for r in [14,18,31]:
		for a in 200:
			var v: Vector2 = Vector2.RIGHT.rotated(TAU*a/200.)*r
			px(320+roundi(v.x),52+roundi(v.y),"393a3a" if r!=18 else "4b4a42")
	for x in [-1,1]:
		stroke(320+21*x,52,320+67*x,52,"5d5039")
		for y in [-1,1]:
			stroke(320+9*x,52+9*y,320+13*x,52+13*y,"866b41")
	_star(320,52,12)
	for x in 44:
		pine(n(0,640),117,n(17,36),"0c172b","1a2a42")


func _road() -> void:
	for peak in 24:
		hill(peak*30-12,n(33,59),n(19,54),"12253c","25405a","0b192b")
	box(0,70,640,34,"0d1d31")
	for j in 98:
		pine(j*7,92,n(12,39),"0b192c",RIM)
	for j in 64:
		pine(j*10,116,n(28,58),"08121f","172a3e")
	var way := [24,51,116,48,185,57,228,48,333,45,397,56,424,49,528,53,585,46,633,51]
	for i in range(0,way.size()-2,2):
		var a := Vector2(way[i],way[i+1])
		var b := Vector2(way[i+2],way[i+3])
		var count := roundi(a.distance_to(b)/4)
		for k in count:
			var p := a.lerp(b,float(k)/count)
			px(roundi(p.x),roundi(p.y),"6a553e")
		_star(roundi(a.x),roundi(a.y),2)
	_star(633,51,2)


func _print(w: int,h: int) -> void:
	for y in h:
		for x in w:
			var grain := n(-4,2) + ((x-y)%4 if x>y else (x+y)%4)
			var c := img.get_pixel(x,y)
			var vignette := smoothstep(0,w*.18,minf(x,w-x))
			c = c*(.65+.35*vignette)
			c += Color(1,1,1,0)*grain/255.
			img.set_pixel(x,y,c.clamp())
