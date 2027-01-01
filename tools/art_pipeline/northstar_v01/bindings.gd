extends RefCounted
## Original nine-slices drawn on an integer grid. All silhouettes and folds
## are specified here. Decorative end caps stay inside 16 px text padding.
const MIDNIGHT := Color("06111f")
const BLACK := Color("030915")
const GOLD := Color("f0c075")
const BRASS := Color("b57738")
const DARK := Color("704427")
const LIGHT := Color("fff3c3")
const EMERALD := Color("4bcfbc")


static func _blank(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	return img


static func _dot(img: Image, x: int, y: int, c: Color, n := 1) -> void:
	img.fill_rect(Rect2i(x, y, n, n), c)


static func _stone(img: Image, x: int, y: int, r: int, gem: Color) -> void:
	for row in range(-r, r + 1):
		for col in range(-r, r + 1):
			var ring := absi(row) + absi(col)
			if ring > r:
				continue
			var c := gem.lerp(LIGHT, 0.60) if row < 0 else gem
			if col > 0:
				c = c.darkened(0.23)
			if row > 0:
				c = c.darkened(0.38)
			if ring == r:
				c = BLACK
			elif ring == r - 1:
				c = LIGHT if row < 0 else BRASS
			elif ring == r - 2:
				c = DARK
			elif ring == r - 3:
				c = MIDNIGHT
			img.set_pixel(x + col, y + row, c)
	_dot(img, x - 1, y - 1, LIGHT, 2)


static func plate(mode: String) -> Image:
	var major := mode == "primary"
	var w := 196 if major else 80
	var h := 54 if major else 40
	var img := _blank(w, h)
	var cold := Color("0e1e2fec")
	var top := Color("29435ad6")
	var edge := Color("415467b0")
	match mode:
		"primary":
			cold = Color("0e2e38")
			top = Color("26616a")
			edge = BRASS
		"hover":
			cold = Color("173249")
			top = Color("315471")
			edge = GOLD
		"down":
			cold = Color("122338")
			top = Color("0e1720")
			edge = BRASS
		"disabled":
			cold = Color("0e16227a")
			top = Color("1e2a357a")
			edge = Color("29343f80")
	var cut := 8 if major else 4
	for y in h:
		var dy := mini(y, h - 1 - y)
		var notch := maxi(0, cut - dy)
		if major:
			notch += 5 - maxi(0, 5 - absi(y - h / 2))
		for x in range(notch, w - notch):
			var dx := mini(x, w - 1 - x)
			# The center repeats without a stretched patch of horizontal grain.
			var k := (x * 11 + y * 5 + (x * y * 13) % 19) % 23
			var sheen := maxf(0.0, 1.0 - y / float(h)) ** 2
			var c := cold.lerp(top, 0.69 * sheen)
			if dx < 28:
				c = c.lerp(top, 0.26 * (28 - dx) / 28.0)
			if k == 4 or k == 9:
				c = c.lightened(0.043 if major else 0.018)
			elif k < 3:
				c = c.darkened(0.084)
			if major:
				var d := mini(dy, dx - notch)
				if d < 5:
					c = [BLACK, DARK, GOLD, DARK, MIDNIGHT][d]
					if d == 2 and y > h / 2:
						c = BRASS
					if d == 2 and (dx < 25 or y < 3 and k < 3):
						c = LIGHT
					if d == 3 and dx < 19:
						c = BRASS
				if d == 6:
					c = Color("326369")
			elif dy == 0:
				c = edge if y > 0 else Color(edge, edge.a * 0.55)
			elif dx - notch == 0 and dy < 6:
				c = edge
			elif y == 1 and mode != "disabled":
				c = Color("354557a8")
			img.set_pixel(x, y, c)
	if major:
		for x in [6, w - 7]:
			_stone(img, x, h / 2, 6, EMERALD)
	return img


static func focus() -> Image:
	var img := _blank(52, 40)
	for y in 40:
		for x in 52:
			var u := mini(x, 51 - x)
			var v := mini(y, 39 - y)
			if u < 3 and v >= 4 or u + v == 6 or (v == 0 and u >= 6 and u < 16):
				img.set_pixel(x, y, LIGHT if u == 1 or v == 0 else GOLD)
			elif v == 0 and u >= 16:
				img.set_pixel(x, y, Color(GOLD, 0.55))
			elif u < 6 and v >= 6:
				img.set_pixel(x, y, Color(GOLD, 0.18))
	for x in [6, 45]:
		_stone(img, x, 20, 6, GOLD)
	return img


static func glyph(mode: String) -> Image:
	var img := _blank(22, 22)
	match mode:
		"thumb":
			_stone(img, 11, 11, 10, EMERALD)
		"down":
			for i in 7:
				for n in [i + 4, 17 - i]:
					_dot(img, n, 8 + i, DARK, 2)
					_dot(img, n, 6 + i, GOLD, 2)
		"checked", "blank":
			img.fill_rect(Rect2i(1, 1, 20, 20), Color("865d38"))
			img.fill_rect(Rect2i(2, 2, 18, 18), MIDNIGHT)
			if mode == "checked":
				_stone(img, 11, 11, 9, EMERALD)
		"close":
			for i in range(4, 17):
				_dot(img, i, i, GOLD, 2)
				_dot(img, 20 - i, i, GOLD, 2)
	return img


static func write(target: String) -> bool:
	for mode in ["primary", "calm", "hover", "down", "disabled"]:
		if plate(mode).save_png(target + "action_" + mode + ".png") != OK:
			return false
	for mode in ["thumb", "down", "checked", "blank", "close"]:
		if glyph(mode).save_png(target + "glyph_" + mode + ".png") != OK:
			return false
	return focus().save_png(target + "focus.png") == OK and lintel().save_png(target + "window_steel.png") == OK


## Nine-sliced window cap. The two chased ends are 62 px each, the
## uncluttered middle is a 72 px repeat, and the body hides under the panel.
static func lintel() -> Image:
	var img := _blank(196,76)
	for y in 76:
		for x in 196:
			var d := mini(x,195-x)
			var e := mini(d,mini(y,75-y))
			if d + mini(y,75-y) < 7:
				continue
			var c := Color("07101f")
			var m := posmod(x*5 + y*31 + 29*(x/2+y/2), 24)
			if y < 43:
				c = Color("2b4054").lerp(Color("101f31"),y/43.0)
				if m <= 3:
					c = c.darkened(0.08)
				elif m == 12:
					c = c.lightened(0.055)
			if e < 5 or d + y < 11:
				var k := mini(e, maxi(0,d+y-7))
				c = [BLACK,DARK,BRASS,MIDNIGHT,Color("43505b")][k]
				if k == 2 and y < 38:
					c = GOLD if m > 11 else BRASS
			elif y == 41 or y == 42:
				c = Color("4c453a") if y==41 else BLACK
			if y<43 and d in range(37,63):
				if absi(y-21)==d-36:
					c = Color("8c643a") if y<21 else Color("654a35")
				if absi(y-21)==d-34:
					c = MIDNIGHT
				if absi(y-21)==d-42:
					c = Color("5b6570")
			img.set_pixel(x,y,c)
	for edge in [12,183]:
		_stone(img,edge,10,6,GOLD)
		_stone(img,edge,65,6,BRASS)
	_stone(img,23,22,13,EMERALD)
	for y in range(-14,15):
		for x in range(-14,15):
			var r := maxi(absi(x),absi(y))
			if absi(x)+absi(y)>21:
				continue
			var tone := MIDNIGHT
			if r==14 or absi(x)+absi(y)==21:
				tone = BRASS if y<0 else DARK
			img.set_pixel(172+x,21+y,tone)
	return img
