extends ArenaRunNode
## Composition boundary for horizontal combat and the opening drill.
signal drill_completed
signal proof_earned(parts: Array)
const SUMMIT_TICKS := 84
const ShotRecord := preload("res://src/systems/shot_record.gd")
const Ledger := preload("res://src/game/application/arrow_ledger.gd")
const Battle := preload("res://src/game/side_battle.gd")
const ProofMarks := preload("res://src/presentation/proof_marks.gd")
const Field := preload("res://src/presentation/side_field.gd")
const Hud := preload("res://src/presentation/arena_hud.gd")
const Audio := preload("res://src/presentation/combat_feedback_audio.gd")
const Lesson := preload("res://src/presentation/arena_hud/first_steps.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const Plan := preload("res://src/game/contract_plan.gd")
const COLOSSUS_ATTACKS := preload("res://src/presentation/player_facing_status.gd").ATTACK_NAMES
const CONTROLS := {"attack":"attack","dodge":"dodge","skill_2":"mark","skill_3":"dash","volley":"volley","frost":"frost","loot_pickup":"pickup"}
class HeldAttack extends RefCounted:
	pass

var battle := Battle.new()
var field: Field
var hud: Hud
var audio: Audio
var _earlier_arrows := {}
var _record: ShotRecord
var pending := {}
var held := false
var gathering := false
var elapsed := 0.0
var finished := false
var drill := false
var walked := false
var dodged := false
var guide: Lesson
var _start_x := 0.0
var goal: Button
var input_suspended := false
var _at_drop := ""
var _rest_tick := 0
var _traits := {}

func _init() -> void:
	set_process(false)
	set_process_input(false)

func start_drill(resolved: Dictionary) -> void:
	drill = true
	var planned := Plan.build({"contract_id":"mainline_01_first_hunt","mode":"Manual","seed":1,"completed_node_ids":["tutorial_ranger_basics"]})
	var room: Dictionary = planned.plan.rooms[0].duplicate(true)
	room.enemy_ids = ["melee_pursuer"]
	var setup := start_session({"mode":"Manual","room":room,"seed":1,"room_count":1,"room_index":0,
		"framework_context":{"resolved_build":resolved,"active_build":{"skills":["piercing_arrow"]}}})
	if not setup.ok:
		push_error("Practice range failed to start: %s" % setup)
		return
	battle.foes[0].practice = true
	field.begin_drill()
	battle.foes[0].x = battle.x+228
	_start_x = battle.x
	guide = Lesson.new()
	hud.report_changed.connect(guide.report_changed)
	hud.add_child(guide)
	goal = guide.exit_button
	goal.pressed.connect(_complete_drill)
	_update_guide()

func continues_in_place() -> bool:
	return battle.expedition != null


func start_session(data: Dictionary) -> Dictionary:
	var continuing := continues_in_place()
	var prior := Ledger.combine(_earlier_arrows,battle.arrow_trace) if continuing else {}
	var result := battle.start(data)
	if not result.ok:
		return result
	_earlier_arrows = prior
	_at_drop = ""
	_traits = {}
	if continuing:
		finished = false
		set_process(true)
		set_process_input(true)
		return result
	if drill or (battle.expedition!=null and battle.spire==null and battle.site==""):
		_record = ShotRecord.new()
		battle.shot_progress.connect(_record.observe)
	if data.get("presentation_enabled",true):
		field = Field.new()
		field.battle = battle
		gear_secured.connect(field.show_secured_gear)
		add_child(field)
		hud = Hud.new(true, drill)
		add_child(hud)
		hud.skill_one_requested.connect(_queue.bind("attack"))
		hud.skill_two_requested.connect(_queue.bind("mark"))
		hud.skill_three_requested.connect(_queue.bind("dash"))
		hud.technique_requested.connect(_queue)
		hud.dodge_requested.connect(_queue.bind("dodge"))
		hud.return_requested.connect(_leave)
		hud.report_changed.connect(field.set_report_visible)
		audio = Audio.new()
		add_child(audio)
		_refresh()
	set_process(true)
	set_process_input(true)
	return result

func score_intensity() -> int:
	if drill or finished:
		return 0
	if battle.spire != null:
		return 5
	if battle.boss_room and not battle.foes.is_empty():
		return 4
	if battle.foes.is_empty():
		return 1
	for flight in battle.arrows:
		if flight.count > 1:
			return 3
	return 2

func set_effects_volume(value: float) -> void:
	if audio != null:
		audio.set_volume(value)

func help_context() -> Dictionary:
	return {"auto":battle.auto, "drill":drill, "lesson":guide.current_lesson() if guide!=null else {},
		"level":battle.ranger_level, "skills":battle.skills.duplicate(),
		"spire":battle.spire!=null,"release":battle.spire!=null and battle.spire.kit[2]=="release",
		"proof":battle.site!="" and battle.spire==null, "band":battle.band,
		"prioritise":battle.prioritise, "casts":battle.shots, "hits":battle.hits}


func release_manual_controls() -> void:
	pending.clear()
	battle.pending.clear()
	held = false
	gathering = false
	input_suspended = true

func take_continuous_manual_input() -> RefCounted:
	return HeldAttack.new() if held and not input_suspended else null

func resume_continuous_manual_input(previous: RefCounted) -> void:
	held = previous is HeldAttack and Input.is_action_pressed("attack")

func defeat_presentation_ready() -> bool:
	return field == null or battle.outcome != "defeat" or field.death_time >= 0.65

func _last_leg() -> bool:
	return battle.config.room_index == battle.config.room_count - 1


func request_abandon() -> void:
	if not finished and not drill:
		_finish(true)

func _leave() -> void:
	if battle.outcome != "" and _last_leg():
		if battle.loot_queued:
			return
		if drill:
			_complete_drill()
		else:
			_finish()
		return
	var node := get_parent()
	while node != null:
		if node is SessionMenuHost:
			node.get_session_menu().open_menu()
			return
		node = node.get_parent()

func _queue(key: String) -> void:
	if not battle.auto:
		pending[key] = true

func _input(event: InputEvent) -> void:
	if not finished and _summit_victory() and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_finish()
		return
	if finished or battle.auto:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if drill:
			_complete_drill()
		elif battle.outcome == "victory" and not battle.loot_queued:
			_finish()
		return
	if event.is_action_released("loot_pickup"):
		gathering = false
	if event.is_action_released("attack"):
		held = false
	if event is InputEventMouseButton and event.pressed:
		if hud != null and hud.is_pointer_over_interface(event.position):
			return
		if event.button_index == MOUSE_BUTTON_LEFT and field != null:
			pending.aim = field.target_at(field.get_global_transform_with_canvas().affine_inverse() * event.position)
	for action in CONTROLS:
		if event.is_action_pressed(action):
			input_suspended = false
			_queue(CONTROLS[action])
			if action=="attack":
				held = true
				if field!=null:
					field.indicate_attempt(pending.get("aim",0))
			elif action == "loot_pickup":
				gathering = true

func _process(delta: float) -> void:
	elapsed += minf(delta,0.25)
	while elapsed >= 1.0/Battle.RATE and not finished:
		elapsed -= 1.0/Battle.RATE
		var action := pending
		pending = {}
		var move := Input.get_axis("move_left","move_right")
		if move==0:
			input_suspended = false
		action.move = 0.0 if input_suspended else move
		if held:
			action.attack = true
		if gathering:
			action.gather = true
		if battle.spire != null and not battle.auto and not input_suspended:
			for key in ["skill_2","skill_3"]:
				if Input.is_action_pressed(key):
					action[CONTROLS[key]] = true
		step_tick(action, false)
	if not finished:
		# Render through this frame, up to the last completed tick. At 30 Hz
		# the exact position is already available. At 60 Hz show the halfway
		# point first, then the contact position. Never extrapolate a hit.
		_refresh(frame_fraction(elapsed,delta))


static func frame_fraction(remainder: float, frame_seconds: float) -> float:
	return clampf((remainder+frame_seconds)*Battle.RATE,0.0,1.0)


func step_tick(action: Dictionary = {}, repaint := true) -> void:
	if finished:
		return
	var parts := battle.earned.size()
	battle.step(action)
	if field!=null:
		field.observe_tick()
	if battle.earned.size() > parts:
		proof_earned.emit(battle.earned.duplicate())
	if audio != null:
		for sound in battle.sounds:
			audio.handle_event(sound)
	if drill:
		walked = walked or (battle.moving and absf(battle.x-_start_x)>30)
		dodged = dodged or battle.mobility=="dodge"
		_update_guide()
	if not drill and battle.outcome != "":
		var through := battle.drops.is_empty()
		if not through and not battle.auto and not battle.loot_queued:
			through = battle.drops.all(func(drop): return battle.x - drop.position.x > Battle.Loot.CACHE_LEFT_BEHIND)
		if battle.outcome in ["defeat","timeout"]:
			_refresh()
			_finish()
		elif through and (not _last_leg() or battle.tick - battle.end_tick >= (SUMMIT_TICKS if _summit_victory() else 26)):
			_finish()
	if repaint and not finished:
		_refresh()

func _summit_victory() -> bool:
	return battle.outcome=="victory" and battle.spire!=null and battle.spire.id=="zero"


func _update_guide() -> void:
	if guide==null:
		return
	var direction := 0
	if walked and dodged and battle.hits==0 and not battle.foes.is_empty():
		var distance := float(battle.foes[0].x)-battle.x
		if absf(distance)>battle.stats.d:
			direction = 1 if distance>0 else -1
	guide.present(walked,dodged,battle.hits>0,direction,battle.tick)
	guide.chain(_record.best_hits(),battle.stats.p)

func _complete_drill() -> void:
	if goal!=null and goal.visible and not finished:
		finished = true
		drill_completed.emit()

func _finish(abandon := false) -> void:
	if finished:
		return
	finished = true
	set_process(false)
	set_process_input(false)
	var result := battle.finish(abandon and not _last_leg())
	result["arrow_trace"] = battle.arrow_trace.duplicate()
	if _record!=null and (_last_leg() or result.outcome=="defeat"):
		var best := _record.reading(battle.tick)
		if not best.is_empty():
			best.erase("age")
			result["best_shot"] = best
	if battle.spire != null:
		result["spire"] = battle.spire.report(battle.end_tick)
		result.outcome = battle.outcome
	if result.outcome=="abandoned":
		abandoned.emit(result)
	else:
		completed.emit(result)

func _refresh(fraction := 1.0) -> void:
	if field==null:
		return
	field.follow(fraction)
	_refresh_hud()


func _notification(what: int) -> void:
	# The language can change inside Pause. Refresh the timer and gear
	# prompts without moving the camera or advancing the battle.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and is_instance_valid(hud):
		_refresh_hud()
		field.queue_redraw()


func live_arrow_record() -> Dictionary:
	return Ledger.combine(_earlier_arrows,battle.arrow_trace)


func gear_prompt(ready: Dictionary) -> String:
	if battle.auto or battle.drops.is_empty():
		return ""
	var near := not ready.is_empty()
	# Conflicting cues send the Ranger away from the drop that F will take.
	# Follow the same authored-first priority as pickup_in_reach().
	var drop: Dictionary = ready if near else battle.drops[0]
	var item_name := battle.loot.item_name(drop,battle.immortal)
	var nameplate := Locale.text(item_name if not item_name.is_empty() else "Equipment")
	if near:
		return nameplate if gathering else "F  ·  " + nameplate
	var action := Locale.text("Move to %s") % nameplate if gathering else Locale.text("Hold F for gear")
	return "←  " + action if battle.x > drop.position.x else action + "  →"


# Only unpack the stats when the Ranger stops over an actual pickup.
# During combat or a running collection the usual single line stays put.
func inspect_nearby(ready: Dictionary) -> Dictionary:
	if ready.is_empty() or gathering or battle.loot_queued or battle.auto or battle.moving \
			or battle.mobility!="" or not battle.foes.is_empty():
		_at_drop = ""
		return {}
	var key := String(ready.loot_entity_id)
	if key!=_at_drop or battle.tick<_rest_tick:
		_at_drop = key
		_rest_tick = battle.tick
		_traits = battle.loot.inspect_drop(ready,battle.immortal)
	if battle.tick-_rest_tick<8:
		return {}
	return _traits


func shrine_prompt() -> String:
	var road := battle.expedition
	var recovery := road.shrine_recovery(battle)
	if recovery<=0:
		return Locale.text("Walk past  ·  Damage +40%")
	var health := Hud.TextScript.plain_number(recovery)
	if road.treasure:
		return Locale.text("Walk past  ·  Health +%s and damage +40%%") % health
	return Locale.text("F  ·  Heal %s HP     /     Walk past  ·  Damage +40%%") % health


static func colossus_cue(guardian: Dictionary, now: int) -> String:
	if guardian.until<=now:
		return "Phase 2" if guardian.phase==2 else "Phase 1"
	var move: String = COLOSSUS_ATTACKS.get(guardian.action,String(guardian.action).capitalize())
	# The last tick of a live telegraph still offers time to dodge.
	var tenths := ceili((guardian.until-now)/3.0)
	return "%s  ·  %s" % [Locale.text(move),Locale.text("%.1f s") % (tenths/10.0)]


func _refresh_hud() -> void:
	var t := battle.shot_target()
	var distance := INF if t.is_empty() else absf(t.x-battle.x)
	var marked := battle.by_id(battle.marked)
	var elite := ""
	for foe in battle.foes:
		if foe.elite:
			var rules: Array[String] = []
			for effect in battle.room.elite_rule_ids:
				if effect=="periodic_barrier":
					rules.append("periodic_barrier:active" if battle.shielded(foe) else "periodic_barrier:open")
				elif effect=="summon_reinforcements":
					rules.append("summon_reinforcements:used" if foe.summoned else "summon_reinforcements:ready")
				else:
					rules.append(effect)
			elite = ",".join(rules)
	var cue := ""
	if battle.boss_room and not t.is_empty():
		cue = colossus_cue(t,battle.tick)
	var ready := battle.pickup_in_reach()
	var near := not ready.is_empty()
	var hint := gear_prompt(ready)
	var offer := {}
	var label := _opponent_name(t)
	var ratio := float(t.get("hp",0))/float(t.get("max",1))
	# Once the guardian falls the trial hazards can keep running.
	# Retain life removed, excluding overkill, for the entire report.
	var life_limit := float(battle.guardian_health_limit if battle.boss_room else t.get("max",0))
	var objective := String({"hunt_elite":"Defeat Elite","timed_break":"Speed Clear"}.get(battle.room.objective_id,"Clear All Targets"))
	var road := battle.expedition
	var destination := battle.room.display_name as String
	var finished_route := _last_leg()
	if road != null:
		var scenery: String = road.destination if road.blend >= 0.5 else road.layout
		destination = "Slate Quarry" if scenery == "quarry_pass" else scenery.capitalize()
		if road.near_shrine(battle.x) and not battle.auto and not near:
			hint = shrine_prompt()
			offer = {"health":road.shrine_recovery(battle),"treasure":road.treasure}
		elif road.traveling and hint.is_empty() and not battle.auto and not battle.moving:
			hint = "D  ·  Continue east"
		if not road.finale() or road.traveling:
			objective = "Clear All Targets"
	if battle.boss_room and battle.site.is_empty() and battle.spire==null and (road==null or not road.traveling):
		objective = "Defeat Colossus"
	if battle.hunt_rank > 0:
		var region := "Ironfall" if battle.config.contract_id == Battle.Hunts.IRON else "Prism Ford"
		destination = Locale.text(region) + "  ·  " + "I".repeat(battle.hunt_rank)
	var won := battle.outcome == "victory" and finished_route
	if battle.site != "":
		var left := maxi(0, Battle.Roads.DURATION - battle.tick)
		var segment := mini(3, 1 + battle.tick / Battle.Roads.INTERVAL)
		var phase := Locale.text("Beam hit") if battle.missed else Locale.text("Survive")
		cue = Locale.text("Finish the guardian") if left == 0 else "%s  %d/3   ·   %.1f s" % [phase, segment, (1 + (left-1) % Battle.Roads.INTERVAL) / 30.0]
		label = Battle.Roads.SITES[battle.site][1]
	var danger := false
	if not battle.auto and distance > battle.stats.d and not t.is_empty():
		for strike in battle.attacks:
			if strike.start > battle.tick:
				continue
			var lane := battle.strike_bounds(strike)
			if battle.x >= lane.x - Battle.WALK_STEP and battle.x <= lane.y + Battle.WALK_STEP:
				danger = true
				break
		if not danger:
			for foe in battle.foes:
				var lane := battle.charge_bounds(foe)
				if battle.x > lane.x and battle.x < lane.y:
					danger = true
					break
	var tally := live_arrow_record()
	var snapshot := {
		"cooldown_ticks":{
			"piercing_arrow":battle.cooldown_ticks("piercing_arrow"),
			"basic_dodge":battle.cooldown_ticks("basic_dodge"),
			"hunter_mark":battle.cooldown_ticks("hunter_mark"),
			"dash":battle.cooldown_ticks("dash"),
		},
		"arrow_run":tally,"elapsed_seconds":(battle.end_tick if won else battle.tick)/Battle.RATE,"casts":battle.shots,
		"defeated":battle.defeated,"reproduction":battle.build.R,
		"arrow_speed":battle.stats.v,"in_flight":battle.arrows.size(),
		"danger":danger,
		"immortal": battle.immortal, "guardian": label if battle.site != "" else "Threshold Colossus",
		"ranger_level":battle.ranger_level, "volley_ticks":battle.counters.volley, "frost_ticks":battle.counters.frost,
		"nearest_distance":battle.nearest_distance(),
		"finish_offered":won and not battle.auto and not battle.loot_queued and not battle.drops.is_empty(),
		"end_age":battle.tick-battle.end_tick if won or battle.outcome=="defeat" else -1,
		"selected_mode":battle.config.mode, "battle_over":won or battle.outcome == "defeat", "battle_victory":won,
		"player_health":battle.hp,"player_health_max":battle.maximum,"has_boss":battle.boss_room and (road == null or not road.traveling),
		"room_display_name":"Training" if drill else destination, "objective_label":objective,
		"room_concept":battle.room.get("concept",""),"room_landmark":battle.room.get("landmark",""),
		"hazard_status":",".join(battle.room.hazard_ids) if not battle.room.hazard_ids.is_empty() else "None",
		"elite_status":elite if elite!="" else "None", "living_targets":battle.foes.size(),
		"phase_threshold":Battle.PHASE_TWO_AT if battle.boss_room and battle.spire==null and battle.site=="" else 0.0,
		"awakened":t.get("phase",1)==2,
		"boss_ratio_known":battle.boss_room, "boss_ratio":ratio, "boss_cue":cue, "boss_remaining":str(roundi(t.get("hp",0))),
		"boss_maximum":str(roundi(life_limit)),"damage":str(roundi(life_limit-t.get("hp",0))),
		"has_target":not t.is_empty(), "target_direction":signf(float(t.get("x",battle.x))-battle.x), "attack_target_label":label, "attack_target_health":t.get("hp",0),
		"attack_target_maximum_health":t.get("max",0), "target_in_range":distance<=battle.stats.d, "attack_target_in_range":distance<=battle.stats.d,
		"attack_cooldown_seconds":battle.counters.attack/30.0, "dodge_cooldown_seconds":battle.counters.dodge/30.0,
		"dash_cooldown_seconds":battle.counters.dash/30.0, "hunter_mark_cooldown_seconds":battle.counters.mark/30.0,
		"mark_target_in_range":distance<=battle.stats.d*Battle.Skills.HUNTER_MARK_RANGE_MULTIPLIER,
		"marked_entity_id":battle.marked, "marked_target_label":_opponent_name(marked),
		"hunter_mark_remaining_seconds":maxi(0,battle.mark_end-battle.tick)/30.0,
		"hunter_mark_equipped":"hunter_mark" in battle.skills, "dash_equipped":"dash" in battle.skills,
		"dash_active":battle.mobility=="dash", "attack_held":held, "attack_buffered":battle.pending.has("attack"),
		"attack_phase_label":"Draw" if battle.draw_id>0 else "",
		"ground_terms":inspect_nearby(ready),"shrine_offer":offer, "loot_prompt_text":hint, "loot_prompt_state":"near" if near else "far",
		"p":battle.stats.p,"lifetime":battle.stats.T,"distance":battle.stats.d,"growth_verified":true,
		"growth_type":battle.build.growth_classification,"g":battle.build.generation_count,
		"growth_snapshot_details":bool(battle.talents.get("growth_snapshot_details",false)),
		"growth_generation_time":battle.build.generation_time,
		"combo_step":battle.rhythm if battle.talents.has("three_skill_rhythm_windup_ticks") else 0,
		"quickdraw_age":battle.quickdraw_age(), "stored_damage":battle.reserve,
		"feedback":"%d" % battle.hits, "talent_skill_overrides":battle.talents,
	}
	if not drill and field!=null:
		snapshot.inspected = field.inspected_foe()
	if objective=="Speed Clear" and battle.outcome=="":
		snapshot.speed_goal = battle.speed_goal_ticks()/float(Battle.RATE)
	if battle.site!="":
		var site := String(battle.site)
		var bank: Array = battle.config.framework_context.get("saved_proofs",[])
		var left := maxi(0,Battle.Roads.DURATION-battle.tick)
		var segment := 1+battle.tick/Battle.Roads.INTERVAL if left>0 else 0
		snapshot.proof_marks = ProofMarks.seals(site,bank) | ProofMarks.seals(site,battle.earned)
		snapshot.proof_tick = battle.tick
		snapshot.proof_interval = segment
		snapshot.proof_missed = battle.missed
		if t.is_empty():
			snapshot.guardian = Battle.Roads.SITES[site][0]
			snapshot.proof_clock = "%.1f s" % (float(left)/Battle.RATE)
			snapshot.boss_ratio = float(left)/Battle.Roads.DURATION
			var instruction: String = {"iron":"Evade the hammers","prism":"Avoid the blue beams",
				"blight":"Stay clear of the rot","hush":"Dodge the pulses"}[site]
			if battle.missed:
				instruction = "Beam hit"
			if segment==0:
				snapshot.boss_cue = Locale.text("Trial complete" if snapshot.proof_marks==15 else "Guardian defeated")
			else:
				snapshot.boss_cue = "%s  ·  %d/3" % [Locale.text(instruction),segment]
	if road != null:
		snapshot.journey_progress = float(road.cleared) / road.total
		snapshot.might_waves = mini(road.charges, road.total-road.cleared)
	if battle.spire == null:
		snapshot.peak_arrows = int(tally.peak)
	if battle.spire != null:
		var run := battle.spire
		var clock := maxi(0,run.limit-(battle.end_tick if won else battle.tick))
		if _summit_victory():
			snapshot.summit_time = float(battle.end_tick)/Battle.RATE
		snapshot.can_seal = run.can_mark(battle.tick)
		snapshot.direct_release = "release" in run.kit
		snapshot.sealed = run.sealed!=null
		snapshot.weave = {
			"seal":Battle.SpirePath.NAMES[run.kit[1]][0], "path":Battle.SpirePath.NAMES[run.kit[4]][0],
			"site":run.id, "crown":"crown" in run.kit,
			"charge":run.charge,"cost":run.cost(),"beats":mini(3,run.beats) if run.pattern() else -1,
			"loops":run.loops,"breaks":run.breaks,"retained":run.retained!=null,
			"streak":run.current_returns(),
			"remaining":maxi(0,run.deadline-battle.tick) if run.retained!=null or run.sealed!=null else 0,"window":run.window,
			"notice":run.last_notice if battle.tick-run.notice_tick<25 else "",
			"split":run.pending!=null,"silenced":battle.tick<run.silence_until,
			"ward":maxi(0,run.ward_until-battle.tick) if "guard" in run.kit else -1,
		}
		var phase := "Space"
		if run.sealed != null:
			phase = "E"
		elif snapshot.can_seal and battle.counters.mark==0:
			phase = "Q"
		var term := run.ledger.peak.label() + (" / 2" if run.ledger.peak_half else "")
		var prompt := Locale.text("Charge  %d/%d") % [run.charge,run.cost()]
		if run.sealed != null:
			prompt = Locale.text("Sealed") + "  %.1fs" % (maxi(0,run.deadline-battle.tick)/30.0)
		if not battle.auto:
			prompt = phase + "   " + prompt
		if run.last_notice != "" and battle.tick-run.notice_tick < 25:
			prompt = Locale.text(run.last_notice)
		snapshot.guardian = Battle.SpirePath.ROUTES[run.id][1]
		snapshot.attack_target_label = snapshot.guardian
		snapshot.marked_target_label = snapshot.guardian
		snapshot.boss_ratio = float(clock)/run.limit
		var seconds := ceili(clock/float(Battle.RATE))
		snapshot.spire_clock = "%d:%02d"%[seconds/60,seconds%60]
		snapshot.boss_remaining = term
		snapshot.boss_maximum = run.ledger.target.label()
		snapshot.damage = term
		snapshot.boss_cue = "%s     ·     %s → %s" % [prompt,term,snapshot.boss_maximum]
	if battle.auto and _record!=null:
		snapshot.best_shot = _record.reading(battle.tick)
	hud.present(snapshot)

static func _opponent_name(foe: Dictionary) -> String:
	var kind: String = foe.get("kind","")
	return "Threshold Colossus" if kind==Battle.BOSS else String(Battle.LABELS.get(kind,""))
