extends RefCounted
## Horizontal tips are the last opaque pixel on row 6. The centre of
## rotation is the tip, so the nock always trails the true flight tangent.
const DYES := [
	["543643","a15d2a","e9993d","ffda79","fff6d6"],
	["844124","c86325","ffb13e","ffe989","ffffff"],
	["114759","12787d","24e3be","a1ffde","f5ffff"],
	["69223e","a9303a","f35039","ffc34e","fff1b9"],
	["641c42","c63142","ff7452","ffb15b","ffffcf"],
	["105063","0d967e","3eddb6","88ffde","fcffdd"],
]
const SHAFT := [
	"",
	"",
	"..oo.....................o",
	".o43oo...................o4oo",
	"..o443oo.............o.o.o534oo",
	"...o2333ooooooooooooo344435555oo",
	".o453554545444444444343444445555",
	"...o2322ooooooooooooo232225343oo",
	"..o233oo.............o.o.o322oo",
	".o32oo...................o2oo",
	"..oo.....................o",
]
const SEED := [
	"",
	".....................oo",
	".....................o34oo",
	".............o.....oo.3454oo",
	".......oo....23oo.o32o344534o",
	"..ooo....12323333443344555543o",
	"....12223344555554555555555554o",
	"........112223332223345555432o",
	"..........22o....o.123423433o",
	"...................o.o3321oo",
	".....................o32oo",
	".....................oo",
]
const EYE := [
	"...............2",
	"..............242",
	"....2.......2343432.......2",
	".....322.2344455544432.223",
	"......24432123o4o32123442",
	"..22344o....24o5o42....o44322",
	"....o5442...24o3o42...2445o",
	".....o2.342..3o2o3..243.2o",
	"........o.34432223443.o",
	"..........2.2345432.2",
	"..............242",
	"...............2",
]


static func write(_source: String, output: String) -> bool:
	var image := Image.create(32,72,false,Image.FORMAT_RGBA8)
	for i in 6:
		var art := EYE if i==5 else SEED if i==4 else SHAFT
		var paints: Array = DYES[i]
		for y in art.size():
			var line: String = art[y]
			if line.length()>32:
				return false
			for x in line.length():
				var k := line[x]
				if k!=".":
					image.set_pixel(x,i*12+y,Color("181325" if k=="o" else paints[int(k)-1]))
	return image.save_png(output+"missiles.png")==OK
