extends RefCounted
## Procedural pixel combat VFX for the side field. Pure drawing: reads battle
## data passed in, never mutates it, and scatters with integer hashes (no RNG).
## Coordinates are in the 1280 × 720 combat stage; one world unit is 2 px.
const Ground := preload("res://src/presentation/grounding_effects.gd")
const OUTLINE := Color("181525")
const AMBER := Color("ffd58c")
const HOT := Color("ffb347")
const EMBER := Color("e8742c")
const WHITE := Color("fffcdb")
const RED := Color("ff7056")
const MINT := Color("70fbd4")
const TEAL := Color("4fe3d6")
const TEAL_LIGHT := Color("c8fff6")
const ICE := Color("9fe8ff")
const DEEP_ICE := Color("3a7bd5")


static func hash01(i: int, seed: int) -> float:
	var n := (i * 73856093) ^ (seed * 19349663) ^ 0x5bd1e995
	n = (n ^ (n >> 13)) * 1274126177
	return float(posmod(n ^ (n >> 16), 1000)) / 1000.0


static func px(c: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var s := maxf(roundf(size), 1.0)
	c.draw_rect(Rect2((center - Vector2(s, s) * 0.5).round(), Vector2(s, s)), color)


static func outlined_px(c: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	px(c, center, size + 4, Color(OUTLINE, color.a * 0.8))
	px(c, center, size, color)


static func bar(c: CanvasItem, from_x: float, to_x: float, y: float, thick: float, color: Color) -> void:
	var left := roundf(minf(from_x, to_x))
	var width := roundf(absf(to_x - from_x))
	if width < 1:
		return
	c.draw_rect(Rect2(left, roundf(y - thick * 0.5), width, roundf(thick)), color)


# --- Mobility -------------------------------------------------------------

## E Dash: long amber streak, committed and unprotected. Bands trail behind
## the body and the leading chevrons point where the dash carries the Ranger.
static func dash(c: CanvasItem, feet: Vector2, facing: int, progress: float) -> void:
	var back := -float(facing)
	var length := 150.0 + 170.0 * progress
	var fade := 1.0 - 0.45 * progress
	var start := feet.x + back * 18
	# Stepped bands: the body rows stretch into tapering amber ribbons.
	var rows := [[28.0, 10.0, 1.0], [52.0, 8.0, 0.82], [76.0, 6.0, 0.64], [96.0, 4.0, 0.46]]
	for row in rows:
		var y: float = feet.y - row[0]
		var reach: float = length * row[2]
		for step in 4:
			var a := start + back * reach * step / 4.0
			var b := start + back * reach * (step + 1) / 4.0
			var thick: float = maxf(2.0, row[1] - step * 2)
			var alpha: float = fade * (1.0 - step * 0.22)
			bar(c, a, b, y, thick + 4, Color(OUTLINE, alpha * 0.55))
			bar(c, a, b, y, thick, Color(EMBER if step > 1 else HOT, alpha))
			if step == 0:
				bar(c, a, b, y, maxf(2.0, thick - 4), Color(WHITE, alpha))
	# Scorched lane line and kicked dust at the feet.
	bar(c, start, start + back * length, feet.y + 2, 2, Color(HOT, 0.7 * fade))
	for i in 5:
		var k := float(i) / 5.0
		var dust := feet + Vector2(back * (24 + k * length * 0.6), -4 - 10 * hash01(i, 7) * (0.4 + progress))
		px(c, dust, 6 - i, Color(AMBER, (0.75 - k * 0.6) * fade))
	# Forward chevrons: the dash commits; there is no protective shell.
	for i in 2:
		var x := feet.x + facing * (34 + i * 14 + 10 * progress)
		var y := feet.y - 56
		for j in 4:
			var dy := float(j) * 5
			px(c, Vector2(x - facing * dy * 0.8, y - dy), 4, Color(AMBER, fade * (0.9 - i * 0.35)))
			px(c, Vector2(x - facing * dy * 0.8, y + dy), 4, Color(AMBER, fade * (0.9 - i * 0.35)))


## Shift Dodge: short teal invulnerability shell, tight to the body.
static func dodge(c: CanvasItem, feet: Vector2, facing: int, progress: float) -> void:
	var body := feet - Vector2(0, 57)
	var alpha := 1.0 - 0.5 * progress
	var radius := 58.0 - 8.0 * progress
	# Octagonal pixel shell.
	for i in 24:
		var angle := i * TAU / 24
		var dot := body + Vector2(cos(angle) * radius * 0.8, sin(angle) * radius)
		outlined_px(c, dot.round(), 4 if i % 3 == 0 else 3, Color(TEAL_LIGHT if i % 3 == 0 else TEAL, alpha))
	# Corner brackets read as "protected" even over busy stripes.
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var corner := body + Vector2(sx * radius * 0.62, sy * radius * 0.8)
			for k in 3:
				px(c, corner - Vector2(sx * k * 4, 0), 4, Color(TEAL_LIGHT, alpha))
				px(c, corner - Vector2(0, sy * k * 4), 4, Color(TEAL_LIGHT, alpha))
	# Short teal slip trail.
	var back := -float(facing)
	for i in 3:
		var y := feet.y - 30 - i * 24
		bar(c, feet.x + back * 22, feet.x + back * (22 + 46 - i * 10), y, 4, Color(TEAL, alpha * (0.8 - i * 0.2)))
	# Glints orbit the shell.
	for i in 4:
		var angle := progress * PI + i * TAU / 4
		var glint := body + Vector2(cos(angle) * radius * 0.8, sin(angle) * radius)
		px(c, glint.round(), 6, Color(WHITE, alpha))


# --- Hunter's Mark ---------------------------------------------------------

## Reticle around the marked foe. `remaining` is 1 at application and 0 at
## expiry; the reticle snaps in on application and blinks before expiry.
static func mark(c: CanvasItem, feet: Vector2, height: float, remaining: float, time: float) -> void:
	if remaining < 0.18 and int(time * 10) % 2 == 0:
		return
	var center := feet - Vector2(0, height * 0.5)
	var fresh := clampf((remaining - 0.92) / 0.08, 0.0, 1.0)
	var pulse := 3.0 * sin(time * 6)
	var half := Vector2(height * 0.36 + 18 + pulse + fresh * 40, height * 0.5 + 6 + pulse + fresh * 40).round()
	var arm := 14.0
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var corner: Vector2 = center + Vector2(sx * half.x, sy * half.y)
			var h_end: Vector2 = corner - Vector2(sx * arm, 0)
			var v_end: Vector2 = corner - Vector2(0, sy * arm)
			c.draw_line(corner, h_end, OUTLINE, 8)
			c.draw_line(corner, v_end, OUTLINE, 8)
			c.draw_line(corner, h_end, MINT, 4)
			c.draw_line(corner, v_end, MINT, 4)
	# Side ticks aim at the body centre.
	for sx in [-1, 1]:
		bar(c, center.x + sx * (half.x + 4), center.x + sx * (half.x - 10), center.y, 4, MINT)
	# Remaining-duration pips under the feet, always above the stripe band.
	var pips := ceili(remaining * 6)
	for i in 6:
		var at := Vector2(feet.x - 25 + i * 10, feet.y - 14)
		outlined_px(c, at, 4, Color(MINT if i < pips else Color("2a4d4a"), 0.95))


# --- Arrows ----------------------------------------------------------------

## Open diamonds travel along the hollow leg. Only the outbound strike
## carries an arrowhead. Bound all work independently of group multiplicity.
static func return_thread(c: CanvasItem, source: Vector2, origin: Vector2, progress: float, age: int) -> void:
	var fade := 1.0 if age < 0 else (0.52 if age == 0 else 0.24)
	var steps := clampi(ceili(source.distance_to(origin)/8.0), 8, 92)
	var last := source
	for i in range(1, steps+1):
		var u := progress * i / steps
		var point := source.lerp(origin,u)
		point.y -= 76.0 * sin(PI*u)
		point = point.round()
		if i % 3 != 0:
			c.draw_line(last,point,Color(OUTLINE,fade*0.6),4)
			c.draw_line(last,point,Color(MINT,fade*(0.32+0.55*u)),2)
		if i % 5 == 0:
			px(c,point-Vector2(0,4),2,Color(TEAL_LIGHT,fade))
		last = point
	for j in 4:
		var d := Vector2.from_angle(j*PI/2.0)
		c.draw_line(last+6*d,last+6*d.orthogonal(),Color(MINT,fade),2)


static func arrow(c: CanvasItem, tip: Vector2, dir: int, slope: float, crit: bool, count: int, age: int) -> void:
	var forward := Vector2(dir, slope).normalized()
	var normal := Vector2(-forward.y,forward.x)
	if count >= 4:
		var large := count >= 16
		var reach := 112 if large else 78
		for signum in [-1,1]:
			var prev := tip
			for j in range(1,19):
				var u := j / 18.0
				var spread := sin(u*TAU*1.4-age*0.55) * sin(u*PI) * (18 if large else 10)
				var at: Vector2 = (tip - forward*reach*u + normal*signum*spread).round()
				c.draw_line(prev,at,Color(OUTLINE,0.55),5)
				c.draw_line(prev,at,Color(MINT if signum > 0 else ICE,1-u*0.7),3 if large else 2)
				if large and j % 4 == 0:
					px(c,at,5,WHITE)
				prev = at
		if large:
			c.draw_line(tip-forward*74,tip,Color(TEAL,0.45),13)
			c.draw_line(tip-forward*63,tip,TEAL_LIGHT,7)
			px(c,tip,11,MINT)
	var siblings := mini(count,3)
	for s in siblings:
		var offset := (-forward*s*9 + normal*(s-(siblings-1)*0.5)*8).round()
		_shaft(c,tip+offset,dir,slope,crit,count>1,age,s==0)


static func _shaft(c: CanvasItem, tip: Vector2, dir: int, slope: float, crit: bool, chain: bool, age: int, lead: bool) -> void:
	var forward := Vector2(dir, slope).normalized()
	var back := -forward
	var side := Vector2(-forward.y, forward.x)
	var tail := tip + back * 42
	var edge := MINT if chain else (WHITE if crit else AMBER)
	var trail_color := MINT if chain else (HOT if crit else EMBER)
	var trail := mini(2 * age, 9 if crit else (6 if chain else 4))
	for i in trail:
		var k := float(i + 1) / (trail + 1)
		var at := tail + back * (6 + i * 9) + side * (sin(age * 1.3 + i) * (2 if crit else 1))
		px(c, at.round(), (5.0 if crit else 4.0) * (1.0 - k * 0.6), Color(trail_color, (0.85 if lead else 0.5) * (1.0 - k)))
	c.draw_line(tail, tip + back * 4, OUTLINE, 5 if crit else 4)
	c.draw_line(tail, tip + back * 4, WHITE if crit else edge, 2)
	for s in [-1, 1]:
		var o: Vector2 = side * s * 3
		c.draw_line(tail + back * 3 + o, tail - back * 7 + o, edge, 2)
		c.draw_line(tip + back * 7 + o, tip + back * 3, edge, 2)
	c.draw_line(tip + back * 6, tip, WHITE, 3 if crit else 2)
	if crit and lead:
		var glint := 5.0 + 3.0 * float(age % 4 < 2)
		c.draw_line(tip - Vector2(glint, 0), tip + Vector2(glint, 0), WHITE, 2)
		c.draw_line(tip - Vector2(0, glint), tip + Vector2(0, glint), WHITE, 2)


# --- Impacts ---------------------------------------------------------------

## A chipped edge of light at entry, then splinters in the flight direction.
## One bounded fan per target and damage type, even for saturated groups.
static func arrow_hit(c: CanvasItem, at: Vector2, direction: int, count: int, critical: bool, t: float, seed: int) -> void:
	var tier := 3 if count >= 16 else (2 if count >= 4 else (1 if count >= 2 else 0))
	var hot := WHITE if critical else (TEAL_LIGHT if tier else AMBER)
	var edge := MINT if tier else HOT
	var core := (1.0 - smoothstep(0.0, 0.45, t))
	var power := 1.0 + tier * 0.28 + (0.38 if critical else 0.0)
	if core > 0:
		var radius := roundf(12 * power * core)
		for i in range(-3, 4):
			var reach := radius * (1.0 - absf(i) * 0.25)
			var y := at.y + 3 * i
			bar(c, at.x - reach, at.x + reach, y, 3, Color(edge, 0.48 * core))
		bar(c, at.x - direction * radius * 2.6, at.x + direction * radius, at.y, 4, Color(WHITE,core))
		px(c, at, radius * 0.78, Color(WHITE,core))
		if critical:
			c.draw_line(at - Vector2(0, radius * 1.9), at + Vector2(0, radius * 1.9), Color(WHITE,core), 4)
	var fade := 1.0 - smoothstep(0.28, 1.0, t)
	# Crescent of displaced light on the far side of a large group.
	if tier >= 2:
		var wave := (14 + t * 41) * power
		for i in range(-9,10):
			var u := i / 9.0
			var bend := 1.0 - 0.65 * u * u
			var point := at + Vector2(direction * wave * bend, wave * u)
			var length := (3 + tier * 2) * (1.0 - absf(u) * 0.8)
			var tail := point.x - direction * length
			bar(c, tail, point.x, point.y, 6, Color(TEAL, 0.46 * fade))
			bar(c, tail, point.x, point.y, 3, Color(TEAL_LIGHT, 0.94 * fade))
	for i in 7 + tier * 3:
		var angle := (hash01(i, seed) - 0.5) * 2.6
		var ray := Vector2(cos(angle) * direction, sin(angle))
		if i % 4 == 0:
			ray.x *= -0.75
		var distance := (23 + 32 * hash01(i + 21, seed)) * power
		var tip := at + ray * distance * (0.16 + 0.84 * sqrt(t)) + Vector2(0, 26 * t * t)
		var tail := tip - ray * (4 + 8 * power) * (1.0 - t)
		var hue := hot if i % 3 else edge
		for j in 4:
			var point := (tail.lerp(tip, j / 3.0) * 0.5).round() * 2.0
			px(c, point, 2 if j < 2 else 4, Color(hue if j < 3 else WHITE, fade * (0.4 + 0.2 * j)))


## Hit / critical / hurt / block burst. Sparks only; labels are drawn later.
static func impact(c: CanvasItem, kind: String, center: Vector2, t: float, seed: int) -> void:
	var crit := kind == "critical"
	var tint := RED if kind == "hurt" else (HOT if crit else (ICE if kind == "block" else WHITE))
	var fade := 1.0 - t
	if crit and t < 0.4:
		var flash := (1.0 - t / 0.4)
		var reach := 46.0 * flash + 10
		c.draw_rect(Rect2(center.x - reach, center.y - 3, reach * 2, 6).abs(), Color(WHITE, flash))
		c.draw_rect(Rect2(center.x - 3, center.y - reach * 0.75, 6, reach * 1.5).abs(), Color(WHITE, flash))
		px(c, center, 18 * flash + 6, Color(AMBER, flash))
	var sparks := 12 if crit else 8
	for i in sparks:
		var angle := i * TAU / sparks + hash01(i, seed) * 0.4
		var speed := (70.0 if crit else 52.0) * (0.7 + 0.5 * hash01(i + 17, seed))
		var at := center + Vector2.from_angle(angle) * speed * sqrt(t) + Vector2(0, 30 * t * t)
		outlined_px(c, at.round(), (6.0 if crit else 4.0) * (1.0 - t * 0.6), Color(tint if i % 2 == 0 else WHITE, fade))
	# Expanding square ring.
	var ring := 16.0 + t * (64.0 if crit else 44.0)
	for i in 12:
		var dot := center + Vector2.from_angle(i * TAU / 12) * ring
		px(c, dot.round(), 3, Color(tint, fade * 0.8))
	if kind == "block":
		for s in [-1, 1]:
			bar(c, center.x + s * 8, center.x + s * 26, center.y - 20 + 10 * t, 4, Color(ICE, fade))


## Hunt warning payoff (ironfall / prism): columns plus a floor shockwave.
static func hunt_impact(c: CanvasItem, kind: String, floor_at: Vector2, half_width: float, t: float, seed: int) -> void:
	var prism := kind == "prism"
	var tint := MINT if prism else AMBER
	var height := 340.0 if prism else 90.0
	var fade := 1.0 - t
	c.draw_rect(Rect2(floor_at.x - half_width, floor_at.y - height, half_width * 2, height), Color(tint, 0.42 * fade))
	for i in 7:
		var base := floor_at + Vector2((i - 3) * half_width * 0.3, 0)
		c.draw_line(base, base - Vector2(0, height * fade), Color(tint, fade), 4)
	var wave := half_width + 160.0 * sqrt(t)
	for s in [-1, 1]:
		for k in 4:
			var x: float = floor_at.x + s * (wave - k * 12)
			px(c, Vector2(x, floor_at.y - 4 - k * 2), 8 - k * 2, Color(WHITE if k == 0 else tint, fade * (1.0 - k * 0.2)))
	for i in 10:
		var dir := (hash01(i, seed) - 0.5) * 2.0
		var at := floor_at + Vector2(dir * half_width * 1.1 + dir * 120 * t, -(150 + 90 * hash01(i + 5, seed)) * t + 260 * t * t)
		if at.y <= floor_at.y:
			outlined_px(c, at.round(), 8 if not prism else 6, Color(Color("7b4838") if not prism else Color("9872fc"), fade))


## Boss phase change: double shock ring and a light pillar.
static func phase(c: CanvasItem, center: Vector2, t: float) -> void:
	var fade := (1.0 - t) * (1.0 - t)
	c.draw_rect(Rect2(center.x - 22 * fade, 0, 44 * fade, center.y + 151), Color(AMBER, 0.35 * fade))
	for ring in [[65.0 + t * 280.0, AMBER], [52.0 + t * 190.0, WHITE]]:
		var r: float = ring[0]
		for i in 40:
			var dot: Vector2 = center + Vector2.from_angle(i * TAU / 40) * Vector2(r, r * 0.6)
			px(c, dot.round(), 4, Color(ring[1], fade))


## Boss collapse: embers rising from the fallen silhouette.
static func boss_embers(c: CanvasItem, feet: Vector2, t: float, seed: int) -> void:
	var fade := 1.0 - t
	for i in 18:
		var x := (hash01(i, seed) - 0.5) * 220
		var rise := fposmod(hash01(i + 40, seed) + t * 1.4, 1.0)
		var at := feet + Vector2(x + 10 * sin(t * 9 + i), -40 - rise * 260)
		px(c, at.round(), 6 if i % 3 == 0 else 4, Color(HOT if i % 2 else AMBER, fade * (1.0 - rise)))


# --- Skills ----------------------------------------------------------------

## Volley: arrows rain on a zone centred on the target. half_width is screen px.
static func volley(c: CanvasItem, floor_at: Vector2, half_width: float, t: float, seed: int) -> void:
	var fade := 1.0 - t
	# Zone brackets on the floor so the strike area reads against stripes.
	for s in [-1, 1]:
		var edge: float = floor_at.x + s * half_width
		c.draw_line(Vector2(edge, floor_at.y - 22), Vector2(edge, floor_at.y + 2), Color(OUTLINE, fade), 6)
		c.draw_line(Vector2(edge, floor_at.y - 22), Vector2(edge, floor_at.y + 2), Color(AMBER, fade), 2)
		bar(c, edge, edge - s * 18, floor_at.y, 2, Color(AMBER, fade))
	# A leading strike lands on the damage tick, trailed by the rest of the rain.
	if t < 0.36:
		var brightness := 1.0 - t / 0.36
		var contact := floor_at - Vector2(0, 62)
		for i in 4:
			c.draw_line(contact - Vector2(24,310),contact, Color(HOT,brightness*(0.14+i*0.10)),22-i*6)
		impact(c, "critical", contact, t/0.36, seed)
	var count := 16
	for i in count:
		var x := floor_at.x + (hash01(i, seed) - 0.5) * 2.0 * half_width * 0.92
		var delay := hash01(i + 31, seed) * 0.42
		var local := (t - delay) / 0.3
		if local < 0.0:
			continue
		var ground := Vector2(roundf(x), floor_at.y - 2)
		if local < 1.0:
			var fall := local * local
			var tip := ground + Vector2(-26 * (1.0 - fall), -330 * (1.0 - fall))
			var forward := Vector2(0.08, 1.0).normalized()
			var tail := tip - forward * 34
			for layer in 3:
				var trail := tail - forward * (45 - layer*12)
				c.draw_line(trail,tip, Color(EMBER,0.10+0.09*layer), 15-4*layer)
			c.draw_line(tail-forward*22,tip,Color(HOT,0.68),3)
			for k in 3:
				px(c, (tail - forward * (8 + k * 10)).round(), 4 - k, Color(AMBER, 0.7 - k * 0.2))
			c.draw_line(tail, tip, OUTLINE, 4)
			c.draw_line(tail, tip, AMBER, 2)
			c.draw_line(tip - forward * 6, tip, WHITE, 3)
			for sign_x in [-1,1]:
				c.draw_line(tip+Vector2(sign_x*5,-9),tip, AMBER, 3)
			for s in [-1, 1]:
				c.draw_line(tail + Vector2(s * 3, 0), tail - forward * 7 + Vector2(s * 3, 0), HOT, 2)
		else:
			var after := clampf(local - 1.0, 0.0, 1.0)
			var stuck := 1.0 - after
			c.draw_line(ground - Vector2(3, 22), ground, Color(OUTLINE, stuck), 4)
			c.draw_line(ground - Vector2(3, 22), ground, Color(AMBER, stuck), 2)
			if after < 0.5:
				for k in 4:
					var puff := ground + Vector2((k - 1.5) * 8 * (1 + after * 2), -6 - 10 * after * (1 + k % 2))
					px(c, puff.round(), 6 - after * 6, Color(Color("d9c3a0"), 1.0 - after * 2))
	if t < 0.25:
		var f := 1.0 - t / 0.25
		bar(c, floor_at.x - half_width, floor_at.x + half_width, floor_at.y - 340, 4, Color(AMBER, 0.6 * f))


## Frost nova: ring expands along the floor from the Ranger, raising ice spikes.
static func frost(c: CanvasItem, floor_at: Vector2, radius: float, t: float, seed: int) -> void:
	var grow := 1.0 - pow(1.0 - t, 3)
	var r := radius * grow
	var fade := 1.0 - t * t
	var body := floor_at - Vector2(0, 57)
	if t < 0.2:
		var f := 1.0 - t / 0.2
		Ground.draw_pool(c,body,165,ICE,0.83*f)
	# Bright advancing rim. The light pools stay above the danger stripes.
	for side in [-1,1]:
		var edge := floor_at + Vector2(r*side,-14)
		Ground.draw_pool(c,edge,120,ICE,0.85*fade)
		for k in 3:
			var arc := PackedVector2Array()
			for j in 21:
				var theta := j*PI/20
				arc.append((floor_at + Vector2(cos(theta)*r*(1-k*0.05), -9+side*sin(theta)*(18-3*k)*grow)).round())
			c.draw_polyline(arc,Color(ICE if k==0 else DEEP_ICE,fade*(0.80-k*0.18)), 3)
	c.draw_arc(body, r*0.42, t, TAU+t, 48,Color(DEEP_ICE,fade*0.40),6)
	c.draw_arc(body, r*0.42, t, TAU+t, 48,Color(ICE,fade*0.66),2)
	# Body burst ring.
	for i in 28:
		var dot := body + Vector2.from_angle(i * TAU / 28 + t) * r * 0.42
		outlined_px(c, dot.round(), 6 if i % 4 == 0 else 4, Color(ICE if i % 2 else WHITE, fade * 0.9))
	# Floor ellipse ring.
	for i in 48:
		var angle := i * TAU / 48
		var dot := floor_at + Vector2(cos(angle) * r, sin(angle) * r * 0.08 - 2)
		px(c, dot.round(), 6 if i % 2 == 0 else 4, Color(DEEP_ICE if sin(angle) < 0 else ICE, fade * 0.85))
	# Ice spikes rise where the front has passed.
	for j in range(-6, 7):
		if j == 0:
			continue
		var off := float(j) / 6.0 * radius
		if absf(off) > r:
			continue
		var age := clampf((r - absf(off)) / (radius * 0.35), 0.0, 1.0)
		var tall := (22.0 + 42.0 * hash01(j + 6, seed)) * minf(age * 2.0, 1.0) * (1.0 - smoothstep(0.7, 1.0, t))
		var base := floor_at + Vector2(roundf(off), -2)
		var peak := base + Vector2(signf(off)*roundf(tall*0.34), -tall)
		var right := base+Vector2(11,0)
		var left := base-Vector2(11,0)
		c.draw_polygon(PackedVector2Array([left,peak,right]),PackedColorArray([Color(DEEP_ICE,fade),Color(WHITE,fade),Color(ICE,fade)]))
		c.draw_line(base,peak,Color(WHITE,fade),2)
		var steps := int(tall / 6)
		for k in steps:
			var w := maxf(2.0, 12.0 - k * 12.0 / maxf(steps, 1))
			c.draw_rect(Rect2(roundf(base.x - w * 0.5) - 2, base.y - (k + 1) * 6 - 2, roundf(w) + 4, 8), Color(OUTLINE, fade * 0.7))
		for k in steps:
			var w := maxf(2.0, 12.0 - k * 12.0 / maxf(steps, 1))
			c.draw_rect(Rect2(roundf(base.x - w * 0.5), base.y - (k + 1) * 6, roundf(w), 6), Color(WHITE if k == steps - 1 else (ICE if k % 2 else DEEP_ICE), fade))
	# Drifting frost motes.
	for i in 14:
		var a := hash01(i, seed) * TAU
		var d := r * (0.3 + 0.7 * hash01(i + 9, seed))
		var mote := body + Vector2(cos(a) * d, sin(a) * d * 0.5 - 20 * t)
		px(c, mote.round(), 3, Color(WHITE, fade * 0.8))


## Frost-bound ordinary foe: icy shards clamp the feet. `remaining` runs 1 -> 0
## over the freeze; shards thin out and crack as it ends.
static func frozen(c: CanvasItem, feet: Vector2, height: float, remaining: float, seed: int) -> void:
	var span := height * 0.42
	var alpha := clampf(0.35 + remaining, 0.0, 1.0)
	c.draw_rect(Rect2(roundf(feet.x - span), feet.y - 6, roundf(span * 2), 6), Color(ICE, 0.35 * alpha))
	for j in 7:
		var off := (float(j) / 6.0 - 0.5) * 2.0 * span
		var keep := hash01(j, seed) < 0.25 + remaining
		if not keep:
			continue
		var tall := (14.0 + 22.0 * hash01(j + 11, seed)) * (0.6 + 0.4 * remaining)
		var lean := (hash01(j + 23, seed) - 0.5) * 6
		var steps := maxi(2, int(tall / 5))
		for k in steps:
			var w := maxf(2.0, 10.0 - k * 10.0 / steps)
			var at := Vector2(roundf(feet.x + off + lean * k / steps - w * 0.5), feet.y - (k + 1) * 5)
			c.draw_rect(Rect2(at - Vector2(2, 2), Vector2(roundf(w) + 4, 9)), Color(OUTLINE, 0.7 * alpha))
		for k in steps:
			var w := maxf(2.0, 10.0 - k * 10.0 / steps)
			var at := Vector2(roundf(feet.x + off + lean * k / steps - w * 0.5), feet.y - (k + 1) * 5)
			c.draw_rect(Rect2(at, Vector2(roundf(w), 5)), Color(WHITE if k == steps - 1 else (ICE if k % 2 else DEEP_ICE), alpha))
