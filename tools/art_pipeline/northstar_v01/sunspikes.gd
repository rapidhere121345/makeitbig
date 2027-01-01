extends RefCounted
## One snapped base and three different silhouettes. Keep the interiors
## opaque so the world cannot show through the magma as a pillar rises.
const Frames := preload("actions.gd")
const CELL := Vector2i(64,104)


static func write(source: String, output: String) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"sunspikes.png"))!=OK:
		return false
	if master.get_size()!=Vector2i(1536,1024):
		return false
	var atlas := Image.create(CELL.x*3,CELL.y,false,Image.FORMAT_RGBA8)
	for i in 3:
		var pivot: int = [253,749,1259][i]
		var source_rect := Rect2i(512*i,0,512,1024)
		if not Frames.register(atlas,master,i,3,CELL,source_rect,92,pivot,0,0.70):
			return false
	return atlas.save_png(output+"sunspikes.png")==OK
