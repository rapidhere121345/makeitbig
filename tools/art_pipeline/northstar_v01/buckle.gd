extends RefCounted
## The six emblems and all cut metal are authored once, then imported at their
## display sizes. Only the combat cells have a live radial cooldown, lit rim
## and hotkey. Inventory sizes carry their own narrow raised edge.
const NIGHT := Color("050913")
const COLD := Color("1a2b3d")
const GUIDE := Color("412723")
const DARK := Color("6c4129")
const BRASS := Color("a86637")
const SUN := Color("efb966")
const STAR := Color("fff1bd")
const JADE := Color("40dcc8")
const GILT := [NIGHT,GUIDE,DARK,BRASS,SUN,STAR]
const RIVETS := [
	"00000000",
	"00234320",
	"0232320.",
	"032540..",
	"04340...",
	"0320....",
	"020.....",
	"00......",
]


static func write(source: String, output: String) -> bool:
	var badge := Image.new()
	if badge.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"sunpin.png"))!=OK:
		return false
	if badge.get_size()!=Vector2i(2172,724):
		return false
	badge.resize(192,64,Image.INTERPOLATE_LANCZOS)
	if badge.save_png(output+"sunpin.png")!=OK:
		return false
	var masters := Image.new()
	if masters.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"quiver.png"))!=OK:
		return false
	if masters.get_size()!=Vector2i(1536,1024):
		return false
	for n in [32,58,64,96]:
		if _emblems(masters,n).save_png(output+"quiver_%d.png"%n)!=OK:
			return false
	var hero := Image.new()
	if hero.load_png_from_buffer(FileAccess.get_file_as_bytes(output+"voices/ranger.png"))!=OK:
		return false
	if _medal(hero).save_png(output+"medal.png")!=OK:
		return false
	if _plume().save_png(output+"plume.png")!=OK:
		return false
	if _keycap().save_png(output+"keycap.png")!=OK:
		return false
	for lit in [false,true]:
		var file := "bright" if lit else "blue"
		if _setting(lit).save_png(output+"setting_"+file+".png")!=OK:
			return false
	return true


static func _emblems(master: Image,n: int) -> Image:
	var out := Image.create(n*3,n*2,false,Image.FORMAT_RGBA8)
	for i in 6:
		var start := Vector2i(i%3,i/3)
		var tile := master.get_region(Rect2i(start*512+Vector2i.ONE*3,Vector2i.ONE*506))
		var margin := 0 if n==58 else (2 if n==32 else 4)
		var w := n - margin*2
		tile.resize(w,w,Image.INTERPOLATE_LANCZOS)
		for y in n:
			for x in n:
				var u := mini(x,n-1-x)
				var v := mini(y,n-1-y)
				var edge := mini(mini(u,v),u+v-n/10)
				if edge<0:
					continue
				var ink := NIGHT
				if edge>=margin:
					ink = tile.get_pixel(x-margin,y-margin)
				elif edge==1 or edge==2:
					ink = (SUN if y<n/2 else BRASS) if edge==1 else DARK
					if u+v<n/10+4:
						ink = STAR if edge==1 else SUN
				out.set_pixelv(start*n+Vector2i(x,y),ink)
	return out


static func _setting(lit: bool) -> Image:
	var out := Image.create(72,72,false,Image.FORMAT_RGBA8)
	var palette := GILT if lit else [NIGHT,Color("161d2b"),Color("2f4056"),
		Color("455c75"),Color("71899c"),Color("b5c6cd")]
	for y in 72:
		for x in 72:
			var u := mini(x,71-x)
			var v := mini(y,71-y)
			var depth := mini(mini(u,v),u+v-9)
			if depth<0:
				continue
			var hi := y<12 or (x<5 and y<48)
			var edge := mini(depth,6)
			var tone: int = [0,1,5 if hi else 3,3 if hi else 2,2 if hi else 1,1,0][edge]
			if edge==2 and (u+v<=13 or absi(x-36)<11):
				tone = 5 if hi else 4
			if edge==3 and hi and u+v>24:
				tone = 4
			out.set_pixel(x,y,palette[tone])
	# Riveted leaf facets at the four corners.
	for y in 8:
		for x in 8:
			var c := String(RIVETS[y][x])
			if c==".":
				continue
			for col in [x+3,68-x]:
				for row in [y+3,68-y]:
					out.set_pixel(col,row,palette[int(c)])
	return out


static func _medal(master: Image) -> Image:
	var out := Image.create(80,80,false,Image.FORMAT_RGBA8)
	var face := master.get_region(Rect2i(0,3,128,128))
	face.resize(62,62,Image.INTERPOLATE_LANCZOS)
	for y in 80:
		for x in 80:
			var p := Vector2(x-39.5,y-39.5)
			var r := p.length()
			if r<31:
				out.set_pixel(x,y,face.get_pixel(x-9,y-9))
				continue
			if r>=38.0:
				continue
			var turn := atan2(p.y,p.x)
			var hi := cos(turn+2.1)>0
			var band := floori(r-31)
			var tone: int = [0,2,4,3,5,1,0][band] if hi else [0,1,3,2,4,1,0][band]
			if band==3 and cos(36*turn)>0.55:
				tone = 2 if hi else 1
			if band==2 and absf(sin(4*turn))<0.3:
				tone = 5
			out.set_pixel(x,y,GILT[tone])
	for p in [Vector2i(40,5),Vector2i(40,74),Vector2i(5,40),Vector2i(74,40)]:
		_gem(out,p)
	return out


static func _gem(out: Image, p: Vector2i) -> void:
	for i in range(-5,6):
		for j in range(-5,6):
			var r := absi(i)+absi(j)
			if r>5:
				continue
			var light := j<0 or (j==0 and i<=0)
			var c: Color = [STAR, JADE if light else Color("0e889d"), COLD, DARK,
				STAR if light else BRASS, NIGHT][r]
			out.set_pixelv(p+Vector2i(i,j),c)


static func _plume() -> Image:
	# Right-facing feather. Flip horizontally for the other end of a rule.
	var out := Image.create(52,40,false,Image.FORMAT_RGBA8)
	for i in 3:
		var cols := [51,40,26]
		for x in range(3,cols[i]):
			var f := float(x-3)/float(cols[i]-3)
			var y := 18+3*i-roundi(f*f*(13-i*7))+roundi(1.4*sin(f*PI))
			var t := roundi(sin(f*PI)*2.0)
			for j in range(-1,t*2+2):
				var tone := 0
				if j>=0 and j<=t*2:
					tone = 5 if j==0 and f>0.72 else (4 if j==0 else (3 if j==1 else 2))
				out.set_pixel(x,y+j,GILT[tone])
	for x in 15:
		for y in range(17,24):
			out.set_pixel(x,y,GILT[[0,4,2,0,1,3,0][y-17]])
	_gem(out,Vector2i(12,20))
	return out


static func _keycap() -> Image:
	var out := Image.create(66,28,false,Image.FORMAT_RGBA8)
	for y in 28:
		for x in 66:
			var u := mini(x,65-x)
			var v := mini(y,27-y)
			var d := mini(mini(u,v),u+v-7)
			if d<0:
				continue
			var ink := Color("1a2b40").lerp(Color("081020"),snappedf(y/27.0,0.2))
			if d==1:
				ink = BRASS if y<8 or u+v<10 else DARK
			elif d<3:
				ink = NIGHT
			out.set_pixel(x,y,ink)
	return out
