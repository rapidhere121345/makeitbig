extends RefCounted
## Register the three moving pinions in independent cells. Pivot (16,140)
## is the center of the dark ball joint, including the two flipped poses.
const JOINTS := [393,638,886]
const ROWS := [0,484,782,1254]
const SCALES := [.312,.274,.232]
const CELL := Vector2i(384,252)
const PIVOT := Vector2i(16,140)


static func write(source: String, output: String) -> bool:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"seraph.png"))!=OK:
		return false
	if image.get_size()!=Vector2i(1254,1254) or not image.detect_alpha():
		return false
	var atlas := Image.create(CELL.x,CELL.y*3,false,Image.FORMAT_RGBA8)
	for i in 3:
		var piece := image.get_region(Rect2i(0,ROWS[i],1254,ROWS[i+1]-ROWS[i]))
		var joint := Vector2i(91,JOINTS[i]-ROWS[i])
		if piece.get_pixelv(joint).a<.85:
			return false
		for y in piece.get_height():
			for x in piece.get_width():
				var texel := piece.get_pixel(x,y)
				if texel.a<.72:
					piece.set_pixel(x,y,Color.TRANSPARENT)
				else:
					piece.set_pixel(x,y,Color(texel,1.))
		var box := piece.get_used_rect()
		var feather := piece.get_region(box)
		var size := Vector2i((Vector2(box.size)*SCALES[i]).round())
		var origin := PIVOT-Vector2i((Vector2(joint-box.position)*SCALES[i]).round())
		if not Rect2i(Vector2i(2,2),CELL-Vector2i(4,4)).encloses(Rect2i(origin,size)):
			printerr("Wing ",i," is outside its cell ",origin," ",size)
			return false
		feather.fix_alpha_edges()
		feather.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(feather,Rect2i(Vector2i.ZERO,size),origin+Vector2i(0,i*CELL.y))
	if atlas.save_png(output+"actions/wings.png")!=OK:
		return false
	var ring := Image.new()
	if ring.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"receptacle.png"))!=OK:
		return false
	if ring.get_size()!=Vector2i(2138,736) or not ring.detect_alpha():
		return false
	ring.fix_alpha_edges()
	ring.resize(224,77,Image.INTERPOLATE_LANCZOS)
	return ring.save_png(output+"actions/pedestal.png")==OK
