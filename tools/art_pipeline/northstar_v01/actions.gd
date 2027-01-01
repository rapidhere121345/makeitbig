extends RefCounted
## Frame registrations for the additional close and technique poses. All
## heights and pivots are authored, so a flaring cape never pulls the actor
## backwards and a raised bow never forces the standing figure to shrink.
const PLAYER := Vector2i(224,160)


static func write(source: String, output: String) -> bool:
	var here := DirAccess.open(output)
	if here==null or here.make_dir_recursive("actions")!=OK:
		return false
	if not _gait(source,output,"courier",Vector2i(1774,887),
			[0,441,880,1315,1774],442,[236,640,1085,1556,232,640,1083,1554],
			[112,109,115,101,111,110,115,100],{3:14,7:16}):
		return false
	if not _gait(source,output,"wander",Vector2i(1774,887),
			[0,445,890,1330,1774],442,[249,695,1145,1581,246,694,1141,1582],
			[113,112,115,114,113,112,115,114]):
		return false
	if not _gait(source,output,"lookout",Vector2i(1774,887),
			[0,445,890,1336,1774],444,[235,678,1122,1566,245,689,1133,1577],
			[114,115,114,114,114,114,114,114]):
		return false
	if not _six(source,output,"recoil",[
		[0,512,1024,1536],[512,979],
		[114,116,100,93,77,47],[276,761,1229,245,733,1216],
	],[0,512,1024]):
		return false
	if not _windstep(source,output):
		return false
	if not _fists(source,output) or not _stride(source,output) or not _counter(source,output):
		return false
	return _six(source,output,"snap",[
		[0,503,1012,1536],[503,1012], # second row keeps the same intervals
		[97,97,103,109,98,98],[262,770,1281,256,768,1279],
	],[0,512,1024]) and _six(source,output,"arts",[
		[0,501,1002,1536],[501,1002],
		[141,142,141,99,92,96],[306,793,1318,238,738,1262],
	],[0,558,1024])


static func _six(source: String, output: String, key: String, cells: Array, rows: Array) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+key+".png"))!=OK:
		return false
	if master.get_width()!=cells[0].back() or master.get_height()!=rows[2]:
		return false
	var atlas := Image.create(PLAYER.x*3,PLAYER.y*2,false,Image.FORMAT_RGBA8)
	for i in 6:
		var xs: Array = cells[0] if i<3 else [0,cells[1][0],cells[1][1],master.get_width()]
		var crop := Rect2i(xs[i%3],rows[i/3],xs[i%3+1]-xs[i%3],rows[i/3+1]-rows[i/3])
		if not register(atlas,master,i,3,PLAYER,crop,cells[2][i],cells[3][i]):
			printerr("Invalid frame %d from %s" % [i,key])
			return false
	return atlas.save_png(output+"actions/"+key+".png")==OK


static func register(atlas: Image, master: Image, i: int, columns: int, cell: Vector2i,
		slice: Rect2i, height: int, pivot: int, lift := 0, coverage := 0.45) -> bool:
	var raw := master.get_region(slice)
	for y in raw.get_height():
		for x in raw.get_width():
			if raw.get_pixel(x,y).a<coverage:
				raw.set_pixel(x,y,Color(0,0,0,0))
	var bounds := raw.get_used_rect()
	if mini(bounds.size.x,bounds.size.y)<42:
		return false
	var scale := height/float(bounds.size.y)
	var sprite := raw.get_region(bounds)
	sprite.fix_alpha_edges()
	sprite.resize(roundi(bounds.size.x*scale),height,Image.INTERPOLATE_TRILINEAR)
	for y in sprite.get_height():
		for x in sprite.get_width():
			var color := sprite.get_pixel(x,y)
			sprite.set_pixel(x,y,Color(color,1.0) if color.a>=0.43 else Color(0,0,0,0))
	var anchor := roundi((pivot-slice.position.x-bounds.position.x)*scale)
	var start := Vector2i(cell.x/2-anchor,cell.y-8-height-lift)
	if not Rect2i(Vector2i.ZERO,cell).encloses(Rect2i(start,sprite.get_size())):
		printerr("Frame exceeds its safe cell ",i," ", start," ",sprite.get_size())
		return false
	var origin := Vector2i(i%columns,i/columns)*cell
	atlas.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),origin+start)
	return true


static func _stride(source: String, output: String) -> bool:
	var atlas := Image.create(PLAYER.x*4,PLAYER.y*2,false,Image.FORMAT_RGBA8)
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"stride.png"))!=OK:
		return false
	if master.get_size()!=Vector2i(1774,887):
		return false
	var cuts := [0,447,890,1330,1774]
	var pivots := [221,663,1109,1551,218,664,1110,1553]
	var heights := [110,121,118,121,110,121,118,121]
	var rise := [12,0,0,1,12,0,0,1]
	for i in 8:
		var cell := Rect2i(cuts[i%4],(i/4)*448,cuts[i%4+1]-cuts[i%4],438)
		if not register(atlas,master,i,4,PLAYER,cell,heights[i],pivots[i],rise[i]):
			return false
	return atlas.save_png(output+"actions/stride.png")==OK

static func _fists(source: String,output: String) -> bool:
	var cell := Vector2i(544,352)
	var sheet := Image.create(3*cell.x,2*cell.y,false,Image.FORMAT_RGBA8)
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"fists.png"))!=OK:
		return false
	if master.get_size()!=Vector2i(1536,1024):
		return false
	var cuts := [0,475,947,1536]
	var pivots := [240,712,1303,242,712,1304]
	var heights := [269,252,258,271,252,259]
	for i in 6:
		var slice := Rect2i(cuts[i%3],i/3*502,cuts[i%3+1]-cuts[i%3],502)
		if not register(sheet,master,i,3,cell,slice,heights[i],pivots[i]):
			return false
	return sheet.save_png(output+"actions/fists.png")==OK


static func _counter(source: String,output: String) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"counter.png"))!=OK:
		return false
	if master.get_size()!=Vector2i(1254,1254):
		return false
	var atlas := Image.create(PLAYER.x*3,PLAYER.y*3,false,Image.FORMAT_RGBA8)
	var pivots := [213,641,1052,221,634,1057,212,642,1079]
	var heights := [117,87,73,97,95,82,101,78,59]
	for i in 9:
		var cell := Rect2i(i%3*418,i/3*418,418,418)
		if not register(atlas,master,i,3,PLAYER,cell,heights[i],pivots[i],0,0.70):
			return false
	return atlas.save_png(output+"actions/counter.png")==OK


static func _windstep(source: String,output: String) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"windstep.png"))!=OK:
		return false
	if master.get_size()!=Vector2i(1254,1254):
		return false
	var sheet := Image.create(3*PLAYER.x,4*PLAYER.y,false,Image.FORMAT_RGBA8)
	var xs := [0,439,816,1254]
	var ys := [0,309,617,932,1254]
	var pivots := [210,629,1047,214,635,1026,215,620,1042,211,645,1029]
	var heights := [83,82,75,77,81,92,87,98,82,69,92,90]
	var air := {8:18,9:22}
	for i in 12:
		var clip := Rect2i(xs[i%3],ys[i/3],xs[i%3+1]-xs[i%3],ys[i/3+1]-ys[i/3])
		if not register(sheet,master,i,3,PLAYER,clip,heights[i],pivots[i],air.get(i,0),0.60):
			return false
	return sheet.save_png(output+"actions/windstep.png")==OK


static func _gait(source: String, output: String, name: String, size: Vector2i, xs: Array,
		top: int, pivots: Array, heights: Array, lifts := {}) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+name+".png"))!=OK:
		return false
	if master.get_size()!=size:
		return false
	var sheet := Image.create(4*PLAYER.x,2*PLAYER.y,false,Image.FORMAT_RGBA8)
	for i in 8:
		var row: int = 0 if i<4 else top
		var box := Rect2i(xs[i%4],row,xs[i%4+1]-xs[i%4],top if i<4 else size.y-top)
		if not register(sheet,master,i,4,PLAYER,box,heights[i],pivots[i],lifts.get(i,0),0.64):
			return false
	return sheet.save_png(output+"actions/"+name+".png")==OK
