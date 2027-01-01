extends RefCounted
## Every prop is seated on the lower centre of its cell, eight rows up.
## A square on the sheet becomes a pair of stage pixels in either dimension.
const Register := preload("actions.gd")
const CELL := Vector2i(80,80)
const HEIGHT := [50,45,41,41,35,68]
const PIVOT := [271,766,1280,260,766,1270]


static func write(source: String, output: String) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"omens.png")) != OK or master.get_size()!=Vector2i(1536,1024):
		return false
	var atlas := Image.create(CELL.x*3,CELL.y*2,false,Image.FORMAT_RGBA8)
	for i in 6:
		var slice := Rect2i(i%3*512,i/3*512,512,512)
		if not Register.register(atlas,master,i,3,CELL,slice,HEIGHT[i],PIVOT[i],0,0.58):
			return false
	return atlas.save_png(output+"omens.png")==OK
