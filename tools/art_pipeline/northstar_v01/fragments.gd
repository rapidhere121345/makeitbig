extends RefCounted
## Each foreground stamp keeps its aspect ratio and sits on the cell baseline.
const EDGE := 192
const LOCKS := {
	"remnants": [0,400,799,1254],
	"spandrels": [0,410,822,1254],
	"tideworks": [0,380,797,1254],
	"oldroad": [0,415,810,1254],
}


static func write(src: String, out: String) -> bool:
	for id in LOCKS:
		var master := Image.new()
		if master.load_png_from_buffer(FileAccess.get_file_as_bytes(src+id+".png"))!=OK:
			return false
		if master.get_size()!=Vector2i(1254,1254):
			return false
		# The moving mills and boats sit one ridge farther back.
		var cell := EDGE/2 if id=="tideworks" else EDGE
		var sheet := Image.create(cell*3,cell*3,false,Image.FORMAT_RGBA8)
		for i in 9:
			var start: int = LOCKS[id][i/3]
			var height: int = LOCKS[id][i/3+1]-start
			var x0 := 458 if id=="spandrels" and i==7 else i%3*418
			var x1 := 458 if id=="spandrels" and i==6 else (i%3+1)*418
			if id=="oldroad":
				if i==3:
					height = 829-start
				if i==6:
					start = 829
					height = 1254-start
				if i in [5,8]:
					x0 = 811
				if i in [4,7]:
					x1 = 811
			var cut := master.get_region(Rect2i(x0,start,x1-x0,height))
			for y in cut.get_height():
				for x in cut.get_width():
					if cut.get_pixel(x,y).a<0.41:
						cut.set_pixel(x,y,Color.TRANSPARENT)
			var bounds := cut.get_used_rect()
			if mini(bounds.size.x,bounds.size.y)<90:
				return false
			var stamp := cut.get_region(bounds)
			stamp.fix_alpha_edges()
			var factor := float(cell-6)/maxi(bounds.size.x,bounds.size.y)
			var w := roundi(bounds.size.x*factor)
			var h := roundi(bounds.size.y*factor)
			stamp.resize(w,h,Image.INTERPOLATE_LANCZOS)
			for y in h:
				for x in w:
					var ink := stamp.get_pixel(x,y)
					stamp.set_pixel(x,y,Color(ink,1.0) if ink.a>=0.55 else Color.TRANSPARENT)
			var home := Vector2i((i%3)*cell+(cell-w)/2,(i/3+1)*cell-h-1)
			sheet.blit_rect(stamp,Rect2i(0,0,w,h),home)
		if sheet.save_png(out+"passes/"+id+".png")!=OK:
			return false
	return true
