extends RefCounted
## A two-pixel brush. Each route has one seamless band, generated once.
## Draw behind actors and danger marks. All positions are in the art plane.
const WIDTH := 1024
const HEIGHT := 68
const PALETTES := {
	"snowbound_road": ["101728","1c2b41","344c66","536d89","7894af","a2bdd5","c8dff0","f2f6ff"],
	"quarry_pass": ["180f28","2d1b3b","4b2d52","694061","935571","bd7885","e8a18b","ffd194"],
	"river_crossing": ["0b1d33","15354b","24536a","377988","56a19d","78bcab","a5d9c5","e3fff1"],
	"ruined_village": ["1b1420","35212a","50303a","754437","9a5a40","bb7954","eea259","ffdb87"],
	"colossus_approach": ["130f1e","291724","422332","623043","8c453b","bb5e40","ef8a46","ffd882"],
}
static var _tiles := {}

static func _stone(img: Image, palette: Array[Color], x: int, y: int, w: int, h: int, n: int) -> void:
	# Chipped edges and sediment layers. Fade the overhang into the plate.
	for j in w:
		var seam := mini(j, w-1-j)
		var split := posmod(j + n*3,13)
		var chip := maxi(0,3-seam) + (1 if split < 2 else 0)
		var depth := h - chip - roundi(1.2 * sin(n+j*0.55))
		for k in range(0,depth):
			var tone := 2 if j < w*(4+n%5)/10 else 1
			if k < 4 and j < w*0.58:
				tone = 3
			if seam == 0 or k == depth-1 or (j == w/3 + k/3 and k > 4):
				tone = 0
			elif k >= h*0.6 or split < 2:
				tone = maxi(0,tone-1)
			var shade := palette[tone]
			shade.a = (1.0-smoothstep(31.0,45.0,float(y+k))) * 0.89
			img.set_pixel(x+j,y+k,shade)


static func _paint(layout: String) -> ImageTexture:
	var img := Image.create(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
	var palette: Array[Color] = []
	for ink in PALETTES[layout]:
		palette.append(Color(ink))
	var snow := layout == "snowbound_road"
	var bridge := layout == "river_crossing"
	var lava := layout in ["ruined_village","colossus_approach"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 78163 + layout.hash()
	# Sparse collapsed masonry below the lip leaves the river arches open.
	if not bridge:
		for i in 22:
			var x := rng.randi_range(0,WIDTH-65)
			for j in 3:
				_stone(img,palette,x+j*5,36-j*6,42-j*7,12,rng.randi()%47)
	var left := 0
	while left < WIDTH:
		var w := mini(WIDTH-left,rng.randi_range(18,49))
		if WIDTH-left-w < 12:
			w = WIDTH-left
		_stone(img,palette,left,26,w,9 if bridge else rng.randi_range(10,15),rng.randi()%31)
		left += w
	# Height, shade and chips are clustered, with periodic contours at the seam.
	for x in WIDTH:
		var a := TAU*x/WIDTH
		var bank := sin(a*9)+sin(a*22)*0.6+cos(a*45)*0.28
		var start := 19 - roundi(maxf(0,bank)*(4 if snow else 2)) + (1 if rng.randi()%7==0 else 0)
		var end := 28 + roundi(bank*1.4) + (rng.randi_range(0,1) if snow else 0)
		var tone := 5 if snow else 3
		if bank > 0.6 and snow:
			img.fill_rect(Rect2i(x,start-1,1,2),palette[7])
		img.fill_rect(Rect2i(x,start,1,end-start),palette[tone])
		img.fill_rect(Rect2i(x,start,1,1),palette[tone+1])
		img.fill_rect(Rect2i(x,end-2,1,1),palette[tone+1])
		img.fill_rect(Rect2i(x,end,1,1),palette[tone-2])
	for i in 620:
		var x := rng.randi_range(0,WIDTH-15)
		var y := rng.randi_range(20,26)
		var shade := rng.randi_range(4,6) if snow else rng.randi_range(2,4)
		img.fill_rect(Rect2i(x,y,rng.randi_range(2,13),1),palette[shade])
		if i % 8 == 0:
			img.fill_rect(Rect2i(x,y,3,1),palette[2])
			img.fill_rect(Rect2i(x+1,y-1,2,1),palette[6])
	# Wind-blown reed tufts, crystalline slate and pockets of glowing cinder.
	for i in 36:
		var x := rng.randi_range(12,WIDTH-13)
		var y := 20 if i%3 else 30
		if bridge:
			for j in rng.randi_range(3,10):
				img.fill_rect(Rect2i(x+j%2,30+j,2,1),palette[2])
				img.fill_rect(Rect2i(x-j%3,30+j,2,1),palette[4])
			continue
		if y == 30 and not snow:
			if lava:
				img.fill_rect(Rect2i(x,31,4,1),palette[5])
				img.fill_rect(Rect2i(x+4,32,2,1),palette[7])
			continue
		if not snow and i%2 == 0:
			continue
		for blade in range(-2,3):
			var length := rng.randi_range(3,10) if y == 20 else 3
			for k in length:
				var at := Vector2i(x+blade*2+roundi(k*blade*0.32), y-k)
				var breadth := 1 if snow else 1 + (length-k)/3
				img.fill_rect(Rect2i(at, Vector2i(breadth,1)),palette[1])
				if k > length/2:
					img.set_pixelv(at,palette[4 if snow else 5])
			img.fill_rect(Rect2i(x+blade*2,y,3,1),palette[6 if snow else 3])
	return ImageTexture.create_from_image(img)


static func draw(canvas: CanvasItem, layout: String, scroll: float, opacity: float) -> void:
	if not PALETTES.has(layout) or opacity <= 0.0:
		return
	if not _tiles.has(layout):
		_tiles[layout] = _paint(layout)
	var start := -posmod(roundi(scroll),WIDTH*2)
	while start < 1280:
		canvas.draw_texture_rect(_tiles[layout],Rect2(start,467,WIDTH*2,HEIGHT*2),false,Color(Color.WHITE,opacity))
		start += WIDTH*2


static func footfall(c: CanvasItem, feet: Vector2, facing: int, phase: float, layout: String) -> void:
	var colors: Array = PALETTES.get(layout,PALETTES.snowbound_road)
	var progress := fposmod(phase*2.0,1.0)
	var cloud := feet - Vector2(facing*(15+progress*44),0)
	for i in 7:
		var u := fposmod(progress+i*0.07,1.0)
		var at := cloud - Vector2(facing*(i+1)*3*u, sin(PI*u)*(3+i*1.8))
		c.draw_rect(Rect2(at.round(),Vector2(4 if i%2 else 2,2)),Color(Color(colors[4+i%3]),1-u))
