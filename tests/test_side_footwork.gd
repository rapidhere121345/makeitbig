extends SceneTree
## Simulate zero, one and several draws per fixed tick. Positions and shot
## decisions come from the battle. The renderer only observes them.
const Camera := preload("res://src/presentation/side_combat/chase_camera.gd")
const Room := preload("res://src/game/side_room.gd")
const Motion := preload("res://src/presentation/side_combat/footwork.gd")
const Battle := preload("res://src/game/side_battle.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
var failures: Array[String] = []


func _initialize() -> void:
	var battle := Battle.new()
	var motion := Motion.new()
	battle.x = 50
	battle.foes.append({"kind":"melee_pursuer","boss":false,"x":98.0,"id":1,"moving":true,"hp":10})
	battle.foes.append({"kind":"fan_ranged","boss":false,"x":238.0,"id":2,"moving":false,"hp":10})
	motion.sample(battle)
	battle.tick += 1
	battle.draw_id = 2
	battle.release_tick = 6
	battle.effects.append({"kind":"volley","start":1})
	for i in 3:
		battle.tick = i+1
		motion.sample(battle)
		_check(not motion.quick,"Nearby enemy stole the selected shot")
		_check(not motion.advancing(1),"Blocked melee enemy stepped in place")
		_check(motion.technique=="volley" and motion.technique_age==2*i,"Volley lost its final pose")
	battle.tick += 1
	battle.moving = true
	battle.foes[0].x -= 2.0
	battle.x += 5.0
	motion.sample(battle)
	_check(motion.technique.is_empty(),"Technique obscured the release")
	_check(motion.advancing(1) and motion.running,"Movement missed")
	var stride := motion.bow_stride
	motion.sample(battle)
	_check(motion.bow_stride==stride and motion.advancing(1),"Repaint changed an existing step")
	battle.tick = 6
	battle.x += 5.0
	battle.draw_id = 0
	battle.last_shot_tick = battle.tick
	battle.facing = 1
	battle.arrows.append({"generation":0,"start":6})
	motion.sample(battle)
	var launch := Actors.release_offset(false,true,motion.bow_stride)
	_check(motion.grip(6)==launch,"Wrong moving grip")
	battle.tick += 1
	battle.facing = -1
	battle.x -= 5.0
	motion.sample(battle)
	_check(motion.facing==1,"A step turned a released arrow")
	battle.tick += 1
	motion.sample(battle)
	_check(motion.facing==-1,"Facing stuck after follow-through")
	battle.tick = 15
	battle.moving = false
	battle.draw_id = 1
	battle.release_tick = 20
	motion.sample(battle)
	_check(motion.quick,"Close shot missed")
	battle.tick = 20
	battle.last_shot_tick = 20
	battle.draw_id = 0
	motion.sample(battle)
	_check(motion.grip(6)==launch and motion.grip(20)==Vector2(47,68),"Second shot moved the first")
	battle.tick = 28
	battle.draw_id = 2
	battle.release_tick = 33
	motion.sample(battle)
	_check(not motion.quick,"Close stance outlived its shot")
	battle.draw_id = 0
	battle.mobility = "dash"
	for i in 7:
		battle.motion_left = 6-i
		battle.tick += 1
		battle.x += 12.0
		motion.sample(battle)
		_check(is_equal_approx(motion.mobility_phase,i/6.0),"Extended Dash lost a frame")
		_check(motion.wake.size()==mini(i,3),"Wrong number of Dash afterimages")
		if i>0:
			_check(motion.wake.front().x==battle.x-12.0,"Tail left an invented position")
	battle.tick += 1
	motion.sample(battle)
	_check(motion.wake.is_empty() and motion.mobility_span==0,"Stopped dash left a false wake")
	battle.mobility = "dodge"
	for i in 5:
		battle.motion_left = 4-i
		battle.tick += 1
		battle.x -= 11.0
		motion.sample(battle)
		_check(is_equal_approx(motion.mobility_phase,i/4.0),"Dodge pose out of sync")
	battle.mobility = ""
	battle.tick += 1
	motion.sample(battle)
	_check(motion.recovery and motion.wake.is_empty(),"Dodge needs one unprotected follow-through")
	battle.tick += 1
	motion.sample(battle)
	_check(not motion.recovery,"Dodge held an extra pose")
	_tracks()
	_framing()
	_contact()
	_skid()
	for message in failures:
		printerr("- ",message)
	print("PASS test_side_footwork.gd" if failures.is_empty() else "FAIL test_side_footwork.gd")
	quit(0 if failures.is_empty() else 1)


func _framing() -> void:
	for hz in [30,60,120]:
		var sim := Battle.new()
		var camera := Camera.new()
		sim.x = 380
		camera.sample(sim,sim.x*2-640)
		var previous := camera.left(1)
		var furthest := 0.0
		for i in 26:
			var start := sim.x
			sim.tick += 1
			if i < 6:
				sim.x += 30
			camera.sample(sim,sim.x*2-640)
			var end := camera.left(1)
			camera.sample(sim,sim.x*2-640)
			_check(end==camera.left(1),"Repaint moved the view")
			for frame in int(hz/30):
				var phase := Room.frame_fraction(float(frame)/hz,1.0/hz)
				var left := camera.left(phase)
				var hero := camera.ranger(phase)
				_check(left>=previous and left-previous<=ceilf(56.*30./hz),"Camera skipped or reversed")
				_check(hero>=start and hero<=sim.x,"Dash outran the Ranger")
				furthest = maxf(furthest,hero*2-left-640)
				previous = left
		_check(furthest>100 and furthest<190 and camera.left(1)==sim.x*2-640,"Dash or settlement lost at %d Hz"%hz)
		sim.tick += 20
		sim.x = 60
		camera.sample(sim,0)
		_check(camera.left(0)==0 and camera.ranger(0)==60,"View carried across a discontinuity")


func _contact() -> void:
	var sim := Battle.new()
	var camera := Camera.new()
	var feet := Motion.new()
	sim.x = 116
	sim.tick = 40
	var raider := {"id":1,"moving":false,"x":126.0,"until":41,"charge_to":25.0,"charge_end":0,"hit":false}
	sim.foes.append(raider)
	camera.sample(sim,0)
	feet.sample(sim)
	sim.tick += 1
	raider.charge_end = 52
	sim.x -= 21.7
	camera.sample(sim,0)
	feet.sample(sim)
	for sub in [0.0,0.25,0.5,0.75,1.0]:
		_check(raider.x-camera.ranger(sub)>=sim.CHARGE_RADIUS,"Dodge still appears in the body at launch")
	sim.tick += 1
	raider.x -= sim.CHARGE_STEP
	raider.hit = true
	feet.sample(sim)
	for sub in [0.0,0.25,0.5,0.75,1.0]:
		_check(feet.charge_contact and absf(feet.foe_x(raider,sub)-sim.x)<sim.CHARGE_RADIUS,"Late charging contact")
	for side in [-1,1]:
		var lane := Vector2(30,71)
		for start in [18,30,42,58,71,82]:
			var end: float = start+side*22
			var limited := Camera.limit_step(start,end,lane)
			_check(limited>=minf(start,end) and limited<=maxf(start,end),"Fictitious movement")
			_check((limited>=30 and limited<=71)==(end>=30 and end<=71),"Interpolated through an active warning")


func _skid() -> void:
	for source_x: float in [380.,34.,32.,630.]:
		for evade in [false,true]:
			var sim := Battle.new()
			var feet := Motion.new()
			sim.hp = 100.
			sim.x = source_x
			sim.tick = 79
			feet.sample(sim)
			sim.tick += 1
			sim.mobility = "dodge" if evade else ""
			sim.motion_left = 2 if evade else 0
			var side := -1. if source_x>500. else 1.
			sim._warn(0,"ironfall",source_x+side,45.,0,8.)
			sim._threats()
			feet.sample(sim)
			var landed := maxf(Battle.EDGE,source_x-32.*side)
			if evade or source_x==Battle.EDGE:
				_check(feet.skid_tick<0 and sim.x==source_x,"A blocked shove left a skid")
			else:
				_check(sim.x==landed and feet.skid_from==source_x and feet.skid_to==landed and
					feet.skid_tick==sim.tick and not feet.running,"Ironfall missed or overran the landing")
				sim.tick += 1
				sim.x = 500.
				feet.sample(sim)
				_check(feet.skid_from==source_x and feet.skid_to==landed and feet.skid_tick==80,
					"A skid followed the next movement")


func _tracks() -> void:
	var battle := Battle.new()
	battle.x = 0.0
	battle.facing = 1
	battle.moving = true
	var boots := Motion.new()
	boots.sample(battle)
	for i in 12:
		battle.tick += 1
		battle.x += 7.0
		boots.sample(battle)
	_check(boots.imprints.size()==3,"two boot contacts per stride")
	for i in boots.imprints.size():
		var mark := boots.imprints[i]
		_check(mark.x==26+73*i and mark.w==1,"print moved off the boot")
		_check(mark.y == (2.0 if i%2==0 else -2.0),"left and right prints overlap")
	var held := boots.imprints.duplicate()
	boots.sample(battle)
	battle.tick += 1
	battle.moving = false
	boots.sample(battle)
	_check(boots.imprints==held,"stationary archer left new tracks")
	battle.moving = true
	for i in 190:
		battle.tick += 1
		battle.x -= 5.5
		boots.sample(battle)
	_check(boots.imprints.size()==14 and boots.imprints.back().x<0 and boots.imprints.back().w==1,
		"backpedalling must keep a bounded trail facing the enemy")


func _check(valid: bool, reason: String) -> void:
	if not valid:
		failures.append(reason)
