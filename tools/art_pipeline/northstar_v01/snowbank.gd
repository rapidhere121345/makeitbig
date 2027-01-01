extends "miniature.gd"
## Honed coping stones, snow-caught redcurrant and sprays of winter grass.
## The bottom 30 rows wrap on a horizontal join behind the market.

const SHALE := ["333c5b", "324364", "353c5b", "323759", "344162"]
const DRIFT := "8da7d6"
const FROST := "c5def6"
const UNDER := "496493"


func _berries(x: int, y: int) -> void:
	var stem := "1c1f39"
	for i in 9:
		var u := n(-26,26)
		var h := n(8,29)
		var mid := x + roundi(u * 0.3)
		var tip := x + u
		stroke(x, y, mid, y-h/2, stem, 2)
		stroke(mid, y-h/2, tip, y-h, stem, 2)
		stroke(mid, y-h/2, tip, y-h, "6d4e52")
		stroke(tip, y-h, tip+4, y-h-6, stem)
		for side in [-1,1]:
			var p: int = tip + side*4
			stroke(tip, y-h, p, y-h-2, "23435c", 2)
			stroke(tip, y-h, p, y-h-3, "518198")
			stroke(tip, y-h, p, y-h-4, DRIFT)
		if i%2 == 0:
			oval(tip,y-h,2,2, "392139")
			oval(tip,y-h-1,1,1,"b83642")
			px(tip,y-h-2,"ff996e")
			box(tip-1,y-h-4,3,2,FROST)


func _tuft(x: int, y: int, h: int) -> void:
	for i in 18:
		var u := n(-h,h)
		var rise := n(5,h)
		var end := x + u
		var mid := x + u/3
		stroke(x, y, mid, y-rise/2,"1e2950",2)
		stroke(mid,y-rise/2,end,y-rise,"293b68",2)
		stroke(mid,y-rise/2,end,y-rise,UNDER)
		if n(0,3) == 0:
			stroke(end,y-rise,end-u/3,y-rise+2,DRIFT,2)
			stroke(end,y-rise,end-u/4,y-rise+1,FROST)


func _mound(x: int, y: int, w: int, h: int) -> void:
	for i in range(-w,w+1):
		var pos := float(i)/w
		var lift := roundi(h*pow(1.0-absf(pos),0.65)+sin(i*0.43)*1.2)-1
		if lift < 1:
			continue
		box(x+i,y-lift,1,lift+2,"385182")
		box(x+i,y-lift,1,maxi(1,lift-2),UNDER)
		box(x+i,y-lift,1,ceili(lift*0.5),DRIFT)
		if i < w*0.6:
			box(x+i,y-lift,1,1,FROST)
	for j in 7:
		box(x+n(-w,w-3), y+n(-1,1),n(1,5),1,UNDER)


func _wall() -> void:
	box(0,100,256,28,INK)
	for row in 3:
		var x := -11 if row == 1 else 0
		var y := 100+row*9
		while x < W:
			var width := n(12,28)
			var base: String = SHALE[n(0,4)]
			box(x+1,y,width-2,9,base)
			box(x,y+1,width-1,7,base)
			box(x+width-3,y+1,2,6,"2b3150")
			box(x+1,y,width-4,1,"66709a")
			box(x+1,y+1,n(3,8),1,"515982")
			box(x+1,y+7,width-3,1,"222949")
			for i in 3:
				box(n(x+2,x+width-6),y+n(2,6),n(1,3),1,"252e50")
			x += width
	box(0,101,W,2,"202944")
	box(0,98,W,3, UNDER)
	for x in range(0,W,2):
		var top := 96 + roundi(0.75*cos(x*TAU/32)+sin(x*TAU/64))
		box(x,top-1,2,103-top,UNDER)
		box(x,top,2,3,DRIFT)
		box(x,top-1,2,2,FROST)
		if n(0,7)==1:
			box(x,top+2,2,n(2,5),DRIFT)
			box(x,top+2,1,2,FROST)
	for x in [72, 151, 204]:
		_mound(x,124,n(8,17),n(5,8))
	for j in 36:
		box(n(0,252),n(125,127),n(1,4),1,UNDER)


func write(dir: String) -> bool:
	begin(910)
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_berries(36,49)
	_tuft(100,48,24)
	_tuft(162,48,15)
	_mound(161,48,21,9)
	_mound(223,49,28,11)
	_mound(235,49,17,7)
	_wall()
	return img.get_region(Rect2i(0,0,W,127)).save_png(dir+"snowbank.png") == OK
