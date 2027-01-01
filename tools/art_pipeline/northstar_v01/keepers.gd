extends RefCounted
## Trim each pose on independent source coordinates. The pivot is the
## midpoint of the planted feet, never the enclosing box of a moving weapon.
const CELL := Vector2i(480,360)
const GROUND := 332
const POSES := {
	"ironmarch":[.65, [292,788,1285,276,784,1293], [472,472,470,981,980,981],
		[0,523,1024,1536],[0,516,1024,1536]],
	"woodmarch":[.75, [282,778,1286,270,787,1292], [442,441,434,947,947,943],
		[0,523,1012,1536],[0,523,1012,1536]],
	"ironwarden":[.68, [301,794,1305,308,795,1296], [465,465,464,978,978,976],
		[0,504,1024,1536],[0,506,1024,1536]],
	"prismatic":[.75,[246,742,1243,245,746,1249],[450,448,448,936,935,924],
		[0,504,1000,1536],[0,539,980,1536]],
	"woodkeeper":[.75,[261,795,1310,325,804,1311],[440,442,444,921,922,911],
		[0,508,1024,1536],[0,540,1016,1536]],
	"tollkeeper":[.595,[257,769,1272,246,747,1265],[482,482,483,996,997,992],
		[0,517,990,1536],[0,459,1031,1536]],
}


static func write(source: String, output: String) -> bool:
	var here := DirAccess.open(output)
	if here==null or here.make_dir_recursive("actions")!=OK:
		return false
	for id in POSES:
		var pose: Array = POSES[id]
		var sheet := Image.new()
		if sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(source+id+".png"))!=OK:
			return false
		if sheet.get_size()!=Vector2i(1536,1024) or not sheet.detect_alpha():
			return false
		var atlas := Image.create(CELL.x*3,CELL.y*2,false,Image.FORMAT_RGBA8)
		for i in 6:
			var column := i%3
			var row := i/3
			var cuts: Array = pose[3+row]
			var area := Rect2i(cuts[column],row*512,cuts[column+1]-cuts[column],512)
			if id=="tollkeeper" and i==5:
				area.position.x -= 38
				area.size.x += 38
			var piece := sheet.get_region(area)
			# Below the returning bell an empty habit reaches into the
			# preceding column. Use the strip of clear pixels between them.
			if id=="tollkeeper" and i==4:
				piece.fill_rect(Rect2i(994-area.position.x,366,37,146),Color.TRANSPARENT)
			if id=="tollkeeper" and i==5:
				piece.fill_rect(Rect2i(0,0,38,366),Color.TRANSPARENT)
			# The warm air beyond the silhouette is animated by the game.
			for y in piece.get_height():
				for x in piece.get_width():
					var c := piece.get_pixel(x,y)
					# The tollkeeper's cutout retains a pale haze in the
					# gaps in the cloak. The lit bells are saturated lilac.
					var haze := c.s<.105 and c.v>.46 and c.v<.945
					if c.a<.71 or (id=="tollkeeper" and (c.a<.86 or haze)):
						piece.set_pixel(x,y,Color.TRANSPARENT)
					elif c.a<1.0:
						piece.set_pixel(x,y,Color(c,1.0))
			var box := piece.get_used_rect()
			if box.size.y<200 or box.size.x<235:
				return false
			var target := piece.get_region(box)
			var foot := Vector2i(pose[1][i],pose[2][i])-area.position-box.position
			var scale: float = pose[0]
			var size := Vector2i((Vector2(box.size)*scale).round())
			target.fix_alpha_edges()
			target.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
			var at := Vector2i(CELL.x/2,GROUND)-Vector2i((Vector2(foot)*scale).round())
			if at.x<2 or at.y<2 or at.x+size.x>CELL.x-2 or at.y+size.y>CELL.y-2:
				printerr(id," ",i," pivot out of bounds ",at," ",size)
				return false
			var start := Vector2i(column*CELL.x,row*CELL.y)
			atlas.blit_rect(target,Rect2i(Vector2i.ZERO,size),start+at)
		if atlas.save_png(output+"actions/"+id+".png")!=OK:
			return false
	return true
