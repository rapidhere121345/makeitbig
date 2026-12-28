extends ArenaRunNode
## Composition boundary for horizontal combat and the opening drill.
signal drill_completed
signal proof_earned(parts: Array)
const Battle := preload("res://src/game/side_battle.gd")
const Field := preload("res://src/presentation/side_field.gd")
const Hud := preload("res://src/presentation/arena_hud.gd")
const Audio := preload("res://src/presentation/combat_feedback_audio.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const Plan := preload("res://src/game/contract_plan.gd")
const CONTROLS := {"attack":"attack","dodge":"dodge","skill_2":"mark","skill_3":"dash","volley":"volley","frost":"frost","loot_pickup":"pickup"}
class HeldAttack extends RefCounted:
	pass

var battle := Battle.new()
var field: Field
var hud: Hud
var audio: Audio
var pending := {}
var held := false
var gathering := false
var elapsed := 0.0
var finished := false
var drill := false
var walked := false
var dodged := false
var guide: Label
var goal: Button
var input_suspended := false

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
	battle.foes[0].next = 2147483647
	battle.foes[0].x = battle.x+228
	guide = Label.new()
	guide.theme = Shell.create()
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.add_theme_font_size_override("font_size", 23)
	guide.add_theme_constant_override("outline_size", 5)
	guide.add_theme_color_override("font_outline_color", Color("081120"))
	guide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide.position = Vector2(310, 10)
	guide.size = Vector2(660,62)
	hud.add_child(guide)
	goal = Button.new()
	goal.theme = guide.theme
	goal.position = Vector2(485, 96)
	goal.size = Vector2(310,52)
	goal.text = "Enter Hearthside"
	goal.pressed.connect(_complete_drill)
	Shell.apply_primary_button(goal)
	field.add_child(goal)
	_update_guide()

func continues_in_place() -> bool:
	return battle.expedition != null


func start_session(data: Dictionary) -> Dictionary:
	var continuing := continues_in_place()
	var result := battle.start(data)
	if not result.ok:
		return result
	if continuing:
		finished = false
		set_process(true)
		set_process_input(true)
		return result
	if data.get("presentation_enabled",true):
		field = Field.new()
		field.battle = battle
		add_child(field)
		hud = Hud.new(true, drill)
		add_child(hud)
		hud.skill_one_requested.connect(_queue.bind("attack"))
		hud.skill_two_requested.connect(_queue.bind("mark"))
		hud.skill_three_requested.connect(_queue.bind("dash"))
		hud.technique_requested.connect(_queue)
		hud.dodge_requested.connect(_queue.bind("dodge"))
		hud.return_requested.connect(_leave)
		audio = Audio.new()
		add_child(audio)
		_refresh()
	set_process(true)
	set_process_input(true)
	return result

func set_effects_volume(value: float) -> void:
	if audio != null:
		audio.set_volume(value)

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
		_refresh(elapsed * Battle.RATE)

func step_tick(action: Dictionary = {}, repaint := true) -> void:
	if finished:
		return
	var parts := battle.earned.size()
	battle.step(action)
	if battle.earned.size() > parts:
		proof_earned.emit(battle.earned.duplicate())
	if audio != null:
		for sound in battle.sounds:
			audio.handle_event(sound)
	if drill:
		walked = walked or (battle.moving and absf(battle.x-410)>30)
		dodged = dodged or battle.mobility=="dodge"
		_update_guide()
	if not drill and battle.outcome != "":
		var through := battle.drops.is_empty()
		if not through and not battle.auto and not battle.loot_queued:
			through = battle.drops.all(func(drop): return battle.x - drop.position.x > Battle.Loot.CACHE_LEFT_BEHIND)
		if battle.outcome in ["defeat","timeout"]:
			_refresh()
			_finish()
		elif through and (not _last_leg() or battle.tick - battle.end_tick >= 26):
			_finish()
	if repaint and not finished:
		_refresh()

func _update_guide() -> void:
	if guide==null:
		return
	goal.visible = walked and dodged and battle.hits>0
	if not walked:
		guide.text = "1 / 3    A or D     Walk along the road"
	elif not dodged:
		guide.text = "2 / 3    Shift     Dodge toward the target"
	elif battle.hits==0:
		guide.text = "3 / 3    Space     Move closer and fire" if absf(battle.foes[0].x-battle.x)>battle.stats.d else "3 / 3    Space     Fire at the target"
	else:
		guide.text = "Training complete"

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
	var t := battle.target()
	var distance := INF if t.is_empty() else absf(t.x-battle.x)
	var marked := battle.by_id(battle.marked)
	var elite := ""
	for foe in battle.foes:
		if foe.elite:
			elite = "periodic_barrier:active" if battle.shielded(foe) else ",".join(battle.room.elite_rule_ids)
	var cue := ""
	if battle.boss_room and not t.is_empty():
		cue = "Phase 2" if t.phase==2 else "Phase 1"
		if t.until>battle.tick:
			cue = "%s  ·  %.1f s" % [Locale.text(String(t.action).capitalize()), (t.until-battle.tick)/30.0]
	var hint := ""
	var near := false
	if not battle.auto and not battle.drops.is_empty():
		var drop: Dictionary = battle.drops[0]
		var ready := battle.pickup_in_reach()
		near = not ready.is_empty()
		if near:
			var item_name := battle.loot.item_name(ready)
			hint = "F  ·  " + Locale.text(item_name) if not item_name.is_empty() else "F  ·  Collect equipment"
		elif battle.x > drop.position.x:
			hint = "←  " + Locale.text("Hold F for gear")
		else:
			hint = Locale.text("Hold F for gear") + "  →"
	var label := String(Battle.LABELS.get(t.get("kind",""),""))
	var ratio := float(t.get("hp",0))/float(t.get("max",1))
	var objective := String({"hunt_elite":"Hunt Elite","timed_break":"Timed Break"}.get(battle.room.objective_id,"Clear All Targets"))
	var road := battle.expedition
	var destination := battle.room.display_name as String
	var finished_route := _last_leg()
	if road != null:
		var scenery: String = road.destination if road.blend >= 0.5 else road.layout
		destination = "Slate Quarry" if scenery == "quarry_pass" else scenery.capitalize()
		if road.near_shrine(battle.x) and not battle.auto and not near:
			hint = "Treasure  ·  Healing and power" if road.treasure else "F  ·  Heal 40%     /     Pass for +40% power"
		elif road.traveling and hint.is_empty() and not battle.auto and not battle.moving:
			hint = "D  ·  Continue east"
		if not road.finale() or road.traveling:
			objective = "Clear All Targets"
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
	var snapshot := {
		"immortal": battle.immortal, "guardian": label if battle.site != "" else "Threshold Colossus",
		"ranger_level":battle.ranger_level, "volley_ticks":battle.counters.volley, "frost_ticks":battle.counters.frost,
		"nearest_distance":battle.nearest_distance(),
		"selected_mode":battle.config.mode, "battle_over":won or battle.outcome == "defeat", "battle_victory":won,
		"player_health":battle.hp,"player_health_max":battle.maximum,"has_boss":battle.boss_room and (road == null or not road.traveling),
		"room_display_name":"Training" if drill else destination, "objective_label":objective,
		"room_concept":battle.room.get("concept",""),"room_landmark":battle.room.get("landmark",""),
		"hazard_status":",".join(battle.room.hazard_ids) if not battle.room.hazard_ids.is_empty() else "None",
		"elite_status":elite if elite!="" else "None", "living_targets":battle.foes.size(),
		"boss_ratio_known":battle.boss_room, "boss_ratio":ratio, "boss_cue":cue, "boss_remaining":str(roundi(t.get("hp",0))),
		"boss_maximum":str(roundi(t.get("max",0))),"damage":str(roundi(t.get("max",0)-t.get("hp",0))),
		"has_target":not t.is_empty(), "attack_target_label":label, "attack_target_health":t.get("hp",0),
		"attack_target_maximum_health":t.get("max",0), "target_in_range":distance<=battle.stats.d, "attack_target_in_range":distance<=battle.stats.d,
		"attack_cooldown_seconds":battle.counters.attack/30.0, "dodge_cooldown_seconds":battle.counters.dodge/30.0,
		"dash_cooldown_seconds":battle.counters.dash/30.0, "hunter_mark_cooldown_seconds":battle.counters.mark/30.0,
		"mark_target_in_range":distance<=battle.stats.d*Battle.Skills.HUNTER_MARK_RANGE_MULTIPLIER,
		"marked_entity_id":battle.marked, "marked_target_label":Battle.LABELS.get(marked.get("kind",""),""),
		"hunter_mark_remaining_seconds":maxi(0,battle.mark_end-battle.tick)/30.0,
		"hunter_mark_equipped":"hunter_mark" in battle.skills, "dash_equipped":"dash" in battle.skills,
		"dash_active":battle.mobility=="dash", "attack_held":held, "attack_buffered":battle.pending.has("attack"),
		"attack_phase_label":"Draw" if battle.draw_id>0 else "", "loot_prompt_text":hint, "loot_prompt_state":"near" if near else "far",
		"p":battle.stats.p,"lifetime":battle.stats.T,"distance":battle.stats.d,"growth_verified":true,
		"growth_type":battle.build.growth_classification,"g":battle.build.generation_count,
		"growth_snapshot_details":true,"growth_generation_time":battle.build.generation_time,
		"feedback":"%d" % battle.hits, "talent_skill_overrides":battle.talents,
	}
	if road != null:
		snapshot.journey_progress = float(road.cleared) / road.total
		if road.charges > 0:
			snapshot.resource_state = tr("DMG +40%") + "  " + "◆".repeat(road.charges)
	if battle.spire != null:
		var run := battle.spire
		var clock := maxi(0,run.limit-battle.tick)
		var phase := "E" if run.sealed != null else ("Q" if run.ready() else "Space")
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
		snapshot.spire_clock = "%ds" % ceili(clock/30.0)
		snapshot.boss_remaining = term
		snapshot.boss_maximum = run.ledger.target.label()
		snapshot.damage = term
		snapshot.boss_cue = "%s     ·     %s → %s" % [prompt,term,snapshot.boss_maximum]
	hud.present(snapshot)
