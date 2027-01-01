extends RefCounted
## The Spire's custodians have no planted feet. Each pose is registered
## at the core of the body. The outer silhouette can open asymmetrically.
const CELL := Vector2i(448,352)
const CUT := .74
# Size, six pivots, column cuts for each of the two strips.
const POSES := {
	"archivist":[.61, [228,731,1254,266,772,1245], [251,273,240,770,761,819],
		[0,460,1024,1536],[0,582,1010,1536]],
	"weaver":[0.565, [240,751,1253,243,735,1260], [250,250,250,760,760,760],
		[0,512,1024,1536],[0,512,1024,1536]],
	"embercoil":[0.58, [252,749,1260,328,749,1271], [255,273,252,784,754,812],
		[0,512,1024,1536],[0,536,996,1536]],
	"cantor":[0.65, [248,737,1244,264,754,1273], [263,259,249,763,780,786],
		[0,512,1024,1536],[0,512,1024,1536]],
	"horologist":[0.545, [259,802,1274,326,778,1318], [259,291,252,750,748,790],
		[0,478,1024,1536],[0,558,986,1536]],
	"infinite":[0.555, [248,758,1267,261,763,1282], [250,250,250,760,754,770],
		[0,512,1024,1536],[0,512,1024,1536]],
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
			if id=="horologist":
				area.position.y = row*508
				area.size.y = 508 if row==0 else 516
			# The outstretched pages and the recoiling wings interlock.
			if id=="archivist" and i==4:
				area.position.x-=34
				area.size.x+=34
			var piece := sheet.get_region(area)
			if id=="archivist" and i==3:
				piece.fill_rect(Rect2i(548,248,34,264),Color.TRANSPARENT)
			if id=="archivist" and i==4:
				piece.fill_rect(Rect2i(0,0,34,248),Color.TRANSPARENT)
			for y in piece.get_height():
				for x in piece.get_width():
					var pixel := piece.get_pixel(x,y)
					if pixel.a<CUT:
						piece.set_pixel(x,y,Color.TRANSPARENT)
					elif pixel.a<1.:
						piece.set_pixel(x,y,Color(pixel,1.0))
			var box := piece.get_used_rect()
			if box.size.y<128 or box.size.x<128:
				printerr(id," ",i," broken alpha ",box)
				return false
			var target := piece.get_region(box)
			var pivot := Vector2i(pose[1][i],pose[2][i])-area.position-box.position
			var scale: float = pose[0]
			var size := Vector2i((Vector2(box.size)*scale).round())
			target.fix_alpha_edges()
			target.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
			var at := CELL/2-Vector2i((Vector2(pivot)*scale).round())
			if at.x<2 or at.y<2 or at.x+size.x>CELL.x-2 or at.y+size.y>CELL.y-2:
				printerr(id," ",i," pivot out of bounds ",at," ",size)
				return false
			var start := Vector2i(column*CELL.x,row*CELL.y)
			atlas.blit_rect(target,Rect2i(Vector2i.ZERO,size),start+at)
		if atlas.save_png(output+"actions/"+id+".png")!=OK:
			return false
	return true
