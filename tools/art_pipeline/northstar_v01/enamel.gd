extends RefCounted
## Sixteen brass-and-enamel fittings, packed on a four by four grid.
## The master is retained. Normalize the longest silhouette axis in each cell.
const UNIT := 40
const PICTURE := 35
const DARK := Color("070f1f")


static func write(source: String, dir: String) -> bool:
	return atlas_file(source, dir, "enamel", Vector2i(1254,1254), 4, UNIT, PICTURE)


## Equal cells on transparent stock. Trim each silhouette independently
## so a ring gets as much area as a bow at menu scale.
static func atlas_file(source: String, dir: String, stem: String, dimensions: Vector2i,
		rows: int, pitch: int, extent: int, columns := 4, bounds: Array[int] = []) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+stem+".png")) != OK:
		return false
	if master.get_size() != dimensions:
		return false
	var atlas := Image.create(pitch*columns,pitch*rows,false,Image.FORMAT_RGBA8)
	var stride := dimensions.x / columns
	for i in columns*rows:
		var row := i/columns
		var col := i%columns
		var window := Rect2i(stride*col,stride*row,stride,stride)
		if bounds.size()==columns+1:
			window.position.x = bounds[col]
			window.size.x = bounds[col+1]-bounds[col]
		var icon := master.get_region(window)
		# Discard near-invisible glow outside the painted dark outline.
		for y in icon.get_height():
			for x in icon.get_width():
				if icon.get_pixel(x,y).a < 0.40:
					icon.set_pixel(x,y,Color.TRANSPARENT)
		var rect := icon.get_used_rect()
		if mini(rect.size.x, rect.size.y) < stride*0.35:
			return false
		var cut := icon.get_region(rect)
		var size := (Vector2(rect.size)*extent/float(maxi(rect.size.x,rect.size.y))).round()
		cut.fix_alpha_edges()
		cut.resize(int(size.x),int(size.y),Image.INTERPOLATE_LANCZOS)
		var start := Vector2i(col*pitch,row*pitch)+(Vector2i.ONE*pitch-Vector2i(size))/2
		for pass_index in 2:
			for y in cut.get_height():
				for x in cut.get_width():
					var p := start+Vector2i(x,y)
					var c := cut.get_pixel(x,y)
					if c.a < 0.41:
						continue
					if pass_index == 0:
						atlas.fill_rect(Rect2i(p-Vector2i.ONE,Vector2i(3,3)),DARK)
					else:
						atlas.set_pixelv(p,Color((c*1.08).clamp(),1))
	return atlas.save_png(dir+stem+".png") == OK
