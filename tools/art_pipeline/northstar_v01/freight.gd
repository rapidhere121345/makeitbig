extends "miniature.gd"
## The old road is a narrow ledge behind the town. Keep the draught
## horse and cart on separate axles so both follow its snowy incline.
const DARK := "091531"
const BACK := "14296a"
const WOOL := "3a5282"
const RIM := "8daedf"
const SUN := "e69a5b"
const WARM := "fff591"
const COAT := "773842"
const STEP := [[-3,0],[-1,0],[1,0],[3,0],[4,1],[3,2],[0,2],[-2,1]]
const CELL := Vector2i(24,22)


func write(folder: String) -> bool:
	var atlas := Image.create(192,66,false,Image.FORMAT_RGBA8)
	for i in 8:
		for j in 3:
			img = Image.create(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
			if j==0:
				_horse(i)
			else:
				_cart(i,j==1)
			atlas.blit_rect(img,Rect2i(Vector2i.ZERO,CELL),CELL*Vector2i(i,j))
	return atlas.save_png(folder+"freight.png")==OK


func _hoof(hip: int,i: int,front: bool,near: bool) -> void:
	var d: int = STEP[i][0]
	var lift: int = STEP[i][1]
	var hue := DARK if near else BACK
	var toe := hip+d
	var knee := hip+d/2+(-1 if front else 1)*lift
	stroke(hip,14,knee,16-lift/2,hue)
	stroke(knee,16-lift/2,toe,19-lift,hue)
	px(toe-1,19-lift,hue)
	if near:
		px(toe,18-lift,RIM)


func _horse(i: int) -> void:
	var y := -1 if i%4==0 else 0
	var tilt: int = [0,1,1,0,0,-1,-1,0][i]
	_hoof(8,(i+4)%8,true,false)
	_hoof(17,i,false,false)
	var tail: int = [0,0,1,1,2,2,1,1][i]
	path([18,10+y,20,11+y,21,15,23-tail,16+tail],BACK,2)
	path([17,11+y,20,12+y,21,15,22-tail,17+tail],DARK)
	shape([5,9+y,12,11+y,16,9+y,19,10+y,20,13+y,18,16,15,15,12,16,7,15,5,13],DARK)
	stroke(8,10+y,16,9+y,WOOL,2)
	path([13,9+y,17,9+y,18,10+y],RIM)
	shape([3,7+y+tilt,5,5+y+tilt,7,6+y+tilt,11,12+y,8,15+y,5,12+y],DARK)
	path([2,11+y+tilt,3,8+y+tilt,5,6+y+tilt,7,7+y+tilt,9,10+y],DARK,2)
	path([1,10+y+tilt,2,8+y+tilt,4,6+y+tilt,6,6+y+tilt,9,9+y],RIM)
	box(4,5+y+tilt,1,2,DARK)
	box(6,4+y+tilt,1,3,DARK)
	px(3,9+y+tilt,SUN)
	path([2,12+y+tilt,6,12+y,12,13+y,19,14+y,23,13+y],"6d473c")
	_hoof(7,i,true,true)
	_hoof(16,(i+4)%8,false,true)
	box(10,9+y,5,5,COAT)
	box(10,10+y,5,1,"bb6958")
	box(11,14+y,4,1,SUN)
	stroke(8,10+y,6,14+y,SUN)
	px(15,11+y,"d0c9c1")


func _cart(i: int,loaded: bool) -> void:
	var rock := 1 if i in [1,2] else 0
	stroke(0,12+rock,6,13,DARK,2)
	box(3,12,19,4,DARK)
	box(6,13,14,1,"a45a37")
	box(19,9,2,6,DARK)
	for x in [5,10,16,20]:
		px(x,13,SUN)
	# A driver in a red cap and a lantern on the front rail.
	box(6,6+rock,3,6,DARK)
	path([4,9+rock,6,7+rock,8,8+rock,8,10],COAT,2)
	box(6,4+rock,3,3,DARK)
	box(5,4+rock,4,1,"d76548")
	px(7,3+rock,COAT)
	px(6,5+rock,SUN)
	stroke(4,9+rock,0,8+rock,DARK)
	if loaded:
		box(10,7,10,5,DARK)
		box(11,7,8,4,"613346")
		box(12,6,5,2,RIM)
		box(14,7,2,5,BACK)
		box(10,9,10,1,"c87b51")
		px(19,7,RIM)
	else:
		box(11,11,9,1,WOOL)
	box(2,4,1,9,DARK)
	box(0,4,5,5,DARK)
	box(1,4,3,1,SUN)
	box(1,5,3,3,"ec712f")
	box(1,5,2,2,WARM)
	for x in [8,17]:
		for y in range(-3,4):
			for k in range(-3,4):
				if y*y+k*k<=11:
					px(x+k,16+y,DARK)
		var angle := i*PI/8.
		var r := Vector2.from_angle(angle)*2.
		for j in 4:
			var v := Vector2i(r.rotated(j*PI*.5).round())
			stroke(x,16,x+v.x,16+v.y,WOOL)
		px(x,16,SUN)
		px(x-3,15,RIM)
