extends RefCounted
## Miniatures for the contract book. Match the bearing and stroke of the
## enamel fittings with a heavy dark outline and a two-pixel light source.
const CLOSED := [
	"....0000....",
	"...013320...",
	"..03100120..",
	"..030..020..",
	".0000000000.",
	".0136433340.",
	".0421002420.",
	".0421002420.",
	".0422021420.",
	".0224544520.",
	"..00000000..",
	"............",
]
const CLEARED := [
	"............",
	".........00.",
	"........0530",
	".......05310",
	"..00..05310.",
	".053005310..",
	"053355310...",
	"01335310....",
	".013310.....",
	"..0110......",
	"...00.......",
	"............",
]
const IRON := ["071223","182237","304360","a7c3ce","586d8c","d9e7ec","f1c879"]
const JADE := ["071223","16515d","287570","5eeeba","25a28b","e7ffd8"]


static func write(source: String, output: String) -> bool:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"repose.png"))!=OK:
		return false
	if image.get_size()!=Vector2i(1536,1024):
		return false
	image.resize(312,208,Image.INTERPOLATE_LANCZOS)
	if image.save_png(output+"repose.png")!=OK:
		return false
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"wildlings.png"))!=OK:
		return false
	if image.get_size()!=Vector2i(1254,1254):
		return false
	image.convert(Image.FORMAT_RGBA8)
	var totems := Image.create(408,408,false,Image.FORMAT_RGBA8)
	for i in 3:
		var card := image.get_region(Rect2i(15,[3,419,838][i],1224,408))
		card.resize(408,136,Image.INTERPOLATE_LANCZOS)
		totems.blit_rect(card,Rect2i(0,0,408,136),Vector2i(0,i*136))
	if totems.save_png(output+"wildlings.png")!=OK:
		return false
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"wildwood.png"))!=OK:
		return false
	if image.get_size()!=Vector2i(1672,941):
		return false
	image.resize(800,450,Image.INTERPOLATE_LANCZOS)
	if image.save_png(output+"wildwood.png")!=OK:
		return false
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"winter_meal.png"))!=OK:
		return false
	if image.get_size()!=Vector2i(1402,1122):
		return false
	image.resize(560,448,Image.INTERPOLATE_LANCZOS)
	if image.save_png(output+"winter_meal.png")!=OK:
		return false
	var plates := {"respite":220, "tallies":220, "blacksmith":264, "archery":192, "workcloth":160}
	for plate: String in plates:
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+plate+".png"))!=OK:
			return false
		if image.get_size()!=Vector2i(2172,724):
			return false
		var line: int = plates[plate]
		image.resize(line*3,line,Image.INTERPOLATE_LANCZOS)
		if image.save_png(output+plate+".png")!=OK:
			return false
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"gatewatch.png"))!=OK:
		return false
	if image.get_size()!=Vector2i(2158,729):
		return false
	image.resize(540,182,Image.INTERPOLATE_LANCZOS)
	if image.save_png(output+"gatewatch.png")!=OK:
		return false
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"wayfarer.png"))!=OK:
		return false
	if image.get_size()!=Vector2i(2172,724):
		return false
	image.resize(654,218,Image.INTERPOLATE_LANCZOS)
	if image.save_png(output+"wayfarer.png")!=OK:
		return false
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(output+"enamel.png"))!=OK:
		return false
	var sheet := Image.create(144,24,false,Image.FORMAT_RGBA8)
	for x in 12:
		for y in 12:
			for i in 2:
				var pixel: String = CLOSED[y][x] if i==0 else CLEARED[y][x]
				if pixel!=".":
					var palette := IRON if i==0 else JADE
					sheet.fill_rect(Rect2i(i*24+2*x,2*y,2,2),Color(palette[int(pixel)]))
	for i in 4:
		var n: int = [5,10,13,9][i]
		var icon := image.get_region(Rect2i(n%4*40,n/4*40,40,40))
		icon.resize(24,24,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(icon,Rect2i(0,0,24,24),Vector2i(48+i*24,0))
	return sheet.save_png(output+"orders.png")==OK
