extends RefCounted
## Original street and utility glyphs. One character per pixel. The outside
## stroke is generated once so every silhouette reads against snow and roofs.
const PALETTE := {
	"w": Color("fffbe2"), "y": Color("ffe4a0"), "g": Color("eaaa50"),
	"b": Color("a15c2e"), "k": Color("48293a"), "d": Color("15253d"),
	"t": Color("83fff1"), "a": Color("26bcbe"), "s": Color("11647d"),
	"r": Color("e44544"), "m": Color("91203b"), "l": Color("b9cada"),
}
const PIXELS := {
	"gate": [
		"y.y.y.....y.y.y","gtgtg.....gtgtg","bbgbyyyyyyybgbb",
		"yygwwwwwwwwwgyy","ggbygggggggybgg","bgggb.....bgggb",
		"ggbg...y...gbgg","bygg....y..ggyb","gbgg.yyyyy.ggbg",
		"ggbg....y..gbgg","bygg...y...ggyb","ggbg.......gbgg",
		"yyyg.......gyyy","gbgg.......ggbg","bbgb.......bgbb"],
	"cache": [
		"..gyyyyyyyyyg..",
		".gybbgrrrgbbyg.",
		"gybbrgrrrgrrbgg",
		"ygmmrgmmmgrrmgb",
		"gyyygywwwygyyyg",
		"bbbbgytttygbbbb",
		"ygmmbgtatgbmmgb",
		"ygrrbbygybbrrgb",
		"ggbbrbgggbrbbgb",
		"gyyyyygggyyyyyb",
		"gbbbbbbbbbbbbbb",
		".bb.........bb."],
	"talents": [
		".......w.......",
		"......ywy......",
		".....ywtag.....",
		"..g...gag...g..",
		".gy....g....yg.",
		"yg...g.y.g...gy",
		".yg..gywyg..gy.",
		"..yg.gtatg.gy..",
		"...bg.aya.gb...",
		"..gyb.gyg.byg..",
		".ytagb.y.bgaty.",
		"..ag..gyg..ga..",
		"....bg.y.gb....",
		"......gyg......",
		".......g......."],
	"journal": [
		".yyyyy...yyyyy.",
		"ywwwwwygywwwwwg",
		"ywwyywwgywwyyyb",
		"ywgggywbywggryb",
		"ywyyywwbywyyrgb",
		"ywgggywbywggrgb",
		"ywwyywwbywyyrgb",
		"ywggyywbywggrgb",
		"ywwwwwybywyyrgb",
		"gbgggyybyyygrgb",
		"gssssaagbsssrab",
		"gyggggygygggrgb",
		".....bgyg..rm.."],
	"news": [
		"......ggg......",
		"......ydg......",
		".....ywygg.....",
		"....ywyyggb....",
		"...ywygggggb...",
		"...ywgaggggb...",
		"...ywgagggbb...",
		"...ywgggggbb...",
		"..gyygggggbbg..",
		"..ybbbbbbbbbg..",
		".ywwyyyyyyyggb.",
		".ggggggggggbbb.",
		"......gyb......",
		"......bgb......"],
	"settings": [
		"......yyg......",
		"..yg..ygg..yg..",
		".ywygyyyyygyyg.",
		".gyyyggggggygg.",
		"..yygbbbbbggg..",
		"..ygb.dtd.bbg..",
		"yyyg.dwtat.bggg",
		"yyyg.twaas.bggg",
		"gggg.datss.bbgb",
		"..ggb.dsd.bbg..",
		"..gggbbbbbggb..",
		".ygygggggggggb.",
		".gygbgggggbggb.",
		"..gb..ggb..bb..",
		"......ggb......"],
	"talk": [
		"..yyyyyyyyy..",
		".ywwwwwwwwwg.",
		"ywwwwwwwwwwwg",
		"ywwwwwwwwwwwg",
		"ywdwwddwwdwwg",
		"ywdwwddwwdwwg",
		"ywwwwwwwwwwwg",
		".yyyyyyyyyyb.",
		"..gggyygggb..",
		"....yg.......",
		"...g........."],
	"contract": [
		"...gyyyyyyyygg.",
		"..ywwwwwwwwwgyg",
		"..gwyyyyyywybgb",
		"..gybbbbgyyyb..",
		"..ywwwwwwwwgb..",
		"..gybbbbbgygb..",
		"..ywwwwwwwygb..",
		".gybbbbyyyrrm..",
		".gywwwyyyrwrrm.",
		".gywyyyyyrgrrm.",
		"yyyyyyyyggmrm..",
		"ywggggyyb.r.m..",
		"gbyyyyggb.m.m..",
		".bggggbb......."],
	"loadout": [
		".....gyyyg.....",
		"....gyb.bgg....",
		"..ggyyyyyyygg..",
		".gyawttttttasg.",
		".yattsaaaasasg.",
		".gaaaaasssssb..",
		".bygattyasgygb.",
		"gaagygywygygssb",
		"gtsabgwatgbatab",
		"gaaabggagbbaaab",
		"bsssgasggassssb",
		"gabbgyyyyygbbag",
		"bgagbaaaaabgagb",
		".bgggggggggggb."],
	"forge": [
		"......yw.......",
		".....ywyg......",
		"....ywylsg.....",
		"...ywyasygb....",
		"..ywyassyggb...",
		".ywyassyggb....",
		"ywyassyggb.....",
		"gyassyggbyb....",
		".gssygg.bgyb...",
		"..gygg...bggb..",
		"...gb.....bygg.",
		"...........byyg",
		"............gyb",
		".............b."],
	"training": [
		".....ygggg.....",
		"...ywwwwwyyg...",
		"..ywwrrrrryyg..",
		".ywwrrrrrrryyg.",
		".ywrrwwwwwrryg.",
		"gwrrwwyyywwrryb",
		"gwrwwyrrrywwryb",
		"gwrwwyrmrywwryb",
		"gyrwwyrrrywwryb",
		"gyrrwwyyywwrryb",
		".gyrrwwwwwrryb.",
		".gyyrrrrrrrygb.",
		"..gyyrrrrrygb..",
		"...bgyyyyygb...",
		".....bbbbb....."],
	"proxy": [
		".......w.......",
		"......wtg......",
		".....wttag.....",
		"....wtaatag....",
		"...wtatttasg...",
		"..gtttwwwtatg..",
		".gyygwtatwgyyg.",
		"..gatwatatssg..",
		"..ggataaasggb..",
		"...gatsaasgb...",
		"....gasaasg....",
		".....gsssg.....",
		"......gsg......",
		".......g......."],
	"left": [
		"......g", ".....yg", "....ygg", "...yyg.", "..yygb.", ".yygb..", "ywyb...",
		"wybg...", "gyyg...", ".gygg..", "..gygg.", "...gygb", "....ggb", ".....gb", "......b"],
	"report": [
		"..........yyg", "..........ywg", ".....yyg..ywg", ".....ywg..yyg",
		".....ywg..yyg", "ttt..yyg..ygb", "tta..yyg..ygb", "taa..ygb..ggb",
		"aas..ggb..ggb", "ass..ggb..ggb", "sss..bbb..bbb", ".............", "yyyyyywyyyygg"],
	"pause": [
		"wyyg...wyyg", "wygg...wygg", "wygg...wygg", "wygg...wygg", "yygg...yygg",
		"yygb...yygb", "yygb...yygb", "yygb...yygb", "yygb...yygb", "yggb...yggb",
		"yggb...yggb", "gggb...gggb", "ggbb...ggbb"],
}
static var _textures := {}


static func texture(symbol: String) -> Texture2D:
	if _textures.has(symbol):
		return _textures[symbol]
	if symbol in ["volley","frost"]:
		_textures[symbol] = _technique(symbol == "frost")
		return _textures[symbol]
	var rows: Array = PIXELS["left" if symbol == "right" else symbol]
	var width := len(rows[0])
	var image := Image.create_empty(width + 2, rows.size() + 2, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in width:
			if rows[y][x] != ".":
				image.fill_rect(Rect2i(x, y, 3, 3), Color("071022"))
	for y in rows.size():
		for x in width:
			var color: String = rows[y][x]
			if color != ".":
				image.set_pixel(x + 1, y + 1, PALETTE[color])
	if symbol == "right":
		image.flip_x()
	_textures[symbol] = ImageTexture.create_from_image(image)
	return _textures[symbol]

# Native-size enamel art for the two Ranger techniques. The cut faces and
# colored wake stay inside the same 58 px disc as the illustrated skills.
static func _technique(frost: bool) -> Texture2D:
	var image := Image.create(58,58,false,Image.FORMAT_RGBA8)
	for y in 58:
		for x in 58:
			var p := Vector2(x-28.5,y-28.5)
			var r := p.length()
			if r > 26.0:
				continue
			var shade := Color("071628") if frost else Color("1e0d1b")
			var glow := Color("138bbd") if frost else Color("c34316")
			var chip := floorf((sin(x*3+y)*0.04 + 1-r/27.0)*8.0)/8.0
			var col := shade.lerp(glow,clampf(chip,0,1))
			if frost:
				var angle := fposmod(p.angle()+PI/6,PI/3)-PI/6
				var u := cos(angle)*r
				var v := sin(angle)*r
				var ray := absf(v)
				if absf(r-19.5)<0.7:
					col = Color("46d9ff")
				if ray < (23-u)*0.25 or (absf(u-10-ray*0.85)<1.3 and ray<6):
					col = Color("89fff3") if v>0 else Color("299edf")
				if (ray<0.79 and u < 22) or r < 4:
					col = Color("f4ffff")
			else:
				for i in [-1,0,1]:
					var u: float = p.y + absf(i)*6
					var v: float = p.x + p.y*0.39 - i*11
					var edge := absf(v)
					if edge < 4 and u < 15:
						col = col.lerp(glow,0.55)
					if u < 21 and (edge < 1.3 or (u>9 and edge<(21-u)*0.42)):
						col = Color("ffae34") if v>0 else Color("fff5ad")
					if edge < 0.68 and u < 16:
						col = Color("ffffff")
			if (x*73+y*31)%113 == 0:
				col = Color("ffffdf")
			image.set_pixel(x,y,col)
	return ImageTexture.create_from_image(image)
