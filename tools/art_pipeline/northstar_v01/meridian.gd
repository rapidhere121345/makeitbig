extends RefCounted
## The Colossus wears the gate's twelve hinge plates around its broken sun.
## Two white masks keep the traceries independent of the awakened core colour.
const SIDE := 192
const SECTOR := TAU/12.0


static func write(output: String) -> bool:
	var sheet := Image.create(SIDE*2,SIDE,false,Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var p := Vector2(x+0.5-SIDE*0.5,y+0.5-SIDE*0.5)
			var r := p.length()
			if r < 48 or r >= 96:
				continue
			var angle := p.angle()
			var v := absf(wrapf(angle+SECTOR*0.5,0,SECTOR)-SECTOR*0.5)
			var d := v*r
			var hinge := absi(roundi(angle/SECTOR)) % 3 == 0
			var face := _plates(r,d,hinge)
			var clock := _ticks(r,v)
			if face > 0:
				sheet.set_pixel(x,y,Color(1,1,1,face))
			if clock > 0:
				sheet.set_pixel(x+SIDE,y,Color(1,1,1,clock))
	return sheet.save_png(output+"meridian.png")==OK


static func _plates(r: float, d: float, hinge: bool) -> float:
	# Kite-shaped locks and two scalloped rings. The cross is longer than
	# the eight minor locks. A dark channel separates every bright bevel.
	var kite := d+absf(r-75.0)*(0.47 if hinge else 0.57)
	if kite < 2.45:
		return 1.0
	if kite < 4.15:
		return 0.12
	if kite < 5.6:
		return 0.95
	if d < 0.88 and r > 78 and r < (96.0 if hinge else 88.0):
		return 1.0
	if d > 6.5:
		var bow := absf(d-15.5)
		if absf(r-75.0) < 0.68 or absf(r-79.5+bow*0.25) < 0.52:
			return 0.98 if d < 20.0 else 0.49
		if absf(r-72.0) < 0.62 and d > 10 and d < 17.5:
			return 0.57
		if bow + absf(r-83.0)*0.6 < 1.72:
			return 0.85
	if d < 5 and r > 81 and r < 86 and absf(r-85+d*1.25) < 1:
		return 0.69
	return 0.0


static func _ticks(r: float, v: float) -> float:
	var d := v*r
	var tooth := absf(wrapf(v+SECTOR/12.0,0,SECTOR/6.0)-SECTOR/12.0)*r
	if absf(r-64.8) < 0.5:
		return 0.84
	if r > 58 and r < 64.0 and tooth < 0.61 and (d<2.0 or r>60.5):
		return 0.89
	if absf(r-57.2) < 0.8 and d>3:
		return 0.45
	if d+absf(r-55.0)*0.46 < 2.6:
		return 0.97
	return 0.0
