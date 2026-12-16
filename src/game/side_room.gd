extends ArenaRunNode
## Composition boundary for horizontal combat and the opening drill.
signal drill_completed
const Battle := preload("res://src/game/side_battle.gd")
const Field := preload("res://src/presentation/side_field.gd")
const Hud := preload("res://src/presentation/arena_hud.gd")
const Audio := preload("res://src/presentation/combat_feedback_audio.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const Plan := preload("res://src/game/contract_plan.gd")
const CONTROLS := {"attack":"attack","dodge":"dodge","skill_2":"mark","skill_3":"dash","loot_pickup":"pickup"}
class HeldAttack extends RefCounted:
	pass

var battle := Battle.new()
var field: Field
var hud: Hud
var audio: Audio
var pending := {}
var held := false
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
	guide.add_theme_font_size_override("font_size",26)
	guide.add_theme_stylebox_override("normal",Shell.slate_panel(Color("876a49"),Color("121923ed")))
	guide.position = Vector2(310,111)
	guide.size = Vector2(660,62)
	field.add_child(guide)
	goal = Button.new()
	goal.theme = guide.theme
	goal.position = Vector2(485,192)
	goal.size = Vector2(310,52)
	goal.text = "Enter Hearthside"
	goal.pressed.connect(_complete_drill)
	Shell.apply_primary_button(goal)
	field.add_child(goal)
	_update_guide()

func start_session(data: Dictionary) -> Dictionary:
	var result := battle.start(data)
	if not result.ok:
		return result
	if data.get("presentation_enabled",true):
		field = Field.new()
		field.battle = battle
		add_child(field)
		hud = Hud.new()
		add_child(hud)
		hud.skill_one_requested.connect(_queue.bind("attack"))
		hud.skill_two_requested.connect(_queue.bind("mark"))
		hud.skill_three_requested.connect(_queue.bind("dash"))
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
	input_suspended = true

func take_continuous_manual_input() -> RefCounted:
	return HeldAttack.new() if held and not input_suspended else null

func resume_continuous_manual_input(previous: RefCounted) -> void:
	held = previous is HeldAttack and Input.is_action_pressed("attack")

func defeat_presentation_ready() -> bool:
	return field == null or battle.outcome != "defeat" or field.death_time >= 0.65

func request_abandon() -> void:
	if not finished and not drill:
		_finish()

func _leave() -> void:
	if battle.outcome!="":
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
	if event.is_action_released("attack"):
		held = false
	if event is InputEventMouseButton and event.pressed:
		if hud != null and hud.is_pointer_over_interface(event.position):
			return
		if event.button_index == MOUSE_BUTTON_LEFT and field != null:
			var closest := 85.0
			pending.aim = 0
			for foe in battle.foes:
				var distance := absf(field.screen_x(foe.x)-event.position.x)
				if distance < closest:
					closest = distance
					pending.aim = foe.id
	for action in CONTROLS:
		if event.is_action_pressed(action):
			input_suspended = false
			_queue(CONTROLS[action])
			if action=="attack":
				held = true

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
		step_tick(action)

func step_tick(action: Dictionary = {}) -> void:
	if finished:
		return
	battle.step(action)
	if audio != null:
		for sound in battle.sounds:
			audio.handle_event(sound)
	if drill:
		walked = walked or (battle.moving and absf(battle.x-410)>30)
		dodged = dodged or battle.mobility=="dodge"
		_update_guide()
	_refresh()
	if not drill and battle.outcome!="":
		if battle.outcome=="defeat" or (battle.tick-battle.end_tick>=26 and battle.drops.is_empty()):
			_finish()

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

func _finish() -> void:
	if finished:
		return
	finished = true
	set_process(false)
	set_process_input(false)
	var result := battle.finish()
	if result.outcome=="abandoned":
		abandoned.emit(result)
	else:
		completed.emit(result)

func _refresh() -> void:
	if field==null:
		return
	field.follow()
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
	if not battle.drops.is_empty():
		near = absf(battle.x-battle.drops[0].position.x)<=battle.drops[0].pickup_radius
		hint = "F  ·  Collect equipment" if near else ("Loot to the left" if battle.x>battle.drops[0].position.x else "Loot to the right")
	var label := String(Battle.LABELS.get(t.get("kind",""),""))
	var ratio := float(t.get("hp",0))/float(t.get("max",1))
	var objective := String({"hunt_elite":"Hunt Elite","timed_break":"Timed Break"}.get(battle.room.objective_id,"Clear All Targets"))
	hud.present({
		"selected_mode":battle.config.mode, "battle_over":battle.outcome!="", "battle_victory":battle.outcome=="victory",
		"player_health":battle.hp,"player_health_max":battle.maximum,"has_boss":battle.boss_room,
		"room_count":battle.config.room_count, "room_index":battle.config.room_index,
		"room_display_name":"Training" if drill else battle.room.display_name, "objective_label":objective,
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
	})
