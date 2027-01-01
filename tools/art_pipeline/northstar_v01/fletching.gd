extends RefCounted
## A nocked shaft with swept vanes. The table describes the upper wing
## fully spread. Each subsequent frame folds at the socket. The second
## row adds a gilt leading edge when at least thirty-two arrows travel together.
const WIDTH := 48
const AXIS := 16
const HEIGHT := 33
const JADE := {"o":"12304a","b":"15596a","d":"14938e","s":"18b5bb","j":"28f4bd",
	"l":"8affde","h":"e5fff8","a":"29cba6","y":"89ffda","w":"e5ffef"}
const GILT := {"a":"ec7e1b","y":"ffd85a","w":"ffffc4"}
const PLUMES := [
	".....oooo",
	"......olllloooo",
	".......obshhhlljloooo",
	"........oodjslllhhhjjsjoo",
	"..........ooooddddjjjlhlloo",
	"....oolloo.....ooobsjjsjhlloo",
	".....odjhllloooo....oodssjhllo",
	"......oobjllhhllllloooooosjlhlo",
	"........ooobsjdjjlhhhhjjdddjjhlo",
	"...........oooooobbdsjjllhdosjhlo",
	".........olljllloooooobbsjsoodjllo",
	"..........oobsjhhhhlljjjdddoosdjllo",
	"............oooooddjjdssoooolsddjlho",
	".............ojhjjjloooolhjshlbbdjlho",
	"..............ooooosshllsdbdhdjboodjlo",
]
const NOCK := [
	".oo",
	"..ohljo",
	"...oblljoo",
	".....odjhlloo",
	"..ooooobssjlloo",
	".ohlljhhlljjjjj",
]
const POINT := [
	"..oo",
	"..owo",
	"...oywoo",
	"....oaywooo",
	"ooo..odyjhywooo",
	"ohlooodajlhhhwyooo",
	".olywjlyjwyjlhllywo",
	"hhhhhwlljybajlhhhhhhh",
]

static func write(output: String) -> bool:
	var sheet := Image.create(WIDTH*4,HEIGHT*2,false,Image.FORMAT_RGBA8)
	for tier in 2:
		for frame in 4:
			var ox := frame*WIDTH
			var cy := tier*HEIGHT+AXIS
			var ink: Dictionary = JADE.merged(GILT,true) if tier else JADE
			for y in PLUMES.size():
				for x in PLUMES[y].length():
					var key: String = PLUMES[y][x]
					if key==".":
						continue
					if tier and (y<=4 or y==7):
						key = {"s":"a","j":"a","l":"y","h":"w"}.get(key,key)
					var folded := y+roundi((14.0-y)*frame*(38-x)/375.0)
					_put(sheet,ox+x,cy,AXIS-folded,ink[key],key=="o")
			for y in NOCK.size():
				for x in NOCK[y].length():
					var key: String = NOCK[y][x]
					if key!=".":
						_put(sheet,ox+x,cy,5-y,ink[key],key=="o")
			for x in range(9,34):
				for h in range(2,-1,-1):
					var key: String = ["h","o","b"][h]
					if h==2 and x>15: continue
					if h==1 and x in [13,14,21,25,26]: key="j"
					_put(sheet,ox+x,cy,h,ink[key],key=="o")
			for y in POINT.size():
				for x in POINT[y].length():
					var key: String = POINT[y][x]
					if key!=".":
						_put(sheet,ox+27+x,cy,7-y,ink[key],key=="o")
	return sheet.save_png(output+"fletching.png")==OK


static func _put(sheet: Image, x: int, y: int, height: int, code: String, dark: bool) -> void:
	var dye := Color(code)
	sheet.set_pixel(x,y-height,dye)
	if height>0:
		sheet.set_pixel(x,y+height,dye if dark else dye.darkened(.15))
