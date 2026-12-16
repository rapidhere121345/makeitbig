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
	"volley": [
		".......r....m..", "....m..yg...r..", ".r..g..wy..gy..",
		".gy..g.yw..yg..", "..wg.g.wy.gw...", "..yw..gwy.yg.m.",
		"...wg..wy.wg.r.", ".r.yg.ywy.g.y..", "..g.g.gwy..yg..",
		"..yg..ywy..gg..", ".yyg.gwwwg.gy..", "...g..ywy.gyyg.",
		"......gyg..g...", ".......y.......", "..............."],
	"frost": [
		".......t.......","......awa......",".....atwta.....",
		"...a..awa..a...",".taat..t..taat.",".atttatwtattta.",
		"...a.twwwt.a...", "sataatwwwtaatas","...a.twwwt.a...",
		".atttatwtattta.",".taat..t..taat.", "...a..awa..a...",
		".....atwta.....","......awa......",".......t......."],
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
