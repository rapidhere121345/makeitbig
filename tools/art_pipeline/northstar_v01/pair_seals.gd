extends "miniature.gd"
## Marks for the two halves of the first split. The tiny versions use
## separate cuts. Shrinking the arrowheads obscures the Y on a bag cell.

const DARK := "060917"
const PEARL := "fffce7"
const FLAX := "ffe485"
const JADE := "23d7ac"
const GOLD := "ffb52b"
const MINT := "bdffe6"


func write(folder: String) -> bool:
	var atlas := Image.create(64, 46, false, Image.FORMAT_RGBA8)
	img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	_split()
	atlas.blit_rect(img, Rect2i(0,0,32,32), Vector2i.ZERO)
	img.fill(Color.TRANSPARENT)
	_prey()
	atlas.blit_rect(img, Rect2i(0,0,32,32), Vector2i(32,0))
	img = Image.create(14, 14, false, Image.FORMAT_RGBA8)
	_jewel()
	atlas.blit_rect(img, Rect2i(0,0,14,14), Vector2i(0,32))
	img.fill(Color.TRANSPARENT)
	_circlet()
	atlas.blit_rect(img, Rect2i(0,0,14,14), Vector2i(14,32))
	return atlas.save_png(folder+"pair_seals.png")==OK


func _split() -> void:
	# The cut reproduces the diamond found on gear carrying a rune.
	shape([16,0,31,15,16,31,0,15],DARK)
	shape([16,2,29,15,16,29,2,15],"195b79")
	shape([3,15,16,3,16,28],"139f81")
	shape([16,6,26,15,16,26,6,15],"11223b")
	path([2,15,16,2,29,15],"69fcbc")
	path([4,16,16,28,28,16],"24d693")
	path([9,15,16,9,22,15,16,22,9,15],"24537e")
	px(16,5,PEARL)
	stroke(14,17,14,28,DARK,4)
	stroke(15,16,15,27,BRONZE,3)
	stroke(15,17,15,29,FLAX)
	for k in 3:
		var y := 21+3*k
		path([12,y-1,15,y+2,19,y-1],DARK,2)
		path([12,y-1,15,y+2,19,y-1],GOLD)
		px(13,y,PEARL)
	# One shaft branches into two white arrowheads.
	for side in 2:
		for i in 4:
			stroke(14+i,18,5+i,7,DARK)
		stroke(15,18,6,7,"0f704e",2)
		path([15,17,13,14,7,8],MINT,2)
		stroke(15,17,6,7,PEARL)
		shape([1,1,13,4,9,7,7,12,5,13],DARK)
		shape([2,2,11,5,7,7,5,11],JADE)
		shape([2,2,11,5,6,6],PEARL)
		path([3,5,5,10,6,8],"159a7c")
		px(5,7,PEARL)
		path([7,11,10,8],GOLD)
		px(10,8,PEARL)
		img.flip_x()
	shape([16,14,20,18,16,22,12,18],DARK)
	shape([16,15,19,18,16,21,13,18],GOLD)
	shape([16,16,18,18,16,20,14,18],"09bc89")
	box(15,17,2,2,PEARL)


func _prey() -> void:
	oval(15,15,15,15,DARK)
	oval(15,15,13,13,"99411b")
	oval(15,14,13,12,GOLD)
	oval(15,14,11,10,DARK)
	oval(15,15,10,10,"402039")
	oval(15,15,8,8,"791e2d")
	path([2,14,3,10,8,5,11,4,15,3],FLAX)
	path([3,14,4,10,9,5,13,3],PEARL)
	path([5,19,6,22,10,25,15,26,20,25,25,20],GOLD)
	path([9,26,15,28,21,26],FLAX)
	# Two bars close on a single eye.
	for i in 2:
		shape([0,15,4,10,13,15,4,20],DARK)
		shape([1,15,4,12,12,15,4,18],GOLD)
		path([1,15,4,12,10,15],FLAX)
		path([3,16,5,17,10,15],BRONZE)
		px(4,14,PEARL)
		img.flip_x()
	shape([5,15,12,10,18,10,26,15,19,20,12,20],DARK)
	shape([7,15,13,11,18,11,24,15,19,19,13,19],"ed4121")
	oval(15,15,4,4,GOLD)
	oval(15,15,3,3,FLAX)
	shape([15,10,18,15,15,20,13,15],"4d131b")
	stroke(15,13,15,17,DARK)
	box(13,12,2,2,PEARL)
	px(18,17,PEARL)
	for i in 2:
		shape([15,0,20,4,15,10,10,4],DARK)
		shape([15,1,19,4,15,9,11,4],GOLD)
		shape([15,2,18,4,15,7,12,4],"ae3e18")
		path([12,4,15,1,17,2],FLAX)
		px(15,3,PEARL)
		img.flip_y()


func _jewel() -> void:
	shape([6,0,13,6,6,13,0,6],DARK)
	shape([6,1,11,6,6,11,1,6],JADE)
	shape([6,5,10,6,6,10,2,6],"0a6a70")
	path([3,5,5,7,8,4],DARK)
	path([4,4,5,5,7,3],PEARL)
	px(5,6,MINT)
	px(5,7,JADE)
	px(5,8,MINT)


func _circlet() -> void:
	oval(6,6,6,6,DARK)
	oval(6,6,5,5,GOLD)
	oval(6,6,3,3,DARK)
	path([2,6,3,3,6,2],PEARL)
	px(8,9,FLAX)
	box(5,5,2,2,"fb4525")
	px(5,5,FLAX)
