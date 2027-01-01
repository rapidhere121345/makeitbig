extends RefCounted
## A small pixel brush set for the chapter miniatures. The 256 by 128 field
## stays legible in a narrow ribbon or a square cut from its centre.
const W := 256
const H := 128
const INK := "0b1023"
const INDIGO := "18213e"
const ICE := "a5deff"
const CREAM := "ffefb0"
const HONEY := "f3ae50"
const BRONZE := "a65529"
const CINDER := "411f21"

var img: Image
var rng := RandomNumberGenerator.new()
var _paint := {}
var brush_x := 0


func begin(page: int) -> void:
	img = Image.create(W, H, false, Image.FORMAT_RGB8)
	img.fill(Color(INK))
	rng.seed = 53410 + 539 * page


func tone(key: String) -> Color:
	if not _paint.has(key):
		_paint[key] = Color(key)
	return _paint[key]


func n(a: int, b: int) -> int:
	return rng.randi_range(a, b)


func box(x: int, y: int, w: int, h: int, color: String) -> void:
	if w > 0 and h > 0:
		img.fill_rect(Rect2i(x + brush_x, y, w, h), tone(color))


func px(x: int, y: int, color: String) -> void:
	x += brush_x
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, tone(color))


func stroke(x: int, y: int, a: int, b: int, color: String, weight: int = 1) -> void:
	var count := maxi(1, maxi(absi(a - x), absi(b - y)))
	for i in count + 1:
		var r := float(i) / count
		box(roundi(lerpf(x, a, r)), roundi(lerpf(y, b, r)), weight, weight, color)


func path(points: Array, color: String, weight: int = 1) -> void:
	for i in range(2, points.size(), 2):
		stroke(points[i - 2], points[i - 1], points[i], points[i + 1], color, weight)


func shape(points: Array, color: String) -> void:
	var edges := []
	var top := img.get_height()
	var bottom := 0
	for i in range(0, points.size(), 2):
		var a := Vector2(points[i - 2], points[i - 1])
		var b := Vector2(points[i], points[i + 1])
		top = mini(top, b.y)
		bottom = maxi(bottom, b.y)
		if b.y != a.y:
			edges.append([a, b])
	for y in range(maxi(top, 0), mini(bottom, img.get_height())):
		var cuts: Array[int] = []
		for edge in edges:
			var a: Vector2 = edge[0]
			var b: Vector2 = edge[1]
			if (a.y > y) != (b.y > y):
				cuts.append(roundi(a.x + (b.x - a.x) * (y + 0.5 - a.y) / (b.y - a.y)))
		cuts.sort()
		for k in range(1, cuts.size(), 2):
			box(cuts[k - 1], y, cuts[k] - cuts[k - 1], 1, color)


func oval(x: int, y: int, rx: int, ry: int, color: String) -> void:
	for j in range(-ry, ry + 1):
		var span := floori((rx + 0.45) * sqrt(1.0 - pow(float(j) / (ry + 0.35), 2)))
		box(x - span, y + j, span * 2 + 1, 1, color)


func ramp(start: int, end: int, top: String, bottom: String, bands := 12) -> void:
	var a := tone(top)
	var b := tone(bottom)
	for y in range(start, end):
		var f := (y - start) * bands / float(end - start)
		var shade := a.lerp(b, floorf(f) / bands)
		img.fill_rect(Rect2i(0, y, W, 1), shade)
		# Only dither at the edge of a band.
		if f - floorf(f) > 0.7:
			for x in range(y % 2, W, 2):
				img.set_pixel(x, y, a.lerp(b, ceilf(f) / bands))


func glow(x: int, y: int, rx: int, ry: int, color: String, strength := 0.45) -> void:
	var c := tone(color)
	for j in range(maxi(0, y - ry), mini(img.get_height(), y + ry)):
		for i in range(maxi(0, x - rx), mini(img.get_width(), x + rx)):
			var d := Vector2((i - x) / float(rx), (j - y) / float(ry)).length()
			if d < 1.0:
				var add := c * (roundf(pow(1.0 - d, 2) * 22.0) / 22.0 * strength)
				var lit := img.get_pixel(i, j) + add
				img.set_pixel(i, j, lit.clamp())


func gild(x: int, y: int, color: String = CREAM) -> void:
	box(x - 2, y, 5, 1, color)
	box(x, y - 3, 1, 7, color)
	px(x, y, "ffffff")


func finish(blue := false) -> void:
	# Cool the corners and leave the centre of interest clear of the frame.
	var dusk := tone("07102b" if blue else "120b20")
	for y in H:
		for x in W:
			var d := Vector2((x - 128.0) / 156.0, (y - 64.0) / 80.0).length()
			var value := img.get_pixel(x, y)
			var edge := clampf((d - 0.40) * 1.25, 0.0, 0.84)
			var c := value.lerp(dusk, edge * edge)
			# Small patches of stipple break up broad planes while leaving
			# silhouettes and solid black contour pixels intact.
			if value.v > 0.13 and n(0, 6) < 2:
				c = c.lightened(0.034) if n(0, 5) == 0 else c.darkened(0.10)
			img.set_pixel(x, y, c)


func dust(cool := false, count := 60) -> void:
	for i in count:
		var x := n(0, W - 1)
		var y := n(1, H - 1)
		var lit := i % 4 == 0
		var c := (ICE if lit else "6290c5") if cool else (CREAM if lit else "cc7149")
		px(x, y, c)
		if lit and i % 3 == 0:
			box(x, y - 1, 2, 2, c)
		if lit and i % 7 == 0:
			glow(x, y, 5, 5, c, 0.25)
