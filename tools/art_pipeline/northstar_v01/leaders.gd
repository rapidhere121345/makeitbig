extends RefCounted
## Three upright cycles, casting / charge / swipe, idle / hit / fall,
## and three transitional poses. The ground line is eight pixels up.
const Register := preload("actions.gd")
const CELL := Vector2i(320,224)


static func bake(source: String, output: String, name: String, columns: Array, rows: Array,
		pivots: Array, heights: Array, lifts: Dictionary = {}, cutoff := 0.58,
		cell := CELL) -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(source+name+".png"))!=OK:
		printerr("Cannot open ",name)
		return false
	if master.get_size()!=Vector2i(columns[0].back(),rows.back()):
		printerr("Unexpected master size ",name,master.get_size())
		return false
	# Small hunters use four columns so the lighting pass can distinguish
	# these sprites from the twelve dash and dodge cels.
	var across := 4 if cell==Register.PLAYER else 3
	var sheet := Image.create(cell.x*across,cell.y*(12/across),false,Image.FORMAT_RGBA8)
	for i in 12:
		var xs: Array = columns[mini(columns.size()-1,i/3)]
		var clip := Rect2i(xs[i%3],rows[i/3],xs[1+i%3]-xs[i%3],rows[1+i/3]-rows[i/3])
		if not Register.register(sheet,master,i,across,cell,clip,heights[i],pivots[i],lifts.get(i,0),cutoff):
			printerr("Invalid pose ",i," for ",name)
			return false
	return sheet.save_png(output+"actions/"+name+".png")==OK


static func write(source: String, output: String) -> bool:
	if not _coats(source,output):
		return false
	if not bake(source,output,"briar",[[0,344,680,1086],[0,344,680,1086],[0,344,711,1086]],
			[0,357,717,1064,1448],[181,544,902,188,513,926,186,522,916,184,550,907],
			[135,134,129,113,148,109,133,143,64,151,113,108],{2:9},0.61):
		return false
	if not bake(source,output,"tusk",[[0,359,717,1086]],[0,344,712,1081,1448],
			[184,543,896,185,568,904,187,552,903,184,549,898],
			[128,126,116,125,168,123,139,153,91,129,124,116],{1:4,2:14,5:6},0.6):
		return false
	return bake(source,output,"prelate",[[0,354,691,1086]],[0,356,721,1075,1448],
		[166,539,894,173,522,899,169,512,918,166,532,892],
		[139,142,139,142,147,115,139,141,61,144,120,123])


# The younger hunters follow the same twelve beats at the ordinary body
# scale. In cel five, anchor below the hips rather than the outstretched arm.
static func _coats(source: String, output: String) -> bool:
	if not bake(source,output,"rime",[[0,371,695,1086],[0,371,669,1086],
			[0,358,693,1086],[0,347,716,1086]],[0,361,717,1062,1448],
			[189,541,906,202,521,911,191,509,912,207,540,916],
			[97,99,96,85,108,81,91,109,44,114,86,77],{2:4,5:3},0.62,Register.PLAYER):
		return false
	return bake(source,output,"rust",[[0,373,698,1086],[0,365,659,1086],
			[0,354,685,1086]],[0,353,708,1040,1448],
			[194,536,898,192,509,912,190,514,899,193,541,891],
			[96,99,95,82,109,76,88,108,42,115,87,80],{2:5,5:3},0.6,Register.PLAYER)
