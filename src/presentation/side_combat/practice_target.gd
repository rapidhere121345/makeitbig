extends RefCounted
## A practice shot hits the same straw round the Ranger will see at
## Iven's. Remember the latest three shafts, even when a render is skipped.
const Art := preload("res://src/presentation/side_art.gd")
const Flight := preload("flight.gd")
const Gleam := preload("gleam.gd")
const FOOT_TO_EYE := 63
const SHAFT_LIMIT := 3
const JADE := Color("80ffe0")
const GOLD := Color("ffdd8b")
const IVORY := Color("fffee6")
const INK := Color("141429")
var _shafts: Array[Vector3i] = []
var _landed := -99
var _direction := 1
var _returned := false


func observe(effects: Array, tick: int) -> void:
	for effect: Dictionary in effects:
		if effect.get("burst_tick",-1)!=tick or effect.kind not in ["hit","critical"]:
			continue
		_landed = tick
		_direction = effect.direction
		_returned = effect.follow_up
		if _shafts.size()==SHAFT_LIMIT:
			_shafts.pop_front()
		var kind := Flight.CHAIN if _returned else Flight.CRITICAL if effect.kind=="critical" else Flight.ARROW
		_shafts.append(Vector3i(tick,_direction,kind))


func draw(c: CanvasItem, feet: Vector2, tick: int, hovered: bool, in_reach: bool) -> void:
	var age := tick-_landed
	var recoil := roundf(4.0*sin(age*1.07)*maxf(0,1.0-age/9.0))*_direction
	var eye := feet+Vector2(recoil,-FOOT_TO_EYE)
	# In the 512 cell the pin is at (262,215) and the stand ends at row 477.
	# Tip the round about its base so the feet stay planted during recoil.
	c.draw_set_transform(feet,recoil/FOOT_TO_EYE)
	Art.stand(c,Art.STOPS.find("training"),-1,0,122)
	c.draw_set_transform(Vector2.ZERO)
	for i in _shafts.size():
		var shot := _shafts[i]
		var offset := _shafts.size()-1-i
		var lift := -1 if offset==1 else 1 if offset==2 else 0
		var vibration := sin((tick-shot.x)*1.4)*maxf(0,1.0-(tick-shot.x)/12.0)*.21
		var heading := Vector2(shot.y,.12-lift*.21+vibration).normalized()
		var point := eye+Vector2(4*shot.y,7*lift)
		Flight.stamp(c,shot.z,point+Vector2(0,3),heading,1.58,Color("15132db8"))
		Flight.stamp(c,shot.z,point,heading,1.58)
	if age<17:
		_snow(c,feet,age)
	if _shafts.is_empty() or (hovered and not in_reach):
		var tone := JADE if in_reach else GOLD
		_sight(c,eye,tick,tone,hovered)
	if _shafts.is_empty():
		Gleam.star(c,eye,14+sin(tick*.16)*4,IVORY)


func _sight(c: CanvasItem, eye: Vector2, tick: int, hue: Color, hovered: bool) -> void:
	var distance := 39 if hovered and _shafts.is_empty() else 54 if not _shafts.is_empty() else 45+roundi(sin(tick*.13)*3)
	for direction in [-1,1]:
		var pin := eye+Vector2(distance*direction,0)
		for i in 9:
			var dot := (pin+Vector2(direction*i,0)).round()
			var h := mini(i+1,6)
			c.draw_rect(Rect2(dot.x-1,dot.y-h-1,3,2*h+3),INK)
		for i in 7:
			var dot := (pin+Vector2(direction*(i+1),0)).round()
			var h := mini(i,4)
			c.draw_rect(Rect2(dot.x,dot.y-h,1,2*h+1),IVORY if i<3 else hue)


func _snow(c: CanvasItem, feet: Vector2, age: int) -> void:
	var u := age/17.0
	var color := Color(IVORY,1-u*u)
	for i in 11:
		var lift := 8+(i*19)%24
		var drift := (i-5)*6*u
		var dot := feet+Vector2((i-5)*4+drift+_direction*u*10,-96-lift*4*u*(1-u)+26*u*u)
		c.draw_rect(Rect2(dot.round(),Vector2.ONE*(3-i%2)),color)
	if age<9:
		Gleam.glow(c,feet-Vector2(0,FOOT_TO_EYE),95+age*5,Color(JADE if _returned else GOLD,.55-age*.06))
