extends RefCounted
## The bridge art uses a two-pixel grid. Pack ten end stops in the
## same order as the trial halls, with a single foot pivot at row 101.
const CELL := Vector2i(36,104)
const HEIGHT := 98
const SHEETS := [
	["wardposts",Vector2i(1536,1024),[0,384,768,1152,1536]],
	["watchtowers",Vector2i(1881,836),[0,350,646,944,1236,1537,1881]]
]


static func write(source: String, output: String) -> bool:
	var atlas := Image.create(CELL.x*10,CELL.y,false,Image.FORMAT_RGBA8)
	var index := 0
	for row in SHEETS:
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+row[0]+".png"))!=OK:
			return false
		if image.get_size()!=row[1] or not image.detect_alpha():
			return false
		var cuts: Array = row[2]
		for col in cuts.size()-1:
			var area := Rect2i(cuts[col],0,cuts[col+1]-cuts[col],row[1].y)
			var post := image.get_region(area)
			for y in post.get_height():
				for x in post.get_width():
					var c := post.get_pixel(x,y)
					if c.a<.58:
						post.set_pixel(x,y,Color.TRANSPARENT)
					elif c.a<1.0:
						post.set_pixel(x,y,Color(c,1))
			post = post.get_region(post.get_used_rect())
			var w := roundi(float(post.get_width())*HEIGHT/post.get_height())
			if post.get_height()<740 or w>32 or w<24:
				return false
			post.fix_alpha_edges()
			post.resize(w,HEIGHT,Image.INTERPOLATE_LANCZOS)
			# Preserve dark cuts in the metal. The hall adds changing light.
			for y in HEIGHT:
				for x in w:
					var p := post.get_pixel(x,y)
					if p.a<0.48:
						continue
					var q := Color(p,1)
					q.r = clampf((p.r-.20)*1.14+.20,0,1)
					q.g = clampf((p.g-.20)*1.14+.20,0,1)
					q.b = clampf((p.b-.20)*1.14+.20,0,1)
					atlas.set_pixel(index*CELL.x+(CELL.x-w)/2+x,3+y,q)
			index += 1
	return index==10 and atlas.save_png(output+"halls/endposts.png")==OK
