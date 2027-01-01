extends RefCounted
## One set of observations per simulation tick. No clocks, movement, targeting
## or damage are written back to the fight. Pause and repaint are idempotent.
const Actors := preload("res://src/presentation/side_actors.gd")
const STRIDE := {"melee_pursuer":108.0,"charging_raider":143.0,"fan_ranged":82.0}
var quick := false
var running := false
var technique := ""
var technique_age := 0
var facing := 1
# The moving draw begins one cel before the run sheet's first footfall.
var bow_stride := 0.125
var imprints: Array[Vector4] = []
var travel_dir := 1
var mobility := ""
var mobility_phase := 0.0
var mobility_span := 0.0
var recovery := false
var skid_tick := -100
var skid_from := 0.0
var skid_to := 0.0
var charge_contact := false
var wake: Array[Vector2] = []
var _origin := 0.0
var _duration := 0
var _releases := {}
var _aim := -1
var _tick := -1
var _x := INF
var _steps := {}


func sample(sim) -> void:
	if sim.tick==_tick:
		return
	_tick = sim.tick
	if sim.last_damage==_tick:
		_record_skid(sim)
	running = skid_tick!=_tick and sim.moving and sim.mobility=="" and is_finite(_x) and not is_equal_approx(_x,sim.x)
	# Lock the stance to the actual draw, not the next selected foe. Retain
	# the facing for the two release frames even when the archer runs away.
	if sim.draw_id!=0 and sim.release_tick!=_aim:
		var foe: Dictionary = sim.by_id(sim.draw_id)
		quick = not running and not foe.is_empty() and absf(foe.x-sim.x) < 71.0
		_aim = sim.release_tick
	if sim.draw_id!=0 or sim.last_shot_tick==_tick or sim.mobility!="" or _tick>sim.last_shot_tick+1:
		facing = sim.facing
	if running:
		travel_dir = 1 if sim.x>_x else -1
		var previous := bow_stride
		bow_stride += clampf((sim.x-_x)*2.0*facing,-24,24)/146.0
		_footfall(previous)
	_mobility(sim)
	_x = sim.x
	if sim.last_shot_tick==_tick:
		# Later changes of stance cannot bend a shot that is already flying.
		var in_flight := {}
		for arrow in sim.arrows:
			if arrow.generation==0 and not arrow.get("redirect",false) and _releases.has(arrow.start):
				in_flight[arrow.start] = _releases[arrow.start]
		_releases = in_flight
		_releases[_tick] = Actors.release_offset(quick,running,bow_stride)
	technique = ""
	for fx in sim.effects:
		var age: int = sim.tick-fx.start
		if fx.kind not in ["volley","frost"] or age>=6:
			continue
		# Preserve the pull, the release and the first follow-through frame.
		if sim.draw_id!=0 and sim.release_tick-sim.tick<=2:
			break
		if sim.tick-sim.last_shot_tick<=1:
			break
		if running and fx.kind=="frost" and age>2:
			break
		technique = fx.kind
		var span := 3 if running and fx.kind=="frost" else 6
		if sim.draw_id!=0:
			span = clampi(sim.release_tick-fx.start-2,1,span)
		technique_age = mini(5,age*6/span)
	_sample_foes(sim)


# Each wake point stores its real lane position and its pose at that tick.
# At an arena edge a stalled dash lands immediately and leaves no long tail.
# The same boot meets the ground on run frames 1 and 5, and on
# running-draw frames 2 and 6. A change of aim reverses the cycle.
# Store the world pixel at contact, including the fraction of this tick
# before it landed. A paused frame or a camera move never adds a track.
func _footfall(previous: float) -> void:
	var a := (previous-0.25)*2.0
	var b := (bow_stride-0.25)*2.0
	var crossing := ceilf(b) if b<a else floorf(b)
	if (a-crossing)*(b-crossing)>0.0 or is_equal_approx(a,crossing):
		return
	var pivot := _x*2.0+(crossing-a)*73.0*facing
	var x := roundf(pivot+8.0*facing)
	var y := -2.0 if posmod(int(crossing),2) else 2.0
	if not imprints.is_empty() and absf(imprints.back().x-x)<15.0:
		return
	if imprints.size()>=14:
		imprints.pop_front()
	imprints.append(Vector4(x,y,_tick,facing))


func _mobility(sim) -> void:
	recovery = mobility=="dodge" and sim.mobility==""
	if sim.mobility.is_empty():
		wake.clear()
		mobility = ""
		return
	if mobility!=sim.mobility:
		mobility = sim.mobility
		_duration = sim.motion_left+1
		_origin = _x if is_finite(_x) else sim.x
		wake.clear()
	elif is_equal_approx(_x,sim.x):
		if mobility=="dash":
			mobility_phase = 1.0
		else:
			mobility_phase = 1.0-float(sim.motion_left)/maxi(1,_duration-1)
		mobility_span = 0
		wake.clear()
		return
	else:
		wake.push_front(Vector2(_x,mobility_phase))
		if wake.size()>3:
			wake.pop_back()
	mobility_phase = 1.0-float(sim.motion_left)/maxi(1,_duration-1)
	mobility_span = absf(sim.x-_origin)*2.0


func grip(start: int) -> Vector2:
	return _releases.get(start,Vector2(55,81))


func _record_skid(sim) -> void:
	# Damage is recorded at contact, before knockback is clamped to the wall.
	for fx: Dictionary in sim.effects:
		if fx.start!=sim.tick or fx.kind!="hurt" or fx.label=="Silenced":
			continue
		if absf(sim.x-fx.x)>=1.0:
			skid_tick = sim.tick
			skid_from = fx.x
			skid_to = sim.x
		break


func _sample_foes(sim) -> void:
	var alive := {}
	charge_contact = false
	for foe: Dictionary in sim.foes:
		var step: Dictionary = _steps.get(foe.id,{})
		var previous: float = step.get("x",foe.x)
		var delta := 2.0 * absf(foe.x-previous)
		var walking: bool = foe.moving and delta>0.0
		var travelled := float(step.get("distance",0.0)) + (delta if walking else 0.0)
		var charging: bool = foe.get("charge_end",0)>_tick
		var hit: bool = charging and foe.get("hit",false)
		if not (walking or charging) or delta>sim.CHARGE_STEP*2.0:
			previous = foe.x
		elif hit and not step.get("hit",false):
			# The first frame of contact must already show the tusks in
			# reach. Keep the rest of the step as follow-through.
			var reach: float = sim.CHARGE_RADIUS-0.5
			previous = clampf(previous,sim.x-reach,sim.x+reach)
			charge_contact = true
		alive[foe.id] = {"x":foe.x, "previous":previous, "hit":hit, "walk":walking, "distance":travelled}
	_steps = alive


func foe_x(foe: Dictionary, fraction: float) -> float:
	var step: Dictionary = _steps.get(foe.id,{})
	return lerpf(step.get("previous",foe.x), foe.x, fraction)


func advancing(id: int) -> bool:
	return bool(_steps.get(id,{}).get("walk",false))


func clock(foe: Dictionary) -> float:
	var distance: float = _steps.get(foe.id,{}).get("distance",0.0)
	return distance/203.0 if foe.boss else 0.4*distance/float(STRIDE[foe.kind])
