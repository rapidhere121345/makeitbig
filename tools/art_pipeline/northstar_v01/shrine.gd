extends RefCounted
## A small, articulated offering above the road. The same two stones
## appear in the raised clasp and in the prompt beneath the Ranger.
const STONE := 15
const W := 69
const H := 31
const INK := {
	"o":"100f22","b":"1c2238","d":"422538","s":"654032","r":"965337",
	"t":"db8543","y":"ffcf68","h":"fff7b1","w":"fffff0",
	"i":"1e405a","e":"046073","f":"08a993","g":"27e7aa","a":"adffde",
	"p":"6d1c2a","c":"c33b15","k":"ff8422","x":"fff09a"
}
const HEART := [
	"...............",
	"...oooo.oooo...",
	"..ohahfooaaago.",
	".ohgggaogggffo.",
	"oygwaggaggggfeo",
	"orgagggagggfeeo",
	"osggggwwwggfeio",
	".odggggaggfeio.",
	"..osfggaggfeo..",
	"...osffgfeo....",
	"....oseeeio....",
	".....osiio.....",
	"......oro......",
	".......o.......",
	"...............",
]
const EMBER := [
	".......o.......",
	"......oho......",
	".....oyxyo.....",
	"....ohykxto....",
	"...oyxkykkto...",
	"..ohxkkwckkro..",
	".oyxkcxwxckcro.",
	"ohykcywwwyckcso",
	".otcccxwxccpro.",
	"..orppcyccpro..",
	"...osppcppro...",
	"....odpppro....",
	".....odpro.....",
	"......oro......",
	".......o......."
]
# Outboard edge first. Pins at the base give the silver quills five stops.
const WING := [
	"ooooo",
	".ohhyoooooo",
	"..otyyhhyyyooooo",
	"...osrrtttyhythyo",
	"....ooosrrrrrtyhyo",
	"....othyooooddothyo",
	".....orsohhttooioto",
	"......osrotyhyirioto",
	".......ooodrrttiroto",
	"........otiooodrsoyo",
	".........otyoobisoho",
	"..........osrriisoyo",
	"...........ooddboro",
	".............oorso",
	"..............ooo",
]
const HINGE := [
	"...o...",
	"..oho..",
	".oyhyo.",
	"..oto..",
	".orhro.",
	"oyyytro",
	".ootso.",
	"..oro.."
]
var _sheet: Image


func write(output: String) -> bool:
	_sheet = Image.create(5*W,3*H+STONE,false,Image.FORMAT_RGBA8)
	for mark in [0,1]:
		var stone: Array = HEART if mark==0 else EMBER
		for line in stone:
			if line.length()!=STONE:
				printerr("Uncut shrine stone ",line)
				return false
		_stamp(stone,Vector2i(mark*STONE,H*3))
	for row in 3:
		for frame in 5:
			_clasp(Vector2i(frame*W+W/2,row*H+H/2),row,frame)
	return _sheet.save_png(output+"offering.png")==OK


func _stamp(rows: Array, p: Vector2i) -> void:
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key!=".":
				_sheet.set_pixelv(p+Vector2i(x,y),Color(INK[key]))


func _clasp(p: Vector2i, row: int, frame: int) -> void:
	var span := 0 if row==0 else 9
	for side in [-1,1]:
		for y in WING.size():
			for x in WING[y].length():
				var key: String = WING[y][x]
				if key==".":
					continue
				var swing := roundi((19-x)*(frame-2)*0.18)
				var point := p + Vector2i(side*(span+25-x),y-7+swing)
				_sheet.set_pixelv(point,Color(INK[key]))
	for i in range(-span-5,span+6):
		for y in range(-4,6):
			_sheet.set_pixelv(p+Vector2i(i,y),Color(INK["b" if y>=-2 and y<=3 else "o"]))
	_stamp([".oyo.",".oro.","..o.."],p-Vector2i(2,6))
	_stamp(HINGE,p-Vector2i(3,13))
	_stamp(["oortroo",".orsro.","..oyo..","...o..."],p+Vector2i(-3,6))
	if span==0:
		_stamp(EMBER,p-Vector2i(7,7))
		return
	_stamp(HEART,p-Vector2i(16,7))
	_stamp(EMBER,p+Vector2i(2,-7))
	if row==2:
		_stamp(["..y..","..h..","yhwhy","..h..","..y.."],p-Vector2i(2,2))
	else:
		_stamp(["..y","..y",".t.",".t.","r..","r.."],p-Vector2i(1,3))
