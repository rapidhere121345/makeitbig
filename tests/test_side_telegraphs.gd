extends "res://tests/test_side_arrow_trace.gd"
## Compare the on-screen limits against the actual ticks of a raider's run
## and the ground that receives the travelling hazard's damage.
const Flight := preload("res://src/presentation/side_combat/flight.gd")
const Field := preload("res://src/presentation/side_field.gd")
const Readings := preload("res://src/presentation/side_combat/callouts.gd")


func _initialize() -> void:
	_overlapping_returns()
	_crowded_bars()
	_flight_and_labels()
	var errors := registry.load_all()
	Assert.expect(errors.is_empty(), "gear registry: %s" % str(errors), failures)
	if errors.is_empty():
		_inspection()
		for direction in [-1,1]:
			for wall in [false,true]:
				_charge(direction,wall,false)
				_charge(direction,wall,true)
		for start in [22,112,79]:
			_fireline(start)
	for failure in failures:
		printerr("- ", failure)
	print("PASS test_side_telegraphs.gd" if failures.is_empty() else "FAIL test_side_telegraphs.gd")
	quit(0 if failures.is_empty() else 1)


func _overlapping_returns() -> void:
	var paths := Flight.ReturnPaths.new()
	var groups := [
		{"target":1,"start":28,"origin":5,"contact":155,"count":2},
		{"target":1,"start":24,"origin":5,"contact":155,"count":1},
		{"target":1,"start":24,"origin":5,"contact":155,"count":256},
		{"target":1,"start":24,"origin":305,"contact":155,"count":32},
		{"target":2,"start":28,"origin":5,"contact":155,"count":4},
		{"target":1,"start":31,"origin":5,"contact":155,"count":4},
		{"target":1,"start":33,"origin":5,"contact":155,"count":8},
		{"target":1,"start":30,"origin":5,"count":1},
		{"target":1,"start":30,"origin":5,"contact":5,"count":1},
		{"target":1,"start":30,"origin":5,"contact":155,"count":1,"redirect":true}]
	var original := groups.duplicate(true)
	paths.prepare(groups,30)
	for i in groups.size():
		Assert.expect(paths.secondary(i)==(i in [0,1,6]),"flight path "+str(i),failures)
	Assert.expect(groups==original,"grouping affects drawing only",failures)
	paths.prepare([groups[0]],31)
	Assert.expect(not paths.secondary(0),"empty lanes release a grouped shot",failures)


func _inspection() -> void:
	var sim := Battle.new()
	_start(sim,_setup(0.5))
	sim.foes.clear()
	sim.boss_room = false
	sim.tick = 50
	sim.x = 320
	sim._spawn("fan_ranged",400,false)
	var foe: Dictionary = sim.foes[0]
	var field := Field.new()
	field.battle = sim
	var pointer := InputEventMouseMotion.new()
	pointer.position = Vector2(800,470)
	pointer.relative = Vector2(7,1)
	field._gui_input(pointer)
	sim.tick += 4
	Assert.expect(field.inspected_foe().is_empty(),"sweeping over a foe must not replace the road",failures)
	sim.tick += 1
	var info := field.inspected_foe()
	Assert.expect(info.get("title")=="Ember Mage" and sim.aim_id==0,"reading a foe never selects it",failures)
	foe.frozen_until = sim.tick+15
	Assert.expect(field.inspected_foe().get("action")=="Frozen","do not show a cancelled cast",failures)
	field.set_report_visible(true)
	Assert.expect(field.inspected_foe().is_empty(),"report must not show another target",failures)
	field.set_report_visible(false)
	foe.hp = 0
	Assert.expect(field.inspected_foe().is_empty(),"hide a slain foe immediately",failures)
	sim._spawn("melee_pursuer",400,true)
	field._update_sight(pointer.position)
	sim.tick += 30
	Assert.expect(field.inspected_foe().is_empty(),"idle cursor cannot take over a new target",failures)
	sim.aim_id = sim.foes[1].id
	Assert.expect(field.inspected_foe().get("title")=="Bone Hunter","a click bypasses hover delay",failures)
	sim.auto = true
	Assert.expect(field.inspected_foe().is_empty(),"a proxy never inherits a hover",failures)
	field.free()


func _charge(direction: int, wall: bool, intercept: bool) -> void:
	var sim := Battle.new()
	_start(sim, _setup(0.5))
	sim.foes.clear()
	sim.boss_room = false
	sim.tick = 60
	sim.x = sim.LENGTH/2.0
	if wall:
		sim.x = (sim.right_edge if direction > 0 else sim.EDGE) - direction * 10
	sim._spawn("charging_raider", sim.x - direction * 175.0, wall)
	var foe: Dictionary = sim.foes[0]
	foe.next = sim.tick
	sim._enemies()
	var warning: Dictionary = sim.attacks.front()
	var bounds := sim.strike_bounds(warning)
	var predicted := sim.tick + sim.charge_contact_ticks(foe, warning.due-sim.tick)
	Assert.expect(predicted > warning.due, "a charge cannot hit on launch", failures)
	var field := Field.new()
	field.battle = sim
	field.camera_left = sim.x*2.0-640
	sim.aim_id = foe.id
	Assert.expect(field.inspected_foe().get("ticks")==predicted-sim.tick,"Tusk Rush counts down to contact",failures)
	while sim.tick < warning.due:
		Assert.expect(sim.tick + sim.charge_contact_ticks(foe, warning.due-sim.tick) == predicted,
			"consistent approach during windup", failures)
		sim.tick += 1
		sim._enemies()
		sim._threats()
	Assert.expect(sim.attacks.is_empty(), "raider completed its windup", failures)
	Assert.expect(sim.charge_bounds(foe) == bounds, "warning must survive first active tick", failures)
	if not intercept:
		sim.x = foe.x - 80 * direction
	var spans: Array[Vector2] = []
	var centres: Array[float] = []
	while sim.tick < foe.charge_end - 1:
		spans.append(sim.charge_bounds(foe))
		var wait := sim.charge_contact_ticks(foe)
		Assert.expect(wait == (predicted-sim.tick if intercept else -1), "contact tracks current position", failures)
		sim.tick += 1
		sim._enemies()
		centres.append(foe.x)
		if foe.hit:
			Assert.expect(not is_finite(sim.charge_bounds(foe).x), "no second hit", failures)
			break
	Assert.expect(foe.hit == intercept, "unexpected charge contact", failures)
	Assert.expect(field.inspected_foe().get("action","")=="","no threat on a spent charge",failures)
	field.free()
	Assert.expect(sim.charge_contact_ticks(foe) == -1, "spent charge no longer warns", failures)
	if intercept:
		Assert.expect(sim.tick == predicted, "first damaging tick matches the cue", failures)
	Assert.expect(not is_finite(sim.charge_bounds(foe).x), "expired zone removed", failures)
	if intercept:
		Assert.expect(sim.last_damage == sim.tick and bounds.x < sim.x and sim.x < bounds.y,
			"damaging contact inside the marked path", failures)
		return
	for i in spans.size():
		var remaining := centres.slice(i)
		var expected := Vector2(remaining.min()-sim.CHARGE_RADIUS, remaining.max()+sim.CHARGE_RADIUS)
		Assert.expect(spans[i].is_equal_approx(expected), "remaining path %d %s" % [i, spans[i]], failures)


func _fireline(start: int) -> void:
	var sim := Battle.new()
	_start(sim,_setup(0.5))
	sim.tick = start
	sim._warn(0,"moving_fireline",sim.x,39.0,30,8)
	var warning: Dictionary = sim.attacks[0]
	sim._threats()
	var area := sim.strike_bounds(warning)
	sim.x = area.x + 1.0
	while sim.tick < warning.due:
		Assert.expect(sim.strike_bounds(warning).is_equal_approx(area), "landing moved", failures)
		sim.tick += 1
		sim._threats()
	Assert.expect(is_equal_approx(warning.x,area.x+39.0) and sim.last_damage == sim.tick,
		"hit on projected fireline at %d" % start, failures)


func _flight_and_labels() -> void:
	for ticks in [1,6,13]:
		var last := 0.0
		for age in range(-ticks,0):
			Assert.expect(is_equal_approx(last,Flight.turn_progress(age,ticks,0)), "turns join between ticks", failures)
			var middle := Flight.turn_progress(age,ticks,0.5)
			var end := Flight.turn_progress(age,ticks,1.0)
			Assert.expect(last < middle and middle < end,"follow-up moves between simulation samples",failures)
			last = end
		Assert.expect(last==1 and Flight.turn_progress(0,ticks,0)==1,"no gap before the next shaft",failures)
	for d in [-1,1]:
		var bow := Vector2(595,434)
		var target := Vector2(595+308*d,342)
		for lift in [0.0,24.0,89.0]:
			Assert.expect(Flight.position(bow,target,lift,0)==bow,"flight starts on the nock",failures)
			Assert.expect(Flight.position(bow,target,lift,1)==target,"flight hits the target",failures)
			for i in range(1,20):
				var u := i/20.0
				var secant := Flight.position(bow,target,lift,u+0.01)-Flight.position(bow,target,lift,u-0.01)
				var heading := Flight.tangent(bow,target,lift,u,d)
				Assert.expect(heading.dot(secant.normalized())>0.999 and heading.x*d>0,
					"arrowhead follows the actual path",failures)
		var tip := Flight.tangent(bow,bow,0,1,d)
		Assert.expect(tip==Vector2(d,0),"point blank facing",failures)
	var labels := Readings.new()
	labels.begin(true,Vector2(572,515))
	var flank := {"boss":false, "charge_end":0, "until":0}
	labels.approach(flank,1316,false,12)
	Assert.expect(labels.flanks.is_empty(), "a visible bar owns its own cue",failures)
	labels.approach(flank,1317,true,12)
	flank.until = 19
	labels.approach(flank,1450,false,12)
	labels.approach(flank,-93,false,12)
	Assert.expect(labels.flanks.size()==2 and labels.flanks[1].aim and labels.flanks[1].urgent
		and not labels.flanks[-1].aim, "each edge shows one mark and retains offscreen danger",failures)
	labels.begin(true,Vector2(572,515))
	Assert.expect(labels.flanks.is_empty(), "no stale edge marks after turning",failures)
	labels.reserve_guardian(Vector2(810,515))
	# Salvos at the same target share a label. Its weight can increase
	# with a larger landing but has a fixed ceiling even near saturation.
	var scale := []
	for count in [1,2,8,32,128,512,Battle.MAX_ARROW_COUNT]:
		scale.append(Readings.impact_size(count))
	Assert.expect(scale==[24,26,32,36,40,44,44],"multiplicity must preserve a bounded range of weights",failures)
	for count in [1,2,8,32]:
		var feather := 33 if count>=32 else 27 if count>=8 else 21 if count>1 else 10
		Assert.expect(Flight.return_height(count)-feather>114,"return above the hood",failures)
	var text := Vector2(175,42)
	var a := labels.place(labels.foe_anchor(Vector2(810,189)),text)
	var b := labels.place(labels.foe_anchor(Vector2(810,189)),text)
	Assert.expect(not a.intersects(b) and a.position.y>=228 and b.position.y>=228,
		"damage clusters clear each other and the live report",failures)
	Assert.expect(a.position.x>=950 and a.end.x<=1280,"guardian silhouette remains clear",failures)
	Assert.expect(Readings.compact("53894")=="53,894" and Readings.compact("1000000")=="1,000,000",
		"read the total in groups of three digits",failures)
	Assert.expect(Readings.compact("+1100")=="+1,100" and Readings.compact("Blocked")=="Blocked",
		"keep the sign and status words",failures)
	Assert.expect(Readings.compact("9007199254740991")=="9.00e15","large group stays legible",failures)


func _crowded_bars() -> void:
	var labels := Readings.new()
	for x in [-15.0,712.0,1289.0]:
		for report in [false,true]:
			var initial := {}
			for front in [4,3,1,2]:
				labels.begin(report,Vector2(630,515))
				Assert.expect(labels.plate_at(Vector2(0,0))==0 and labels.plates.is_empty(),
					"no plate from the previous tick",failures)
				var order := [1,2,3,4]
				order.erase(front)
				order.append(front)
				for id in order:
					var foe := {"id":id,"kind":"melee_pursuer","hp":6,"max":10,"boss":false,
						"elite":id==4,"until":21,"flash":0,"charge_end":0}
					labels.actor(foe,Vector2(x,515),139 if id==4 else 101,id==front,false,false,20)
				labels.arrange_bars()
				if initial.is_empty():
					initial=labels.plates.duplicate()
				Assert.expect(labels.plates==initial and labels.plates.size()==4,
					"inspecting a hunter cannot shift its plate",failures)
				for id in order:
					var at: Vector2 = labels.plates[id]
					for dx in [-34,0,36]:
						Assert.expect(labels.plate_at(at+Vector2(dx,0))==id,
							"crest and both ends of the life bar select the same enemy",failures)
			labels.begin(report,Vector2(620,515))
			for at in initial.values():
				Assert.expect(labels.plate_at(at)==0,"a fallen target owns no area",failures)
