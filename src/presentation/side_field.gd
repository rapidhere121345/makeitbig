extends Control
## Scrolling field. Draw coordinates are in the fixed 1280 × 720 combat stage.
const Target := preload("res://src/presentation/side_combat/practice_target.gd")
const Colossus := preload("res://src/presentation/side_combat/colossus_strikes.gd")
const Splinters := preload("res://src/presentation/side_combat/splinters.gd")
const Flight := preload("res://src/presentation/side_combat/flight.gd")
const Callouts := preload("res://src/presentation/side_combat/callouts.gd")
const MotionFx := preload("res://src/presentation/side_combat/movement_vfx.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Footwork := preload("res://src/presentation/side_combat/footwork.gd")
const Regalia := preload("res://src/presentation/proof_regalia.gd")
const Socket := preload("res://src/presentation/side_combat/flow_socket.gd")
const Wings := preload("res://src/presentation/side_combat/summit_wings.gd")
const SpireMagic := preload("res://src/presentation/side_combat/spire_magic.gd")
const Guardian := preload("res://src/presentation/spire_guardian.gd")
const Spent := preload("res://src/presentation/side_combat/spent_shrine.gd")
const Omens := preload("res://src/presentation/side_combat/omens.gd")
const Threats := preload("res://src/presentation/side_combat/threats.gd")
const Sites := preload("res://src/presentation/art/guardian_sites.gd")
const Trial := preload("res://src/presentation/side_terrain/trial_landscape.gd")
const Landscape := preload("res://src/presentation/side_terrain/landscape.gd")
const Surface := preload("res://src/presentation/road_surface.gd")
const Art := preload("res://src/presentation/side_art.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const Watch := preload("res://src/presentation/side_combat/threshold_watch.gd")
const Meridian := preload("res://src/presentation/side_combat/meridian.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Fx := preload("res://src/presentation/side_combat_fx.gd")
const Rules := preload("res://src/content/ranger_skill_rules.gd")
const FLOOR_Y := 515
const AMBER := Color("ffd58c")
const MINT := Color("70fbd4")
var battle
var _wayside_feet := {}
var _threats := Threats.new()
var _readings := Callouts.new()
var _paths := Flight.ReturnPaths.new()
var _report := false
var _motion := Footwork.new()
var _camera := preload("res://src/presentation/side_combat/chase_camera.gd").new()
var _silhouettes: Array[Actors.Silhouette] = []
var _wings: Wings
var _setting_x := INF
var _trial: Trial
var _landscape: Landscape
var _arrival: Landscape
var camera_left := 0.0
var death_time := 0.0
var _fraction := 1.0
var _step_tick := -1
var _hero_x := 0.0
var _guardian_x := INF
var _awakening_tick := -1
var _range_id := 0
var _range_until := 0
var _hovered := 0
var _hover_started := -1
var _practice: Target
var _secured_tick := -100
var _secured_count := 0


func show_secured_gear(count: int) -> void:
	_secured_tick = battle.tick
	_secured_count = count


func begin_drill() -> void:
	_practice = Target.new()


func set_report_visible(value: bool) -> void:
	_report = value
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE if battle.auto else Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = Art.light(battle.room.layout_id)
	var place: String = battle.spire.id if battle.spire!=null else battle.site
	if place=="zero":
		_wings = Wings.new()
	if place in Sites.HALLS:
		_trial = Trial.new(place,Vector2(battle.EDGE,battle.right_edge)*2.0)
		material.set_shader_parameter("sky",Sites.sky(place))
		material.set_shader_parameter("key",Sites.light(place))
		add_child(_trial)
	else:
		_landscape = Landscape.new()
		_arrival = Landscape.new()
		add_child(_landscape)
		add_child(_arrival)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _process(delta: float) -> void:
	if not battle.auto and get_viewport().gui_get_hovered_control()==self:
		_update_sight(get_local_mouse_position())
	elif _hovered!=0:
		_hovered = 0
		_hover_started = -1
		queue_redraw()
	if battle.outcome == "defeat" and death_time < 0.65:
		death_time += delta
		queue_redraw()

# More than one simulation tick may elapse between rendered frames.
# Capture release poses and footsteps even on those skipped frames.
func observe_tick() -> void:
	if battle.tick==_step_tick:
		return
	_motion.sample(battle)
	if _practice!=null:
		_practice.observe(battle.effects,battle.tick)
	var road = battle.expedition
	if road!=null and is_finite(road.shrine_x) and not _wayside_feet.has(road.cleared):
		# Find space only at first sight, even on ticks between rendered frames.
		# Picking up an adjacent item must never shift the shrine or its remains.
		_wayside_feet[road.cleared] = Omens.clearance(road.shrine_x,battle.drops)
	if _wings!=null and battle.spire!=null:
		_wings.sample(battle.spire.ledger.peak.depth,battle.tick)
		if battle.outcome=="victory" and not is_finite(_setting_x):
			var to_left: bool = battle.x>_guardian_x
			if battle.x<battle.EDGE+82:
				to_left = false
			elif battle.x>battle.right_edge-82:
				to_left = true
			_setting_x = battle.x+(-93. if to_left else 93.)
	if not battle.boss_room:
		_guardian_x = INF
		_awakening_tick = -1
	elif not battle.foes.is_empty():
		_guardian_x = battle.foes[0].x
		if _awakening_tick<0 and battle.foes[0].phase>=2:
			_awakening_tick = battle.tick
	_step_tick = battle.tick
	var center := 640.0
	if battle.boss_room and road != null and road.traveling:
		center -= 256.0 * (1.0-smoothstep(0,324,road.next_x-battle.x))
	elif is_finite(_guardian_x):
		# Keep the last bearing through the whole fall, past deregistration.
		center -= duel_lead(_guardian_x-battle.x)
	var target := maxf(battle.x*2.0-center,0.0)
	if road == null:
		target = minf(target,battle.LENGTH*2.0-1280.0)
	_camera.sample(battle,target)


# Make room for the full shoulder span at the end of a crossing. At
# ordinary bow distance the lead follows the same slow arc as a duel.
static func duel_lead(separation: float) -> float:
	var gap := absf(separation)
	var wide := minf(256.0,gap*0.52+105.2*smoothstep(145,290,gap))
	return signf(separation)*minf(374,maxf(wide,gap*2-384))


func follow(fraction := 1.0) -> void:
	observe_tick()
	_fraction = clampf(fraction,0.0,1.0)
	_hero_x = battle.x if _motion.charge_contact else _camera.ranger(_fraction)
	camera_left = _camera.left(_fraction)
	var road = battle.expedition
	if road != null:
		var a: Array = Art.SKY_LIGHT[road.layout]
		var b: Array = Art.SKY_LIGHT[road.destination]
		material.set_shader_parameter("sky", Color(a[0]).lerp(Color(b[0]), road.blend))
		material.set_shader_parameter("key", Color(a[1]).lerp(Color(b[1]), road.blend))
	var clock := float(battle.tick)/30.0
	if _trial!=null:
		var age: int = battle.tick-battle.end_tick if battle.outcome=="victory" else -1
		_trial.set_view(camera_left,clock,_hero_x*2.0,battle.spire,age)
		queue_redraw()
		return
	var eclipse := Vector2.ZERO
	if battle.boss_room:
		var fallen: int = battle.end_tick if battle.outcome=="victory" else -1
		eclipse = Landscape.eclipse_at(battle.tick,_awakening_tick,fallen)
	_landscape.set_view(road.layout if road != null else battle.room.layout_id,camera_left,clock,1.0,eclipse)
	if road != null and road.layout!=road.destination:
		_arrival.set_view(road.destination,camera_left,clock,road.blend)
	else:
		_arrival.hide()
	queue_redraw()


func screen_x(value: float) -> float:
	return roundf(value*2)-camera_left

func ranger_screen_x() -> float:
	return screen_x(_hero_x)


func foe_screen_x(foe: Dictionary) -> float:
	return screen_x(_motion.foe_x(foe, _fraction))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_sight(event.position)
		if _hovered!=0 and _hover_started<0 and not event.relative.is_zero_approx():
			_hover_started = battle.tick


func _update_sight(point: Vector2) -> void:
	var id := target_at(point)
	if _hovered!=id:
		_hovered = id
		_hover_started = -1
		queue_redraw()
	var ready := id!=0 and beyond_reach(id).is_empty()
	var shape := CURSOR_CROSS if ready else CURSOR_ARROW
	if shape!=mouse_default_cursor_shape:
		mouse_default_cursor_shape = shape


## Hover needs both deliberate pointer movement and a short dwell. Clicking
## selects immediately. A different creature walking under an idle pointer
## can never take over the heading or change the actual attack preference.
func inspected_foe() -> Dictionary:
	if _practice!=null or _report or battle.auto or battle.boss_room or battle.outcome!="":
		return {}
	var id: int = battle.aim_id
	if _hover_started>=0 and battle.tick-_hover_started>=5:
		id = _hovered
	if id==0:
		return {}
	var foe: Dictionary = battle.by_id(id)
	if foe.is_empty() or foe.boss:
		return {}
	var x := foe_screen_x(foe)
	if x < -36 or x > 1316:
		return {}
	var action := ""
	var remaining := 0
	if foe.get("frozen_until",0)>battle.tick:
		action = "Frozen"
		remaining = foe.frozen_until-battle.tick
	elif foe.until>battle.tick:
		action = foe.action
		remaining = foe.until-battle.tick
		if action=="charge":
			# Time to contact, including the run past the initial warning.
			remaining = battle.charge_contact_ticks(foe,remaining)
	elif foe.charge_end>battle.tick and not foe.hit:
		action = "charge"
		remaining = battle.charge_contact_ticks(foe)
	if action=="charge" and remaining<0:
		action = ""
	return {"title":battle.LABELS.get(foe.kind,""),"elite":foe.elite,"hp":foe.hp,"total":foe.max,
		"kind":foe.kind,"action":action,"ticks":remaining}


func beyond_reach(id: int) -> Dictionary:
	var foe: Dictionary = battle.by_id(id) if id else battle.shot_target()
	if foe.is_empty() or foe.hp<=0 or absf(foe.x-battle.x)<=battle.stats.d:
		return {}
	return foe


## A click can set a preference for a distant foe. Keep that preference,
## but explain why a shot cannot be released at it yet.
func indicate_attempt(id: int) -> void:
	var foe := beyond_reach(id)
	_range_id = foe.get("id",0)
	_range_until = battle.tick + 28
	queue_redraw()


func target_at(point: Vector2) -> int:
	if not Rect2(0,0,1280,720).has_point(point):
		return 0
	var plate := _readings.plate_at(point)
	if plate!=0 and not battle.by_id(plate).is_empty():
		return plate
	for i in range(_silhouettes.size()-1,-1,-1):
		var pick := _silhouettes[i]
		if pick.contains(point) and not battle.by_id(pick.id).is_empty():
			return pick.id
	var nearest := INF
	var selected := 0
	for foe in battle.foes:
		if foe.hp <= 0:
			continue
		var height := _height(foe)
		var center := Vector2(foe_screen_x(foe), FLOOR_Y - height * 0.5)
		var extent := Vector2(height * 0.45, height * 0.5)
		var visible_body := Rect2(center - extent, extent * 2).intersection(Rect2(0, 0, 1280, 720))
		if visible_body.has_area() and visible_body.grow(0.5).has_point(point):
			var distance := point.distance_squared_to(visible_body.get_center())
			if distance < nearest:
				nearest = distance
				selected = foe.id
	return selected


func _height(foe: Dictionary) -> float:
	return 285.0 if foe.boss else (139.0 if foe.elite else 101.0)


func _draw() -> void:
	if battle == null:
		return
	var time := float(battle.tick)/30
	var road = battle.expedition
	if _trial==null:
		var place: String = road.layout if road!=null else battle.room.layout_id
		var snow := 1.0 if place=="snowbound_road" else 0.0
		if road!=null and place!=road.destination:
			snow = lerpf(snow,1.0 if road.destination=="snowbound_road" else 0.0,road.blend)
		if snow>0.0:
			Surface.tracks(self,_motion.imprints,battle.tick,FLOOR_Y,camera_left,snow)
	if road!=null:
		for claim: Dictionary in road.claimed:
			var x := screen_x(_wayside_feet.get(claim.pack,claim.x))
			if x>=-128 and x<=1408:
				Spent.draw(self,Vector2(x,FLOOR_Y),Vector2(screen_x(_hero_x),FLOOR_Y),
					claim,battle.tick-claim.tick+_fraction)
		if is_finite(road.shrine_x):
			var x := screen_x(_wayside_feet.get(road.cleared,road.shrine_x))
			Omens.wayside(self,Vector2(x,FLOOR_Y),road.treasure,time,
				road.shrine_recovery(battle)>0.0,absf(x-screen_x(_hero_x)))
	if battle.boss_room and road!=null and road.traveling and road.guardian_offset>0.0:
		var statue := Vector2(screen_x(road.next_x+road.guardian_offset),FLOOR_Y)
		Watch.bound(self,statue,road.next_x-battle.x,battle.tick)
	_threats.behind(self,FLOOR_Y,_report)
	_readings.begin(_report,Vector2(screen_x(_hero_x),FLOOR_Y))
	for fx in battle.effects:
		if fx.kind in ["frost","phase"] or _ground_strike(fx):
			_effect(fx)
		elif fx.kind == "death":
			if fx.boss:
				_readings.reserve_guardian(Vector2(screen_x(fx.x),FLOOR_Y))
			_fallen(fx)
	if _wings!=null and is_finite(_setting_x):
		var start := Vector2(screen_x(_guardian_x),FLOOR_Y-Guardian.hover(battle.end_tick))
		Socket.draw(self,start,Vector2(screen_x(_setting_x),FLOOR_Y),battle.tick-battle.end_tick)
	_silhouettes.clear()
	var current: Dictionary = battle.shot_target()
	# In a crowd show the inspected creature in front. Plate layout still
	# follows spawn order and the simulation retains its own target order.
	var focus_id: int = _hovered if _hovered!=0 else battle.aim_id
	var front := {}
	for foe in battle.foes:
		if focus_id==foe.id and not foe.boss:
			front = foe
		else:
			_enemy(foe,current.get("id",0)==foe.id,time)
	if not front.is_empty():
		_enemy(front,current.get("id",0)==front.id,time)
	var feet := Vector2(ranger_screen_x(),FLOOR_Y)
	var nearest := INF
	for foe in battle.foes:
		nearest = minf(nearest,absf(foe.x-battle.x))
	var close := nearest < 56.0
	var overlap := 1.0-smoothstep(28.0,94.0,nearest)
	if battle.boss_room:
		overlap = 1.0-smoothstep(68.0,136.0,nearest)
	material.set_shader_parameter("ranger_feet",feet)
	material.set_shader_parameter("encounter",overlap)
	var pose := "run" if _motion.running else ("guard" if close else "watch")
	var stride := fposmod(_motion.bow_stride-0.125,1.0)
	var clock := stride/3.0 if _motion.running else time
	if battle.outcome=="defeat":
		pose = "dead"
		clock = death_time
	elif battle.mobility!="":
		pose = battle.mobility
		var dashing := pose=="dash"
		var duration := 5.0 if dashing else 4.0
		clock = _motion.mobility_phase*duration/30.0
		if dashing:
			var lead := absf(battle.x-_hero_x)*2.0
			MotionFx.dash(self,feet,battle.facing,_motion.mobility_phase,maxf(0,_motion.mobility_span-lead))
		var echoes := mini(_motion.wake.size(),3 if dashing else 1)
		for i in range(echoes-1,-1,-1):
			var old := _motion.wake[i]
			var tail := Vector2(screen_x(old.x+_hero_x-battle.x),FLOOR_Y)
			Actors.draw(self,"ranger",tail,114,battle.facing,pose,old.y*duration/30.0,
				0.12,0.24/(1+i),AMBER if dashing else MINT)
	elif _motion.technique!="":
		pose = _motion.technique
		clock = _motion.technique_age/30.0
	elif battle.draw_id!=0 or battle.tick-battle.last_shot_tick < 5:
		pose = "quick" if _motion.quick else "shoot"
		var impact: int = battle.release_tick if battle.draw_id!=0 else battle.last_shot_tick
		clock = float(battle.tick-impact)/30.0
	elif battle.tick-battle.last_damage < 5:
		pose = "hurt"
		clock = float(battle.tick-battle.last_damage)/30.0
	elif _motion.recovery and not _motion.running:
		pose = "dodge"
		clock = 5.0/30.0
	var high := pose=="dash" and _motion.mobility_phase>0.30 and _motion.mobility_phase<0.8
	Ground.draw_contact(self,feet-Vector2(0,4),Vector2(82,14),0.32 if high else 0.58)
	if _motion.running and pose in ["run","shoot","quick","volley"]:
		Surface.footfall(self,feet,_motion.travel_dir,stride,road.layout if road != null else battle.room.layout_id)
	var flash := (0.14 if battle.immortal else 0.65) if battle.tick-battle.last_damage<3 else 0.0
	var shade := 0.84 if battle.immortal and (close or battle.tick-battle.last_damage<7) else 0.52*overlap
	if shade > 0:
		Gleam.draw(self,Gleam.LAMP,feet-Vector2(0,58),211,185,Color(Color("06091a"),shade))
	if _motion.running and pose in ["shoot","volley"]:
		Actors.running_shot(self,feet,_motion.facing,clock,_motion.bow_stride,flash,pose)
	else:
		var facing := _motion.facing
		if _wings!=null and is_finite(_setting_x) and not _motion.running and battle.tick-battle.end_tick>9:
			facing = -1 if battle.x>_setting_x else 1
		Actors.draw(self,"ranger",feet,114,facing,pose,clock,flash)
	var skid_age: int = battle.tick-_motion.skid_tick
	if skid_age>=0 and skid_age<16:
		MotionFx.skid(self,Vector2(screen_x(_motion.skid_from),FLOOR_Y),Vector2(screen_x(_motion.skid_to),FLOOR_Y),
			skid_age+_fraction,battle.immortal)
	if battle.mobility == "dodge":
		MotionFx.dodge(self,feet,battle.facing,_motion.mobility_phase)
	var ready: Dictionary = battle.pickup_in_reach()
	for drop in battle.drops:
		Gear.draw_drop(self,drop,Vector2(screen_x(drop.position.x),FLOOR_Y),battle.tick,
			drop.loot_entity_id == ready.get("loot_entity_id", ""))
	_paths.prepare(battle.arrows,battle.tick)
	for i in battle.arrows.size():
		_flight(battle.arrows[i],_paths.secondary(i))
	# Particles first, then every label, so numbers are never painted over.
	for fx in battle.effects:
		if fx.kind not in ["death","frost","phase"] and not _ground_strike(fx):
			_effect(fx)
	# The very last edge marks are immune to particle and body occlusion.
	_threats.in_front(self)
	_readings.bars(self,_hovered)
	if _range_id!=0 and battle.tick<_range_until:
		var distant := beyond_reach(_range_id)
		if not distant.is_empty():
			var height := FLOOR_Y-124 if _practice!=null else 191
			var anchor: Vector2 = _readings.plates.get(_range_id,Vector2(screen_x(distant.x),height))
			_readings.range_cue(self,anchor,distant.x>battle.x,_range_until-battle.tick)
	Gear.pickups(self,battle.effects,battle.tick)
	if not _report and battle.tick-_secured_tick<65 and battle.outcome=="":
		Gear.secured(self,_secured_count,battle.tick-_secured_tick)
	if battle.spire!=null and battle.spire.last_term!="" and not current.is_empty():
		var term: String = battle.spire.last_term + (" / 2" if battle.spire.pending!=null else "")
		var point := _readings.foe_anchor(Vector2(foe_screen_x(current),177))
		_readings.cast(self,term,point,AMBER)
	for fx in battle.effects:
		_readings.reading(self,fx,screen_x(fx.x),FLOOR_Y,battle.tick,battle.spire!=null)

# The simulation covers a full generation even for a return to the same
# target. Thread the two world positions together during its non-damaging turn.
func _flight(arrow: Dictionary, secondary: bool) -> void:
	var target: Dictionary = battle.by_id(arrow.target)
	if target.is_empty():
		return
	var age: int = battle.tick - arrow.start
	var origin := screen_x(arrow.origin)
	var dest := foe_screen_x(target)
	var dir: int = arrow.dir
	var initial: bool = arrow.generation == 0 and not arrow.get("redirect", false)
	var end_y := _contact_height(target.boss)
	var start_y := _contact_height(arrow.get("source_boss", false))
	if arrow.has("contact") and not arrow.redirect:
		var returning: bool = arrow.contact != arrow.origin
		var source := Vector2(screen_x(arrow.contact), FLOOR_Y-start_y)
		start_y = Flight.return_height(arrow.count) if returning else start_y+38.0
		if age <= 2:
			var launch := Vector2(origin, FLOOR_Y-start_y)
			var progress := Flight.turn_progress(age,arrow.start-arrow.turn_tick,_fraction)
			if returning:
				Flight.returning(self,source,launch,progress,age,secondary)
			elif age<0:
				Flight.relay(self,source,launch,progress,1 if dest>=origin else -1,arrow.count>1)
	if age < 0:
		return
	var travel := absf(screen_x(arrow.x) - origin)
	var remaining := absf(dest - screen_x(arrow.x))
	var advance := minf(1.0, travel / maxf(1.0, travel + remaining))
	if initial:
		# The first simulation step has elapsed when the shaft first appears.
		var step: float = 2.0 * battle.stats.v / battle.RATE
		var grip := _motion.grip(arrow.start)
		origin += dir * minf(grip.x,absf(dest-origin))
		start_y = grip.y
		advance = maxf(0, travel - step) / maxf(1, travel + remaining - step)
	# Interpolate within the last completed flight step. Never anticipate
	# the launch, a target change or a damaging tick.
	if (age > 0 or not initial) and advance < 1.0:
		var previous_step: float = 2.0*battle.stats.v/battle.RATE
		var length := travel+remaining-(previous_step if initial else 0.0)
		advance = maxf(0.0, advance - (1.0-_fraction)*previous_step/maxf(1.0,length))
	Flight.arrow(self,Vector2(origin,FLOOR_Y-start_y),Vector2(dest,FLOOR_Y-end_y),
		advance,dir,arrow.crit,arrow.count,age,initial,secondary)

func _contact_height(boss: bool) -> float:
	if not boss:
		return Target.FOOT_TO_EYE
	return Guardian.hover(battle.tick) if battle.spire != null else 173.0


func _fallen(fx: Dictionary) -> void:
	var age: int = battle.tick-fx.start
	var opacity := 1.0-smoothstep(0.55,1.0,float(age)/fx.life)
	var feet := Vector2(screen_x(fx.x),FLOOR_Y)
	var height := 285.0 if fx.boss else (139.0 if fx.elite else 101.0)
	Ground.draw_contact(self,feet-Vector2(0,3),Vector2(height,height*0.1),0.5*opacity)
	if fx.boss and battle.spire != null:
		if _wings!=null:
			_wings.draw(self,feet-Vector2(0,Guardian.hover(battle.tick)),battle.tick,0,_silhouettes,float(age)/fx.life)
		Guardian.fallen(self,battle.spire,feet,battle.tick,float(age)/fx.life,fx.facing)
	elif fx.boss and battle.site!="":
		Regalia.fallen(self,battle.site,feet,fx.facing,float(age)/fx.life)
	else:
		Actors.draw(self,fx.actor,feet,height,fx.facing,"dead",age/30.0,0.0,opacity,Color.WHITE,fx.elite,null,fx.get("id",0))
		if fx.boss:
			Gleam.core(self,feet,fx.actor,"dead",age/30.0,fx.facing,battle.tick,Color.WHITE,opacity)
	if fx.boss:
		Meridian.collapse(self,feet,float(age)/fx.life,int(fx.start))
	elif age>=4:
		Gleam.cinders(self,feet,(age-4.0)/(fx.life-4.0),fx.facing,fx.elite,int(fx.start))

func _enemy(foe: Dictionary, selected: bool, time: float) -> void:
	var feet := Vector2(foe_screen_x(foe),FLOOR_Y)
	var h := _height(foe)
	var margin := 272 if foe.boss else 140
	_readings.approach(foe,feet.x,selected,battle.tick)
	if feet.x < -margin or feet.x > 1280 + margin:
		return
	if _practice!=null:
		_practice.draw(self,feet,battle.tick,_hovered==foe.id,beyond_reach(foe.id).is_empty())
		return
	var charging: bool = foe.charge_end > battle.tick
	var attacking: bool = foe.until>0 and battle.tick < maxi(foe.until,foe.charge_end)+8
	var pose := "walk" if _motion.advancing(foe.id) else "idle"
	var clock: float = _motion.clock(foe) if pose=="walk" else time + (int(foe.id) % 9) * 0.137
	if charging:
		pose = "charge"
		Fx.charge_wake(self,feet,foe.dir,battle.tick)
		clock = float(battle.tick-foe.until)/30.0
	elif attacking and foe.charge_end>foe.until:
		pose = "brake"
		clock = float(battle.tick-foe.charge_end)/30.0
	elif attacking:
		pose = foe.action if foe.boss else "strike"
		clock = float(battle.tick-foe.until)/30.0
	elif not foe.boss and foe.flash > battle.tick:
		pose = "hurt"
	var kind: String = "threshold_colossus_awakened" if foe.phase==2 else foe.kind
	Ground.draw_contact(self,feet-Vector2(0,4),Vector2(h*0.83,h*0.14),0.58)
	var frozen_until: int = int(foe.get("frozen_until",0))
	var tint := Color.WHITE
	if foe.boss and battle.site != "":
		var model := Actors.Silhouette.new()
		model.id = foe.id
		Regalia.draw(self,battle.site,feet,foe,battle.tick,model,_motion.clock(foe))
		_silhouettes.append(model)
	elif foe.boss and battle.spire != null:
		var model := Actors.Silhouette.new()
		model.id = foe.id
		if _wings!=null:
			_wings.draw(self,feet-Vector2(0,Guardian.hover(battle.tick)),battle.tick,foe.id,_silhouettes)
		Guardian.draw(self,battle.spire,feet,battle.tick,foe,model)
		_silhouettes.append(model)
	else:
		var pick := Actors.Silhouette.new()
		pick.id = foe.id
		var rise := -1
		if foe.boss and battle.expedition!=null and battle.expedition.guardian_offset>0.0:
			rise = battle.tick-battle.expedition.encounter_tick
			if rise<Watch.RISE and not attacking:
				pose = "rise"
				clock = rise/30.0
				tint = Watch.tint(rise)
		var flash := (0.14 if foe.boss else 0.32) if foe.flash>battle.tick else 0.0
		if not foe.boss and foe.id==_hovered:
			tint = Color(1.0,1.10,1.24)
		Actors.draw(self,kind,feet,h,foe.dir,pose,clock,flash,1.0,tint,foe.elite,pick,foe.id)
		if pick.sheet!=null:
			_silhouettes.append(pick)
		if foe.boss:
			Gleam.core(self,feet,kind,pose,clock,foe.dir,battle.tick,Color.WHITE)
			if rise>=0:
				Watch.release(self,feet,rise,battle.tick)
		elif foe.kind=="fan_ranged":
			if pose=="strike":
				Gleam.staff(self,feet,battle.tick-foe.until,foe.dir,foe.elite)
			else:
				Gleam.ember(self,feet,Actors.frame_index(kind,pose,clock),foe.dir,foe.elite,battle.tick)
	_readings.actor(foe,feet,h,selected,battle.marked==foe.id,battle.shielded(foe),battle.tick)
	if not foe.boss and frozen_until > battle.tick:
		Splinters.frozen(self,feet,h,clampf(float(frozen_until-battle.tick)/Rules.FREEZE_TICKS,0.0,1.0),int(foe.id))
	if battle.marked == foe.id:
		var mark_total := float(battle.mark_duration_ticks())
		Flight.mark(self,feet,h,clampf(float(battle.mark_end-battle.tick)/mark_total,0.0,1.0),time)
	elif battle.pursuit_id == foe.id:
		var window := maxf(float(battle.talents.get("lost_mark_candidate_ticks",1)),1.0)
		Flight.pursuit(self,feet,h,(battle.pursuit_end-battle.tick)/window)
	if battle.shielded(foe):
		Fx.ward(self,feet-Vector2(0,h/2),h*0.58,time)





func _effect_point(fx: Dictionary) -> Vector2:
	var p := Vector2(screen_x(fx.x),FLOOR_Y)
	if battle.boss_room and fx.kind in ["hit","critical","block","phase"]:
		p.y -= _contact_height(true) - 63.0
	return p

func _ground_strike(fx: Dictionary) -> bool:
	if fx.kind in ["ironfall","prism"]:
		return true
	return fx.kind=="strike" and fx.get("attack","") in [
		"slam","lane","blight","exposed_ground_zone","moving_fireline"]


func _effect(fx: Dictionary) -> void:
	var t: float = float(battle.tick-fx.start)/fx.life
	var p := _effect_point(fx)
	var seed := int(fx.start)*31+int(fx.x)
	match fx.kind:
		"prism", "ironfall":
			Fx.hunt_impact(self,fx.kind,p,2*fx.radius,t,seed)
		"strike":
			if battle.spire!=null and fx.get("attack","") in ["lane","slam"]:
				SpireMagic.breach(self,p,fx.radius*2,t,battle.spire.id,seed)
			elif fx.get("attack","")=="lane" and battle.site in ["prism","hush"]:
				Splinters.resonate(self,p,fx.radius*2,t,battle.site=="prism",seed)
			elif battle.boss_room and battle.site.is_empty() and battle.spire==null and fx.get("attack","") in ["lane","slam"]:
				if fx.attack=="lane":
					Colossus.erupt(self,p,fx.radius*2,t,seed,floori(fx.x/112.0))
				else:
					Colossus.slam(self,p,fx.radius*2,t,seed)
			elif _ground_strike(fx):
				Splinters.upheaval(self,p,fx.radius*2,t,fx.attack,seed)
			else:
				var accent: Color = Guardian.GEMS[battle.spire.id] if battle.spire!=null else Color.TRANSPARENT
				Fx.strike(self,p,fx.radius*2,fx.get("attack",""),fx.get("direction",1),t,seed,accent)
		"phase":
			Meridian.phase(self,p-Vector2(0,68),t)
		"volley":
			Fx.volley(self,Vector2(p.x,FLOOR_Y),2*fx.radius,t,seed,
				_contact_height(fx.get("boss",false)),fx.get("direction",1))
		"frost":
			Splinters.frost(self,Vector2(p.x,FLOOR_Y),2*fx.radius,t,seed)
		"pickup":
			var age: int = battle.tick-fx.start
			if age<15:
				Gear.collect(self,fx.base_id,p-Vector2(0,23),Vector2(screen_x(_hero_x),FLOOR_Y-69),age/15.0)
		"release":
			var grip := _motion.grip(fx.start)
			var dx: float = fx.radius*2.0
			var origin := p - Vector2(signf(dx)*maxf(0,absf(dx)-grip.x),grip.y)
			var end := p - Vector2(0,_contact_height(battle.boss_room))
			Flight.point_blank(self,origin,end,t)
		"expire":
			for i in 5:
				var pos := p - Vector2((i-2)*9*t, 63-(6+i*3)*t)
				Fx.px(self,pos,3,Color(MINT,1-t))
		"hit", "critical":
			var contact := p - Vector2(0,63)
			if fx.has("burst_tick"):
				var age: int = battle.tick - fx.burst_tick
				if age < 10:
					Fx.arrow_hit(self, contact, fx.direction, fx.burst_size, fx.kind == "critical",
						age / 10.0, int(fx.burst_tick)*31 + int(fx.target_id), fx.get("follow_up",false))
			else:
				Fx.impact(self,fx.kind,contact,t,seed)
		"heal", "boost":
			pass
		_:
			var kind: String = fx.kind
			if fx.label=="Immortal":
				kind = "immortal"
			elif fx.label=="Silenced":
				kind = "silence"
			Fx.impact(self,kind,p-Vector2(0,63),t,seed)
