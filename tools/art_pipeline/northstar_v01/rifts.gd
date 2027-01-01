extends RefCounted
## Straight uprights and lateral fragments share a ground pivot.
const Register := preload("actions.gd")
const CELL := Vector2i(72,72)
const HEIGHT := [56,28,51,62,36,54]
const PIVOT := [259,768,1274,259,767,1281]


static func write(source: String, output: String) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"rifts.png")) != OK or master.get_size()!=Vector2i(1536,1024):
		return false
	var atlas := Image.create(CELL.x*3,CELL.y*2,false,Image.FORMAT_RGBA8)
	for i in 6:
		var slice := Rect2i(i%3*512,i/3*512,512,512)
		if not Register.register(atlas,master,i,3,CELL,slice,HEIGHT[i],PIVOT[i],0,0.64):
			return false
	return atlas.save_png(output+"rifts.png")==OK


static func breaches(source: String, output: String) -> bool:
	var sheet := Image.new()
	if sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"breaches.png"))!=OK:
		return false
	if sheet.get_size()!=Vector2i(1536,1024):
		return false
	var cell := Vector2i(104,112)
	var atlas := Image.create(cell.x*3,cell.y*2,false,Image.FORMAT_RGBA8)
	var centers := [289,762,1240,287,755,1252]
	for i in 6:
		var area := Rect2i((i%3)*512,(i/3)*491,512,491 if i<3 else 533)
		if not Register.register(atlas,sheet,i,3,cell,area,96,centers[i],0,.68):
			return false
	return atlas.save_png(output+"breaches.png")==OK
