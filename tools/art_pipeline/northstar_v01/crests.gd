extends RefCounted
## Bone mask, bronze tusks and a focus stone. Each mark stays within
## the life bar's existing lane on a true 24-pixel square.
const INKS := {
	"i":"e9e4cf","j":"b99582","k":"7c5965","#":"080c1b","n":"24152b","r":"612337","o":"a4472c","h":"d08141",
	"y":"ffce69","w":"fff4ca","E":"fff948","e":"ff3a11","b":"532f4b",
	"g":"795064","s":"c78477","p":"a75c57","H":"e69579","c":"166a9b","t":"44e0fb","W":"ffffff",
}
const ART := [
	[
		"..............#",
		".......#.....#w#...#",
		".......##...#wk#..#j#",
		"......#ik###iir###jr#",
		"......#jwiiiijjrrkjn#",
		".....#jwwwwwwiijkkkrn#",
		"....#iwwwiijjiijjjjr#",
		"....#wijjkkjkijjrrn#",
		"...#iik###rkkkjjjrn#",
		"...#wi#Eernj#riikrkn#",
		"..#jwikrrji##njirkkrn#",
		".#iwijkwwjr##njirkkkrn",
		"#iwjiiwjjrn#n#njrnnrn#",
		"#jj#jiknrrnrikrnr#..#",
		".r#kijjriikn#iirn#",
		"..#wj#ijjn#k#jkr#",
		"..#i#wi#iknr#rn#",
		"..#j#j##kjn##n#",
		"...#..#rrn#..#",
		"......#n#",
		".......#",
	],
	[
		"......#..###..#",
		"....##y##wyw##y##",
		"...#ywhhyyryyhhwy#",
		"..#hoyhhyogoyhhyoh#",
		".#ho#n#onrnrno#n#oh#",
		".#oo#rnnon#nonnr#oo#",
		"..#orhyhrbgbrhyhro#",
		"#..nhnoeynrnyeonhn..#",
		"#w#n#rhrE#b#Erhr#n#w#",
		"#wy#nrnnogngonnrn#yw#",
		"#wy#bb#ogsssgo#bb#yw#",
		"#ywhn#gsHHpHHsg#nhwy#",
		".#hyyhsp##s##pshyyh#",
		".#nhwhpprrprrpphwhn#",
		"..#nooyhhhhhhhyoon#",
		"...##rronbbbnorr##",
		".....#oorrnrroo#",
		"......#nrrnrrn#",
		"........#####",
	],
	[
		"..........#",
		"......#..#w#..#",
		".....#y##yhy##y#",
		"....#yon#o#o#noy#",
		"...#yh#n#c#c#n#hy#",
		"..#yhr#nctwtn#nrhy#",
		"..#yon#ctwWwtc#noy#",
		"..#hrn#ctwWwtc#nrh#",
		"...#hr#nctwtcn#rh#",
		"...#yo#nrctcn#noy#",
		"....#yho#c#c#ohy#",
		"....#oryyhohyyro#",
		".....#nohyyhhon#",
		"......#rhhwyrn#",
		".....#hh#ywy#hh#",
		"....#yr##oho##ry#",
		"...#hn#.#hyr#.#nh#",
		"...##...#oh#...##",
		"........#yh#",
		"........#hr#",
		".........##",
	],
]


func write(out: String) -> bool:
	var atlas := Image.create(24*ART.size(),24,false,Image.FORMAT_RGBA8)
	for index in ART.size():
		var rows: Array = ART[index]
		var wide := 0
		for row: String in rows:
			wide = maxi(wide,row.length())
		if wide>22 or rows.size()>22:
			return false
		var left := index*24+(24-wide)/2
		var top := (24-rows.size())/2
		for y in rows.size():
			for x in rows[y].length():
				var key: String = rows[y][x]
				if key!=".":
					atlas.set_pixel(x+left,y+top,Color(INKS[key]))
	return atlas.save_png(out+"crests.png")==OK
