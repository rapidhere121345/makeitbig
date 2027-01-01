extends "miniature.gd"
## Near silhouettes sit below the paving. Each 96-pixel row wraps on open
## ground, the river plants fall away into mist under the viaduct.
const LENGTH := 1536
const PALETTE := [
	["090e20","0e1932","132348","233660","345382","486c92"],
	["061125","0b2434","093248","144757","29626c","55817f"],
	["100c20","1a1132","271739","3b2754","513064","774da9"],
	["100e20","201328","361b30","472436","65333b","934745"],
	["100e20","201326","2d182d","4e202d","762833","a74234"],
]
var pal: Array


func _frond(x: int,y: int,w: int,h: int) -> void:
	var last := Vector2(x,y)
	var dir := signi(w)
	var tint := n(3,4)
	var count := n(7,12)
	for k in range(1,count+1):
		var u := float(k)/count
		var next := Vector2(roundi(x+w*u),roundi(y-h*u*(1.85-u)))
		stroke(last.x,last.y,next.x,next.y,pal[1],2)
		stroke(last.x,last.y,next.x,next.y,pal[2])
		var lift := 3+roundi((1.0-u)*7.0)
		var tip := next+Vector2(dir*2,-lift)
		var foot := next+Vector2(dir*lift,lift*0.5)
		stroke(next.x,next.y,tip.x,tip.y,pal[0],3)
		stroke(next.x,next.y,tip.x,tip.y,pal[2],2)
		stroke(next.x,next.y-2,tip.x,tip.y,pal[tint])
		stroke(next.x,next.y,foot.x,foot.y,pal[1],3)
		stroke(next.x+dir,next.y,foot.x,foot.y,pal[2])
		if k%4==1:
			box(tip.x,tip.y,3,1,pal[5])
		last = next


func _thorn(x: int,y: int,dir: int) -> void:
	var step := Vector2i(x,y)
	for k in 9:
		var end := step+Vector2i(dir*n(3,10),n(-10,-2))
		var w := 5-k/2
		stroke(step.x,step.y,end.x,end.y,pal[0],w)
		stroke(step.x,step.y,end.x,end.y,pal[2])
		if k%3==0:
			stroke(end.x,end.y,end.x-3*dir,end.y-8,pal[1],2)
			px(end.x-3*dir,end.y-8,pal[5])
		for i in 3:
			var a := end.x+dir*n(0,5)
			var b := end.y+n(-3,1)
			oval(a,b,4,2,pal[1])
			box(a-2,b-2,5,1,pal[n(3,5)])
			box(a,b-3,1,1,pal[3])
		step = end


func _rock(x: int,y: int,dir: int) -> void:
	for i in 8:
		var a := x+dir*n(-13,23)
		var w := n(6,14)
		var h := n(14,60)
		var b := y-h
		var tip := a+dir*n(-7,21)
		shape([a-w,y,tip-w,b+6,tip,b,tip+w,b+2,a+w,y],pal[0])
		shape([a-w,y,tip-w,b+6,tip,b,tip+3,b+7],pal[2])
		path([tip-w,b+6,tip,b,tip+w,b+2],pal[4])
		stroke(tip-1,b,tip+3,b+1,pal[5])
		stroke(tip-w,b+7,a-w,y,pal[3])


func _row(region: int) -> Image:
	img = Image.create(LENGTH,96,false,Image.FORMAT_RGBA8)
	pal = PALETTE[region]
	for x in LENGTH:
		var a := TAU*x/LENGTH
		var lift := 9+roundi(4*sin(a*11.0)+2*cos(a*24.0)+sin(a*53.0))
		box(x,96-lift,1,lift,pal[0])
		if n(0,4)==0:
			box(x,96-lift,1,2,pal[1])
	for x in [86,185,478,702,952,1144,1335,1445]:
		if region==2:
			_rock(x,n(96,114),1 if x%2 else -1)
		elif region>=3:
			for s in [-1,1]:
				_thorn(x,n(90,103),s)
		else:
			for k in 6:
				var dir := -1 if k%2 else 1
				_frond(x,96,dir*n(19,48),n(17,55) if x<=550 else n(12,39))
	for i in 97:
		var x := n(14,LENGTH-15)
		var y := n(83,98)
		for j in 9:
			var u := x+n(-13,13)
			var v := y-n(3,19)
			stroke(x,y,u,v,pal[0],2)
			if j%4:
				stroke(x,y,u,v,pal[1])
			if j%5==0:
				box(u,v,2,1,pal[3])
	return img


func write(out: String) -> bool:
	rng.seed = 76041
	var sheet := Image.create(LENGTH,480,false,Image.FORMAT_RGBA8)
	for i in 5:
		var row := _row(i)
		sheet.blit_rect(row,Rect2i(0,0,LENGTH,96),Vector2i(0,96*i))
	return sheet.save_png(out+"passes/verge.png")==OK
