extends RefCounted
## A brass lamp on a hook. Unlit iron, candlelight and the blue flame of a
## page already read. These are native pixel masters, one cell per state.

const LAMP := [
	"........0000........",
	".......052230.......",
	".......03..10.......",
	".......025330.......",
	"......00022000......",
	"......05443310......",
	".....0313cc3120.....",
	"...003214bb311200...",
	"..0343234554321210..",
	"..0121122222111110..",
	"..001330aaab033100..",
	"...0412abccba2120...",
	"...0312bbcccb2130...",
	"...0312bccdcb2130...",
	"...0312bccdcb2130...",
	"...0312bcdcdb2130...",
	"...0312bddddb2130...",
	"...0312cddddc2130...",
	"...0212bddddb2120...",
	"..00122abccba22100..",
	"..0543345555432320..",
	"..0111213433121110..",
	"...00022121121000...",
	"......00343000......",
	".......044320.......",
	"........0330........",
	"........0110........",
	".........00.........",
]
const COLORS := [
	["04091b","0f1930","243552","496282","68829f","889cb0","0d162b","162039","1e2c47","233759"],
	["100e19","421d1c","844023","ce7336","ffbf53","ffefa2","a84113","ed7318","ffb624","fff8b5"],
	["070d1b","142435","305064","467981","d79752","ffeca0","0b475c","227f84","5bd4bc","e3ffe0"],
]


static func write(output: String) -> bool:
	var sheet := Image.create(60,28,false,Image.FORMAT_RGBA8)
	for state in COLORS.size():
		for y in LAMP.size():
			var row: String = LAMP[y]
			if row.length()!=20:
				return false
			for x in 20:
				var key := "012345abcd".find(row[x])
				if key>=0:
					sheet.set_pixel(state*20+x,y,Color(COLORS[state][key]))
	return sheet.save_png(output+"lanterns.png")==OK
