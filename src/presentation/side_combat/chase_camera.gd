extends RefCounted
## Follow a single run with two damped steps. Sample on the fixed combat clock
## so a slow frame, pause or high refresh rate cannot change the framing.
## A world unit is two screen pixels. Only the final view is rounded.

const RESPONSE := 0.41
const MAX_TRAVEL := 40.0
var _tick := -1
var _last_x := INF
var _from_x := 0.0
var _lead := 0.0
var _previous := 0.0
var _left := 0.0


func sample(sim, desired: float) -> void:
	if sim.tick == _tick:
		return
	var joined: bool = sim.tick == _tick+1 and absf(_last_x - sim.x) <= MAX_TRAVEL
	_tick = sim.tick
	if not joined:
		_lead = desired
		_previous = desired
		_left = desired
		_from_x = sim.x
	else:
		_previous = _left
		_lead = lerpf(_lead,desired,RESPONSE)
		_left = lerpf(_left,_lead,RESPONSE)
		_from_x = _safe_start(sim,_last_x)
	_last_x = sim.x


func left(fraction: float) -> float:
	return roundf(lerpf(_previous,_left,fraction))


func ranger(fraction: float) -> float:
	return lerpf(_from_x,_last_x,fraction)


# Never put the feet on the opposite side of a warning from the actual
# collision test. At most the completed step is shown. An actual hit, release,
# or technique needs its own contact position immediately.
func _safe_start(sim, start: float) -> float:
	if is_equal_approx(sim.x,start) or sim.last_damage==sim.tick or sim.last_shot_tick==sim.tick:
		return sim.x
	for effect: Dictionary in sim.effects:
		if effect.start!=sim.tick:
			continue
		if effect.kind in ["frost","volley"]:
			return sim.x
		if effect.has("attack"):
			start = limit_step(start,sim.x,Vector2(effect.x-effect.radius,effect.x+effect.radius))
	for strike: Dictionary in sim.attacks:
		if strike.start<=sim.tick:
			start = limit_step(start,sim.x,sim.strike_bounds(strike))
	for foe: Dictionary in sim.foes:
		if foe.get("charge_end",0)>sim.tick:
			start = limit_step(start,sim.x,sim.charge_bounds(foe))
			# The charge begins a tick before its first displacement.
			# A dodge out of the body on that tick must already look clear.
			if foe.until==sim.tick and absf(foe.x-sim.x)>=sim.CHARGE_RADIUS:
				var reach: float = sim.CHARGE_RADIUS-0.5
				start = limit_step(start,sim.x,Vector2(foe.x-reach,foe.x+reach))
	return start


static func limit_step(start: float, current: float, bounds: Vector2) -> float:
	if not is_finite(bounds.x):
		return start
	if current < bounds.x:
		return minf(start,maxf(current,bounds.x-0.5))
	if current > bounds.y:
		return maxf(start,minf(current,bounds.y+0.5))
	return clampf(start,bounds.x,bounds.y)
