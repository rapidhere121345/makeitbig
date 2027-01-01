extends "miniature.gd"
## Common lights, architecture and scenery for the illuminated journal.


func pane(x: int, y: int, w: int, h: int) -> void:
	box(x - 5, y - 5, w + 10, h + 11, CINDER)
	box(x - 3, y - 4, w + 6, h + 8, INK)
	box(x, y, w, h, "254782")
	box(x, y + h / 3, w, 2 * h / 3, "448ecc")
	box(x, y + 3 * h / 4, w, h / 4, "7ec5ea")
	for i in range(x + 4, x + w - 5, 10):
		pine(i, y + h, n(11, 26), "172b50", "5477ac")
	for i in 18:
		px(n(x, x + w - 1), n(y, y + h - 3), ICE)
	box(x, y + h / 2, w, 3, INK)
	for i in 2:
		box(x + w * (i + 1) / 3, y, 3, h, INDIGO)
	box(x - 7, y + h + 2, w + 14, 3, "8e6665")
	box(x - 7, y + h + 5, w + 14, 6, INK)
	glow(x + w / 2, y + h / 2, w, h, "2176c3", 0.42)


func hall(warm := true) -> void:
	ramp(0, 104, "131329", "734038" if warm else "48415b")
	for j in range(0, 81, 12):
		for x in range(-j % 17, W, 23):
			var c := ["2d263a","362338","382737","3e313d"][n(0,3)] as String
			box(x, j, 22, 11, INK)
			box(x + 1, j, 21, 10, c)
			box(x + 3, j, n(6, 16), 1, "56434b")
			px(x + 3, j + 1, "63505b")
			box(x + 1, j + 6, 2, 4, "23192e")
	for x in [22, 64, 202, 224]:
		box(x, 0, 14, 88, INK)
		box(x + 1, 0, 9, 88, "472632")
		box(x + 8, 0, 1, 88, "734533")
		for j in 12:
			box(n(x+1,x+7), n(0, 72), 1, n(2, 15), "2c1a2a")
		for y in [21,68]:
			box(x - 1, y, 16, 4, INK)
			box(x - 1, y, 12, 2, "373042")
			px(x + 2, y, HONEY)
	box(0, 76, W, 8, INK)
	box(0, 76, W, 1, "815444")


func table(y := 78) -> void:
	box(0, y-2, W, 4, INK)
	ramp(y, H, "774032", "271421", 7)
	for j in range(y, H, 9):
		box(0, j, W, 2, "271726")
		box(0, j + 2, W, 1, "99563a")
		for i in 18:
			box(n(0, W), n(j + 3, j + 8), n(3, 18), 1, "522338" if i % 2 else "a45932")
		var seam := n(5, W - 10)
		box(seam, j+2, 2, 8, INK)
		px(seam - 3, j + 5, HONEY)
	glow(138, y + 4, 138, 32, "ab552b", 0.58)


func lantern(x: int, y: int, hanging := true) -> void:
	if hanging:
		stroke(x, 0, x, y - 14, INK, 2)
		for i in range(2, y - 15, 5):
			px(x + 1, i, BRONZE)
	else:
		oval(x, y + 14, 19, 3, CINDER)
	oval(x, y - 13, 4, 5, HONEY)
	oval(x, y - 13, 3, 4, CINDER)
	shape([x-10,y-7,x-4,y-13,x+4,y-13,x+10,y-7,x+7,y-5,x+6,y+9,x+8,y+13,x-8,y+13,x-6,y+9,x-7,y-5],INK)
	path([x-9,y-7,x-4,y-12,x+3,y-12],HONEY)
	box(x - 5, y - 5, 11, 14, "ed6a27")
	box(x - 4, y - 4, 9, 11, HONEY)
	oval(x, y + 2, 3, 6, CREAM)
	box(x - 3, y - 5, 1, 14, "994521")
	box(x + 4, y - 5, 1, 14, "823630")
	for k in [-7, 10]:
		box(x - 7, y + k, 15, 1, HONEY)
		box(x - 5, y + k + 1, 6, 1, BRONZE)
	glow(x, y, 48, 46, "ff7920", 0.53)
	glow(x, y, 15, 15, "ffcf53", 0.75)


func pine(x: int, y: int, h: int, c: String, cap: String = "") -> void:
	box(x - 1, y - h, 2, h, c)
	for j in 7:
		var b := y - h + int(h * (j+2) * 0.105)
		var w := 1 + int(h * 0.032 * (j + 1))
		var t := b - maxi(4, h / 5)
		shape([x-w,b,x,t,x+w,b,x+1,b-1,x+2,b+2,x-2,b+1],c)
		if not cap.is_empty():
			path([x-w,b-1,x-w/2,b-2,x,b-5],cap)
			if h > 32:
				box(x - w + 2, b, n(2, 6), 1, cap)


func hill(x: int, y: int, w: int, c: String, snow: String, shade: String) -> void:
	var foot := y + int(w * 0.8)
	shape([x-w,foot, x-w/3, y+w/5, x,y, x+w/3,y+w/4, x+w,foot],c)
	shape([x,y, x+w/3,y+w/4,x+w,foot,x+w/6,y+w/3,x+w/4,y+w/2,x,y+w/3],shade)
	shape([x-w/3,y+w/5, x,y, x+w/3,y+w/4, x+w/6,y+w/9,x+w/5,y+w/5,x,y+w/16,x-3,y+11,x-w/9,y+w/11,x-w/4,y+w/5],snow)
	for j in range(1, w/3, 3):
		var u := x - j
		var v := int(y + j * 0.84)
		stroke(u - 2, v+3, u - n(4, 9), v + n(4,11), c if j%2 else snow)


func village(x: int, y: int) -> void:
	box(x-11,y-13,23,15,"121f3b")
	box(x-8,y-22,4,11,INDIGO)
	shape([x-15,y-10,x-5,y-24,x+5,y-24,x+15,y-10],"45568a")
	path([x-15,y-11,x-5,y-25,x+5,y-25,x+14,y-12],ICE,2)
	shape([x-4,y-10,x+5,y-22,x+13,y-10],INDIGO)
	for u in [-8,-3,5]:
		box(x+u,y-8,3,5,"df5b23")
		box(x+u,y-8,2,3,CREAM)
	glow(x, y-5, 22, 13, "f96e2a", 0.33)


func winter(dawn := false) -> void:
	ramp(0, 55, "212452" if dawn else "07193c", "ffa776" if dawn else "4ba3e6", 14)
	var moon := 64 if dawn else 187
	oval(moon, 33, 14, 14, CREAM if dawn else "dbf4fc")
	glow(moon, 32, 51, 51, "ff8263" if dawn else "41cfff", 0.32)
	for j in 34:
		box(n(0,W), n(24,49), n(2,27),1,"ffa697" if dawn else "79b0de")
	for i in range(-24, W, 35):
		hill(i, n(16,38), n(44,74), "474a78", "e9afac" if dawn else "94b3ec", "292b58")
	for i in range(0, W, 6):
		pine(i, 78, n(19,43), "243362", "435f94")
	for i in range(-12, W+25, 28):
		village(i, n(67,76))
	ramp(76, H, "90c0ef", "203976", 8)
	for j in 110:
		var y := n(74, H-1)
		box(n(0,W), y, n(3,27),n(1,2), ("cbeeff" if y < 98 else "5983be") if j%2 else "5169a8")
	for i in [10,33,46,63,220,240,251]:
		var h := n(48,103) - (26 if i in [63,220] else 0)
		pine(i, 87, h, "0c1734", "5e88bd")
		oval(i, 88, 15, 3, "5367a5")
		oval(i, 87, 13, 2, ICE)
	for i in range(0,W,6):
		var base := 108 + n(0,9)
		oval(i, base, 13, 6, "466ca4")
		oval(i, base + 5, 14, 7, "223464")
	dust(true, 78)
