extends RefCounted
## Keep every object at its delivered street resolution. The machinery
## aligns to the centre of the supply pipe, the other pieces to the paving.
const MARGINS_X := [0,418,836,1254]
const MARGINS_Y := [0,418,836,1254]
const HEIGHTS := [42,43,37,52,29,30,32,48,24]
const CELL := 160


static func write(source: String,out: String) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"deliveries.png")) != OK:
		return false
	if master.get_size()!=Vector2i(MARGINS_X[3],MARGINS_Y[3]):
		return false
	var atlas := Image.create(CELL*3,CELL*3,false,Image.FORMAT_RGBA8)
	for index in 9:
		var col := index%3
		var row := index/3
		var x: int = MARGINS_X[col]
		var y: int = MARGINS_Y[row]
		var region := Rect2i(x,y,MARGINS_X[col+1]-x,MARGINS_Y[row+1]-y)
		var cell := master.get_region(region)
		for j in cell.get_height():
			for i in cell.get_width():
				if cell.get_pixel(i,j).a<0.48:
					cell.set_pixel(i,j,Color.TRANSPARENT)
		var bounds := cell.get_used_rect()
		if mini(bounds.size.x,bounds.size.y)<92 or not Rect2i(Vector2i.ZERO,cell.get_size()).grow(-1).encloses(bounds):
			printerr("Cargo margin ",index,": ",bounds)
			return false
		var art := cell.get_region(bounds)
		art.fix_alpha_edges()
		var h: int = HEIGHTS[index]
		var w := roundi(h*float(art.get_width())/art.get_height())
		if w>CELL-4:
			return false
		art.resize(w,h,Image.INTERPOLATE_LANCZOS)
		var at := Vector2i(CELL*col+(CELL-w)/2,CELL*row+(CELL-h)/2)
		atlas.blit_rect(art,Rect2i(Vector2i.ZERO,art.get_size()),at)
	return atlas.save_png(out+"cargo.png")==OK
