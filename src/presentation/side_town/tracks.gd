extends RefCounted
## The camera and the marks share the pavement's grid. Sampling the distance
## crossed keeps a boot planted when a frame spans more than one contact.
const STRIDE := 136.0
const STEP := STRIDE * 0.5
const LIFE := 1.85
const LIMIT := 10
var _steps: Dictionary[String, Vector2] = {}
var _pause := 0.0
var distance := 0.0
var _marks: Array[Vector4] = []


func reset() -> void:
	distance = 0.0
	_marks.clear()
	_steps.clear()
	_pause = 0.0


# Residents make room for a conversation only after the player stops.
# Keep the authored stop (and its interaction radius) fixed.
func make_room(stops: Array, hero_x: float, facing: int, walking: bool, delta: float, gap: float) -> bool:
	_pause = 0.0 if walking else _pause+delta
	if _steps.is_empty() and _pause<0.16:
		return false
	var changed := false
	for stop: Dictionary in stops:
		var id := String(stop.id)
		if not id.begins_with("npc:"):
			continue
		var dx := float(stop.x)-hero_x
		var step := offset(id)
		var goal := 0.0
		if absf(dx)<gap:
			if _pause>=0.16:
				goal = _clearance(dx, facing, gap)
			else:
				goal = step.x
		var next := move_toward(step.x,goal,delta*174.0)
		var lift := -3.0*absf(sin(PI*next/30.0)) if next!=goal else 0.0
		var pose := Vector2(next,lift)
		if pose==step:
			continue
		changed = true
		if pose==Vector2.ZERO:
			_steps.erase(id)
		else:
			_steps[id] = pose
	return changed


static func _clearance(dx: float, facing: int, gap: float) -> float:
	return (signf(dx) if absf(dx)>1.0 else float(facing))*gap-dx


# The close shot starts after the resident has stepped out of the way.
# It must also work if Talk and the final step arrive on the same frame.
func take_place(id: String, dx: float, facing: int, gap: float) -> void:
	if absf(dx) < gap:
		_steps[id] = Vector2(_clearance(dx, facing, gap), 0)
	else:
		_steps.erase(id)


func offset(id: String) -> Vector2:
	return _steps.get(id,Vector2.ZERO)


func advance(start: float, end: float, now: float) -> void:
	var path := absf(end-start)
	if path <= 0:
		return
	var dir := signf(end-start)
	var next := distance+path
	var stop := floori(next/STEP)
	var first := maxi(floori(distance/STEP)+1,stop-LIMIT+1)
	for i in range(first,stop+1):
		var center := end - dir*(next - i*STEP)
		if _marks.size() >= LIMIT:
			_marks.pop_front()
		_marks.append(Vector4(roundf(center+dir*22),522+i%2*3,now,dir))
	distance = next


func walk_clock() -> float:
	return distance*(4.0/9.0)/STRIDE


func draw(c: CanvasItem, scroll: float, now: float) -> void:
	for boot in _marks:
		var age := now-boot.z
		var p := Vector2(boot.x-roundf(scroll),boot.y)
		if age > LIFE or p.x < -50 or p.x > 1330:
			continue
		var weight := (1.0-age/LIFE)
		var dir := boot.w
		var sole := Color("152542",0.52*weight)
		c.draw_rect(Rect2(p-Vector2(6,1),Vector2(13,3)),sole)
		c.draw_rect(Rect2(p+Vector2(-dir*8-2,0),Vector2(4,3)),sole)
		c.draw_rect(Rect2(p+Vector2(-4,2),Vector2(10,1)),Color("c6e7ff",0.42*weight))
		if age > 0.35:
			continue
		for i in 6:
			var u := clampf(age*(3.0+i*0.2),0.0,1.0)
			var dx := dir*(5.0-u*(8.0+(i*7)%25))
			var dy := -(i*2+4)*4.0*u*(1.0-u)
			var point := (p+Vector2(dx,dy)).round()
			c.draw_rect(Rect2(point,Vector2(3,2)),Color("b7e0ff",0.88*(1.0-u)))
