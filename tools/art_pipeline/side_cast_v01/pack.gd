extends SceneTree
## Offline Godot atlas import for side-view actors. Measurements refer to
## unmodified sheets in docs. All coordinates are in source pixels.
const SOURCE := "res://docs/art-production/side-cast-v01/source/"
const OUTPUT := "res://art/production/p1/side_cast_v01/"
const BODY := Vector2i(224, 160)
const GIANT := Vector2i(544, 352)
const GEAR := Vector2i(64, 64)

var people := Image.create_empty(8 * BODY.x, 9 * BODY.y, false, Image.FORMAT_RGBA8)
var giants := Image.create_empty(4 * GIANT.x, 5 * GIANT.y, false, Image.FORMAT_RGBA8)
var gear := Image.create_empty(4 * GEAR.x, 2 * GEAR.y, false, Image.FORMAT_RGBA8)
var source: Image
var ok := true

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	# Each row has cell boundaries, intended visible heights and horizontal
	# pivots. Different stances keep their own headroom above the same floor.
	_open("ranger")
	_row(0,0,360,[0,362,724,1086,1448],[114,113,114,113],[201,562,917,1289])
	_row(4,360,705,[0,362,724,1086,1448],[89,98,91,98],[191,552,914,1287],4)
	_row(8,705,1086,[0,362,724,1086,1448],[114,114,106,92],[210,561,900,1270])
	_open("archery")
	_row(12,0,336,[0,365,746,1120,1536],[118,127,126,126],[200,569,941,1327])
	_row(16,336,676,[0,365,746,1120,1536],[127,114,80,68],[182,564,943,1340])
	_row(20,676,1024,[0,350,705,1070,1536],[116,85,69,40],[202,536,902,1301])
	_open("pursuer")
	_row(24,0,406,[0,408,820,1254],[96,99,97],[221,632,1057])
	_row(27,406,809,[0,410,775,1254],[83,108,81],[222,609,1050])
	_row(30,809,1254,[0,405,806,1254],[91,109,45],[213,596,1047])
	_open("raider")
	_row(33,0,394,[0,418,805,1254],[92,96,89],[209,607,1048])
	_row(36,394,822,[0,418,811,1254],[89,126,91],[216,653,1031])
	_row(39,822,1254,[0,418,811,1254],[101,110,70],[209,627,1031])
	_open("caster")
	_row(42,0,410,[0,420,805,1254],[101,104,101],[204,620,1039])
	_row(45,410,822,[0,420,790,1254],[99,108,76],[219,603,1058])
	_row(48,822,1254,[0,420,790,1254],[101,103,51],[212,626,1040])
	_open("keepers")
	_row(51,0,354,[0,380,730,1080,1448],[96,96,96,96],[216,576,919,1272])
	_row(55,354,712,[0,380,730,1080,1448],[96,95,96,95],[191,551,901,1248])
	_row(59,712,1086,[0,364,717,1080,1448],[96,96,95,96],[201,563,901,1253])
	_open("watch")
	_row(63,0,496,[0,514,1003,1536],[96,93,96],[291,761,1231])
	_row(66,496,1024,[0,514,1003,1536],[96,96,96],[270,751,1231])
	_open("boss")
	_row(0,0,313,[0,512,1024,1536],[286,285,286],[297,772,1278],0,true)
	_row(3,313,662,[0,512,1024,1536],[310,243,275],[279,780,1285],0,true)
	_row(6,662,1024,[0,512,1024,1536],[286,281,285],[281,807,1275],0,true)
	_open("awakened")
	_row(9,0,329,[0,512,1024,1536],[285,278,284],[254,780,1289],0,true)
	_row(12,329,678,[0,512,1024,1536],[307,277,253],[265,807,1280],0,true)
	_row(15,678,1024,[0,512,1024,1536],[277,242,154],[254,783,1282],0,true)
	_open("concept")
	_row(69,0,449,[0,600,996,1536],[114,96,101],[306,814,1358])
	_row(18,449,1024,[0,742],[285],[393],0,true)
	_open("gear")
	for i in 8:
		var cell := Vector2i(i%4, i/4)
		var box := _trim(Rect2i(cell.x*443,cell.y*444,443,443))
		var k := 60.0 / maxi(box.size.x,box.size.y)
		var sprite := _scaled(box,k)
		gear.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),cell*GEAR+(GEAR-sprite.get_size())/2)
	if ok:
		_publish(people,"cast")
		_publish(giants,"colossus")
		_publish(gear,"gear")
	quit(0 if ok else 1)

func _open(id: String) -> void:
	source = Image.load_from_file(SOURCE+id+".png")
	assert(source != null and source.get_format()==Image.FORMAT_RGBA8)

func _row(first: int, top: int, end: int, edges: Array, heights: Array, pivots: Array, lift := 0, giant := false) -> void:
	var cell := GIANT if giant else BODY
	var columns := 4 if giant else 8
	var atlas := giants if giant else people
	for j in heights.size():
		var idx := first+j
		var r := _trim(Rect2i(edges[j],top,edges[j+1]-edges[j],end-top))
		var k := float(heights[j])/r.size.y
		var sprite := _scaled(r,k)
		var x := roundi((pivots[j]-r.position.x)*k)
		var at := Vector2i(cell.x/2-x,cell.y-8-sprite.get_height()-(lift if j%2==0 else 0))
		if not Rect2i(Vector2i.ZERO,cell).encloses(Rect2i(at,sprite.get_size())):
			push_error("Out of bounds %s at %s size %s" % [idx,at,sprite.get_size()])
			ok = false
			continue
		var origin := Vector2i(idx%columns,idx/columns)*cell
		atlas.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),origin+at)

func _trim(box: Rect2i) -> Rect2i:
	box = box.intersection(Rect2i(Vector2i.ZERO,source.get_size()))
	var lo := box.end
	var hi := box.position
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			if source.get_pixel(x,y).a > 0.5:
				lo = lo.min(Vector2i(x,y))
				hi = hi.max(Vector2i(x,y))
	assert(hi.x>lo.x and hi.y>lo.y)
	return Rect2i(lo,hi-lo+Vector2i.ONE)

func _scaled(rect: Rect2i, scale: float) -> Image:
	var frame := source.get_region(rect)
	var pixels := (Vector2(rect.size)*scale).round()
	frame.fix_alpha_edges()
	frame.resize(int(pixels.x),int(pixels.y),Image.INTERPOLATE_TRILINEAR)
	for y in frame.get_height():
		for x in frame.get_width():
			var c := frame.get_pixel(x,y)
			frame.set_pixel(x,y,Color(c,1) if c.a>=0.43 else Color(0,0,0,0))
	return frame

func _publish(image: Image, id: String) -> void:
	if image.save_png(OUTPUT+id+".png") != OK:
		push_error("Could not publish "+id)
		ok = false
	else:
		print("Packed ",id," ",image.get_size())
