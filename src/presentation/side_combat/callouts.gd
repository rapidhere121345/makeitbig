extends RefCounted
## Reserve space for actors and their life bars before placing any number.
## A damage amount and its largest simultaneous group occupy a single line.
const Count := preload("res://src/presentation/count_text.gd")
const Notation := preload("res://src/presentation/spire/notation.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Fx := preload("res://src/presentation/side_combat_fx.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const Crests := preload("res://src/presentation/art/road_crests.gd")
const INK := Color("0b0e1a")
const WHITE := Color("fff5da")
const GOLD := Color("ffd271")
const JADE := Color("75ffdd")
const SCARLET := Color("ff7966")
const ICE := Color("baecff")
const LIMIT := Rect2(5,90,1270,392)
var blocked: Array[Rect2] = []
var plates := {}
var _bars: Array[Dictionary] = []
var flanks := {}
var _sky := 0.0
var _boss := Vector2.INF
var _busy := false


func begin(report: bool, hero: Vector2) -> void:
	_sky = 228.0 if report else 99.0
	_busy = report
	_boss = Vector2.INF
	plates.clear()
	flanks.clear()
	blocked.clear()
	_bars.clear()
	blocked.append(Rect2(hero-Vector2(46,121),Vector2(92,121)))


func reserve_guardian(feet: Vector2) -> void:
	_boss = feet
	blocked.append(Rect2(feet-Vector2(140,293),Vector2(280,294)))


func actor(foe: Dictionary, feet: Vector2, height: float, selected: bool, marked: bool,
		shielded: bool, tick: int) -> void:
	if foe.boss:
		reserve_guardian(feet)
		return
	if feet.x<-36 or feet.x>1316:
		return
	var top := roundf(height*(1.35 if foe.kind=="charging_raider" else 1.12))
	var pivot := feet-Vector2(0,top)
	blocked.append(Rect2(pivot-Vector2(height*0.45,0),Vector2(height*0.9,top)))
	var warning: bool = foe.until>tick or (foe.charge_end>tick and not foe.hit)
	_bars.append({"id":foe.id,"kind":foe.kind, "top":pivot, "width":98 if foe.elite else 74,
		"strong":foe.elite,"ratio":float(foe.hp)/maxf(1.0,float(foe.max)),
		"selected":selected,"marked":marked,"shield":shielded,
		"warning":warning,"flash":foe.flash>tick})


# The crop for bodies is deliberately wider than the playfield. Indicate
# a foe as soon as its life bar vanishes, even with the tail still in view.
func approach(foe: Dictionary, x: float, selected: bool, tick: int) -> void:
	var edge := 105.0 if foe.boss else 36.0
	if x >= -edge and x <= 1280+edge:
		return
	var side := -1 if x<0 else 1
	var group: Dictionary = flanks.get(side,{"urgent":false,"aim":false})
	group.urgent = group.urgent or foe.until>tick or (foe.charge_end>tick and not foe.hit)
	group.aim = group.aim or selected
	flanks[side] = group


# A displaced plate remains a reliable way to reach an obscured enemy.
# Save the final positions, including the spaces occupied by crests and tells.
func plate_at(point: Vector2) -> int:
	for bar in _bars:
		if bar.has("slot") and bar.slot.has_point(point):
			return bar.id
	return 0


func arrange_bars() -> void:
	# Bringing a hunter forward must never move its plate under the pointer.
	_bars.sort_custom(func(a,b):return a.id<b.id)
	for bar in _bars:
		var slot := Vector2(bar.width+24,32)
		var rect := place(bar.top-Vector2(0,23),slot)
		plates[bar.id] = (rect.get_center()+Vector2(0,5)).round()
		bar.slot = rect


func bars(c: CanvasItem, hovered := 0) -> void:
	for side: int in flanks:
		var slot := place(Vector2(640+605*side,402),Vector2(60,40))
		_flank(c,slot.get_center(),side,flanks[side])
	arrange_bars()
	for bar in _bars:
		var at: Vector2 = plates[bar.id]
		var width := int(bar.width)-14
		var line := at+Vector2(9,0)
		Fx.enemy_vitals(c,line,width,bar.ratio,bar.strong,bar.selected,bar.flash)
		Crests.draw(c,bar.kind,line+Vector2(-width/2-13,1))
		if bar.id==hovered:
			for side in [-1,1]:
				var pin := at+Vector2(side*(width/2+16),4)
				c.draw_rect(Rect2(pin-Vector2(2,7),Vector2(5,16)),INK)
				c.draw_rect(Rect2(pin-Vector2(1,5),Vector2(3,12)),WHITE)
				for y in [-5,5]:
					c.draw_rect(Rect2(pin+Vector2(-4 if side>0 else 0,y),Vector2(5,2)),ICE)
		if bar.shield:
			c.draw_rect(Rect2(line.x-width/2,line.y,width,2),ICE)
		var tip := at-Vector2(0,10)
		if bar.selected:
			_aim(c,tip,JADE if bar.marked else GOLD)
		if bar.warning:
			_alert(c,tip+Vector2(21 if bar.selected else 0,0))


# Use a horizontal barb at the edge of the road. A gold tip keeps the
# current target distinct even when the attackers change sides.
static func _flank(c: CanvasItem, at: Vector2, side: int, group: Dictionary) -> void:
	var tip := (at+Vector2(23*side,0)).round()
	var color := GOLD if group.aim else SCARLET
	Gleam.glow(c,at,70,Color("090a1fc0"))
	for offset in [0,14]:
		var p := tip-Vector2(offset*side,0)
		if group.urgent and offset==14:
			_alert(c,p-Vector2(18*side,0))
			continue
		for width in [10,5,2]:
			var ink := INK if width==10 else (color if width==5 else WHITE)
			var span := 14 if offset==0 else 9
			var top := Vector2(-span*side,-span)
			var low := Vector2(-span*side,span)
			c.draw_polyline(PackedVector2Array([p+top,p,p+low]),ink,width)


static func _aim(c: CanvasItem, tip: Vector2, hue: Color) -> void:
	# A solid, pointed cuff above the selected life bar.
	for i in 10:
		var w := 10-i
		var spot := tip+Vector2(0,i-4)
		c.draw_rect(Rect2(spot.x-w,spot.y,2*w+1,1),INK)
		if w>=3 and i>=1:
			c.draw_rect(Rect2(spot.x-w+2,spot.y,2*w-3,1),hue if i<5 else hue.darkened(0.27))
	c.draw_rect(Rect2(tip.x-5,tip.y-2,11,1),WHITE)
	c.draw_rect(Rect2(tip.x-1,tip.y,3,1),INK)


func range_cue(c: CanvasItem, at: Vector2, east: bool, remaining: int) -> void:
	var text := c.tr("Too Far")
	var font := Shell.data_font()
	var width := ceili(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x)
	var color := Color(GOLD,minf(1.,remaining/6.0))
	var slot := place(at-Vector2(0,39),Vector2(width+40,27))
	var y := slot.get_center().y
	var dir := 1 if east else -1
	var x := slot.position.x+7 if east else slot.end.x-7-width
	_type(c,font,text,Vector2(x,y),20,width,color)
	var center := Vector2(slot.end.x-16 if east else slot.position.x+16,y).round()
	for i in 2:
		for offset in range(-6,7):
			var p := center+Vector2((i*7-1-absi(offset))*dir,offset)
			c.draw_rect(Rect2(p-Vector2(1,1),Vector2(5,3)),Color(INK,color.a))
		for offset in range(-5,6):
			var p := center+Vector2((i*7-1-absi(offset))*dir,offset)
			c.draw_rect(Rect2(p,Vector2(3,1)),color)


static func _alert(c: CanvasItem, p: Vector2) -> void:
	for y in range(-9,8):
		var w := 9-absi(y)
		c.draw_rect(Rect2(p.x-w,p.y+y,w*2+1,1),INK)
		if w>=2:
			c.draw_rect(Rect2(p.x-w+2,p.y+y,w*2-3,1),Color("d32b24"))
	c.draw_rect(Rect2(p.x-1,p.y-5,3,6),WHITE)
	c.draw_rect(Rect2(p.x-1,p.y+2,3,2),WHITE)


func _fits(rect: Rect2) -> bool:
	for other in blocked:
		if other.intersects(rect):
			return false
	return true


# Try the requested column first. The fallback columns are for overlapping
# packs or a full report. No search depends on arrow count or damage scale.
func place(center: Vector2, size: Vector2) -> Rect2:
	var lower := LIMIT.position.x
	var upper := LIMIT.end.x-size.x
	var origin := Vector2(clampf(center.x-size.x*0.5,lower,upper),
		clampf(center.y-size.y*0.5,_sky,LIMIT.end.y-size.y)).round()
	var area := Rect2(origin,size)
	var inward := 1 if center.x<640 else -1
	for lane in [0,inward,-inward,2*inward,-2*inward,3*inward]:
		area.position.x = clampf(origin.x+lane*(size.x+5.0),lower,upper)
		for level in 8:
			area.position.y = maxf(_sky,origin.y-level*(size.y+1))
			if _fits(area):
				blocked.append(area)
				return area
			if area.position.y==_sky:
				break
	area.position = origin
	blocked.append(area)
	return area


static func compact(digits: String, limit := 7) -> String:
	if digits.length()<=3 or not digits.is_valid_int():
		return digits
	if digits[0] in ["-","+"]:
		return digits[0]+compact(digits.substr(1),limit)
	if digits.length()>limit:
		return digits[0]+"."+digits.substr(1,2)+"e"+str(digits.length()-1)
	var result := digits
	for i in range(digits.length()-3,0,-3):
		result = result.insert(i,",")
	return result


func cast(c: CanvasItem, term: String, center: Vector2, hue: Color) -> void:
	if center.x<-120 or center.x>1400:
		return
	var entry := Notation.compose(term,26)
	var rect := place(center,Vector2(entry.width+14,39))
	entry.paint(c,Vector2(rect.position.x+7,rect.get_center().y),hue,6)


## A larger group can give the same impact more weight mid-flight.
## Fixed steps settle between bursts and bound both type and drawing cost.
static func impact_size(count: int) -> int:
	if count>=512: return 44
	if count>=128: return 40
	if count>=32: return 36
	if count>=8: return 32
	return 26 if count>=2 else 24


static func critical_size(count: int) -> int:
	return maxi(28,impact_size(count)+2)


static func group_size(count: int) -> int:
	return 24 if count>=32 else 22 if count>=8 else 20


static func _total(value: String) -> String:
	if value.length()>(4 if Locale.current()=="zh_CN" else 7) and value.is_valid_int() and value[0] not in ["-","+"]:
		return Count.compact(float(value))
	return compact(value)


func show(c: CanvasItem, value: String, center: Vector2, tint: Color, count := 1,
		critical := false, incoming := false) -> void:
	if value.is_empty() or center.x<-120 or center.x>1400 or tint.a<0.03:
		return
	var label := _total(value)
	var injury := incoming and label.begins_with("-")
	if injury:
		label = "−" + label.substr(1)
	var group := _total(str(count)) if count>=2 else ""
	var font := Shell.data_font()
	var points := (26 if injury else 22) if incoming else impact_size(count)
	if critical:
		points = 28 if incoming else critical_size(count)
	var size := group_size(count)
	var w := ceili(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x)
	var suffix := ceili(font.get_string_size(group,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	var width := w+(suffix+37 if suffix else 0)+(18 if critical else 0)+12
	var accent := count>=8
	var rect := place(center,Vector2(width,points+12 if accent else points+7))
	var y := roundf(rect.get_center().y)
	var x := rect.position.x+6
	if accent:
		_streak(c,Vector2(x,y),w+(18 if critical else 0),points,Color(GOLD if critical else JADE,tint.a))
	draw_amount(c,Vector2(x,y),label,w,points,tint,critical)
	if suffix>0:
		draw_bundle(c,Vector2(x+w+(24 if critical else 6),y),group,suffix,tint.a,size)


static func _streak(c: CanvasItem, at: Vector2, width: int, points: int, color: Color) -> void:
	var center := at+Vector2(floori(width/2.0),0)
	Gleam.draw(c,Gleam.LAMP,center,width*1.68,points*1.62,Color(INK,color.a*0.85))
	var line := at+Vector2(0,roundf(points*0.48))
	var n := 1 if points<36 else 2 if points<40 else 3
	c.draw_rect(Rect2(line.x-1,line.y-1,width+6,3),Color(INK,color.a))
	c.draw_rect(Rect2(line.x,line.y,width+4,1),color)
	var end := line+Vector2(width,0)
	for i in n:
		var point := end-Vector2(10*i,0)
		c.draw_colored_polygon(PackedVector2Array([point+Vector2(-3,-3),point+Vector2(4,0),
			point+Vector2(-3,3),point+Vector2(-1,0)]),color)
	Gleam.star(c,end,11,color)


static func draw_amount(c: CanvasItem, at: Vector2, value: String, width: int, points: int,
		tint: Color, critical: bool) -> void:
	if critical:
		Gleam.star(c,at+Vector2(7,0),21,Color(GOLD,tint.a))
		at.x += 18
	_type(c,Shell.data_font(),value,at,points,width,tint)


# A group is already included in the damage total. Pair it with the
# same three shafts used in flight, never a multiplication sign.
static func draw_bundle(c: CanvasItem, at: Vector2, value: String, width: int, alpha: float, points := 20) -> void:
	var shadow := Color(INK,alpha*0.9)
	var jade := Color(JADE,alpha)
	var dim := Color("43bbbe",alpha)
	var half := points/2+1
	c.draw_rect(Rect2(at.x,at.y-half,width+31,2*half),shadow)
	for border in [-1,1]:
		c.draw_rect(Rect2(at.x+2,at.y+half*border-(1 if border<0 else 0),width+27,1),dim)
	draw_shafts(c,at,alpha)
	_type(c,Shell.data_font(),value,at+Vector2(25,0),points,width,jade)


static func draw_shafts(c: CanvasItem, at: Vector2, alpha: float) -> void:
	var jade := Color(JADE,alpha)
	var dim := Color("43bbbe",alpha)
	for row in [-1,0,1]:
		var head := at+Vector2(21 if row==0 else 17,row*6-1)
		var color := jade if row==0 else dim
		c.draw_rect(Rect2(head.x-12,head.y,13,2),color)
		c.draw_rect(Rect2(head.x-3,head.y-1,3,4),color)
		c.draw_rect(Rect2(head.x-4,head.y-2,2,6),color)


static func _type(c: CanvasItem, font: Font, value: String, at: Vector2, points: int,
		width: int, hue: Color) -> void:
	var line := at+Vector2(0,roundf((font.get_ascent(points)-font.get_descent(points))*0.5)-1)
	c.draw_string_outline(font,line,value,HORIZONTAL_ALIGNMENT_LEFT,width+3,points,6,Color(INK,hue.a))
	c.draw_string(font,line,value,HORIZONTAL_ALIGNMENT_LEFT,width+3,points,hue)


func foe_anchor(point: Vector2) -> Vector2:
	if _boss!=Vector2.INF and _busy:
		var side := 1 if _boss.x>=640.0 else -1
		if _boss.x>933 or _boss.x<347:
			side *= -1
		return Vector2(_boss.x+side*229.0,267)
	return point


func reading(c: CanvasItem, fx: Dictionary, x: float, floor_y: int, tick: int, spire: bool) -> void:
	var kind := String(fx.kind)
	# The Spire has permanent life. Its ward and silence cues report
	# actual sequence changes without a second floating life label.
	if spire and (kind in ["hit","critical"] or fx.get("label","")=="Immortal"):
		return
	var label := String(fx.get("label",""))
	if kind=="block":
		label = Locale.text("Blocked")
	if label.is_empty():
		return
	var t := clampf((tick-int(fx.start))/float(fx.life),0.0,1.0)
	var alpha := 1.0-smoothstep(0.54,1.0,t)
	var p := Vector2(x,floor_y)
	if kind in ["hurt","heal","boost"]:
		var ink := GOLD if kind=="boost" else JADE
		if kind=="hurt" and label!="Immortal":
			ink = SCARLET
			# Hurt lasts just 18 ticks. Hold its shorter reading through tick 13.
			alpha = 1.0 - smoothstep(0.74, 1.0, t)
		if label in ["Immortal","Silenced","Frost ready","Volley ready"]:
			label = Locale.text(label)
		show(c,label,p-Vector2(0,145+28*t),Color(ink,alpha),1,false,true)
		return
	var critical := kind=="critical"
	var slot: Vector2 = plates.get(fx.get("target_id",0),p-Vector2(0,148))
	var at := slot-Vector2(0,45+34*t)
	if _boss!=Vector2.INF:
		at = foe_anchor(Vector2(x,128))-Vector2(0,12*t)
	if critical:
		at.y -= 15
	var tint := GOLD if critical else (ICE if kind=="block" else WHITE)
	show(c,label,at,Color(tint,alpha),int(fx.get("group",1)),critical)
