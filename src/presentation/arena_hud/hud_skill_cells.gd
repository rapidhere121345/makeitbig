class_name ArenaHudSkillCells
extends RefCounted
## The action cells of the combat HUD, extracted from ArenaHud. This
## collaborator builds the icon/key/state/cooldown buttons, derives each cell's
## state, tone and tooltip from the authoritative snapshot, and re-emits presses
## through the HUD's own signals, so the HUD keeps its public signal contract.

const SkillRules := preload("res://src/content/ranger_skill_rules.gd")
const MOBILITY_BUFFER_SECONDS := float(SkillRules.MOBILITY_INPUT_BUFFER_TICKS) / SkillRules.TICKS_PER_SECOND
const EarlySkillRegistryScript = preload("res://src/content/early_skill_registry.gd")
const PlayerReadableBuildScript = preload("res://src/presentation/player_readable_build.gd")
const StyleScript = preload("res://src/presentation/arena_hud/hud_style.gd")
const TextScript = preload("res://src/presentation/arena_hud/hud_text.gd")

const Pixels := preload("res://src/presentation/hud_pixel_art.gd")
const Glyph := preload("res://src/presentation/hud_glyph.gd")
const Disc := preload("res://src/presentation/arena_hud/action_disc.gdshader")
const ArtSets := preload("res://src/presentation/art/art_sets.gd")
const SKILL_SHEET := preload(ArtSets.UI_HUD_V01 + "/skill_quartet.png")
const SKILL_ICON_DISPLAY: float = 58.0
const SKILL_CELL_MINIMUM := Vector2(96.0, 100.0)
const SKILL_STATE_SIZE := Vector2(96.0, 24.0)
const SKILL_STATE_FONT_SIZE: int = 18
const SKILL_KEY_FONT_SIZE: int = 19
const SKILL_NAME_FONT_SIZE: int = 19
const SKILL_SLOTS: Array[Dictionary] = [
	{"node_name": "Skill1Button", "slot_id": "piercing_arrow", "title": "Piercing"},
	{"node_name": "Skill2Button", "slot_id": "hunter_mark", "title": "Mark"},
	{"node_name": "Skill3Button", "slot_id": "dash", "title": "Dash"},
	{"node_name": "DodgeButton", "slot_id": "basic_dodge", "title": "Dodge"},
]
const SLOT_PRIMARY_KEYS := {
	"Skill1Button": "Space",
	"Skill2Button": "Q",
	"Skill3Button": "E",
	"DodgeButton": "Shift",
}

const Setting := preload("res://src/presentation/arena_hud/skill_setting.gd")
const Emblems := preload("res://src/presentation/combat_skill_icons.gd")


var _hud
var _style: StyleScript
var _skill_registry = EarlySkillRegistryScript.new()
var _player_readable = PlayerReadableBuildScript.new()
var _cell_buttons: Dictionary = {}
var _cell_icons: Dictionary = {}
var _cell_states: Dictionary = {}
var _cell_progress: Dictionary = {}
var _cooldown_masks: Dictionary = {}
var _cell_details: Dictionary = {}
var _skill_overrides: Dictionary = {}
var _durations: Dictionary = {}
var _spire := false
var _direct := false


func _init(hud, style: StyleScript) -> void:
	_hud = hud
	_style = style


func load_registry() -> void:
	_skill_registry.load_all()


## Full authoritative copy for one cell, including what the compact layout cannot
## fit. Never returns an invented value.
func detail_for(node_name: String) -> String:
	return String(_cell_details.get(node_name, ""))


func icon_for(node_name: String) -> Texture2D:
	var icon: TextureRect = _cell_icons.get(node_name)
	return null if icon == null else icon.texture


## Read-only evidence for tests and scene inspection. Values remain snapped to
## actual control geometry; no ideal layout is reported.
func cooldown_progress_for(node_name: String) -> float:
	var bar: ProgressBar = _cell_progress.get(node_name)
	return 0.0 if bar == null else bar.value


func all_controls_visible() -> bool:
	for node_name: String in SLOT_PRIMARY_KEYS.keys():
		var button: Button = _cell_buttons.get(node_name)
		if button == null or not button.visible:
			return false
	return true


## Use the four quadrants of the original illustration. Inset each by
## four source pixels so the neighboring tile never bleeds into the rim.
static func _illustration(index: int) -> AtlasTexture:
	var icon := AtlasTexture.new()
	icon.atlas = SKILL_SHEET
	var cell := SKILL_SHEET.get_size() / 2
	icon.region = Rect2(Vector2(index % 2, index / 2) * cell, cell).grow(-4)
	icon.filter_clip = true
	return icon


## State overlays the icon while the binding and name stay in place. The
## button stays the only interactive node, so the existing signal contract is unchanged.
func build_cell(slot: Dictionary) -> Button:
	var node_name := String(slot["node_name"])
	var button := Setting.new() if _hud.compact else Button.new()
	button.name = node_name
	button.text = ""
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Setting.CELL if _hud.compact else SKILL_CELL_MINIMUM
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var technique: Dictionary = SkillRules.TECHNIQUES.get(node_name, {})
	if technique.is_empty():
		button.pressed.connect(func() -> void: _request_for(node_name))
	else:
		button.pressed.connect(func(): _hud.technique_requested.emit(node_name))
	_cell_buttons[node_name] = button

	var icon := TextureRect.new()
	icon.name = "SkillIcon"
	icon.position = Vector2(19, 4)
	icon.size = Vector2(SKILL_ICON_DISPLAY, SKILL_ICON_DISPLAY)
	icon.custom_minimum_size = Vector2(SKILL_ICON_DISPLAY, SKILL_ICON_DISPLAY)
	icon.texture = _illustration(SKILL_SLOTS.find(slot)) if technique.is_empty() else Pixels.texture(node_name)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if technique.is_empty() else CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	_cell_icons[node_name] = icon

	# Uncover the illustration clockwise. Both indicators use the same
	# registry duration and remain hidden when the duration is unknown.
	var mask := TextureProgressBar.new()
	mask.name = "CooldownMask"
	var shade := GradientTexture2D.new()
	shade.width = 58
	shade.height = 58
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("040918c0"), Color("010410bb")])
	mask.texture_progress = shade
	mask.fill_mode = TextureProgressBar.FILL_COUNTER_CLOCKWISE
	mask.max_value = 1.0
	mask.step = 0.001
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.visible = false
	icon.add_child(mask)
	_cooldown_masks[node_name] = mask

	var key_label := _style.named_label("PrimaryKey")
	key_label.text = String(SLOT_PRIMARY_KEYS.get(node_name, technique.get("key", "")))
	var key_width := 64.0 if key_label.text.length() > 1 else 32.0
	key_label.position = Vector2(48 - key_width * 0.5, 46)
	key_label.size = Vector2(key_width, 25)
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.add_theme_stylebox_override("normal", StyleScript.plate(Color("091018f8"), Color("c5b087"), 5))
	key_label.add_theme_font_size_override("font_size", SKILL_KEY_FONT_SIZE)
	key_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.add_theme_color_override("font_color", Color("fff7df"))
	key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(key_label)

	var state_label := _style.named_label("SkillState")
	state_label.position = Vector2(0, 13)
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_label.add_theme_constant_override("outline_size", 4)
	state_label.size = SKILL_STATE_SIZE
	state_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	state_label.add_theme_font_size_override("font_size", SKILL_STATE_FONT_SIZE)
	# The combat face is deliberately one line. Complete authoritative wording stays
	# in the cell tooltip/detail instead of growing the dock over the battlefield.
	state_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	state_label.clip_text = true
	state_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(state_label)
	_cell_states[node_name] = state_label

	var progress := ProgressBar.new()
	progress.name = "CooldownProgress"
	progress.show_percentage = false
	progress.min_value = 0.0
	progress.max_value = 1.0
	progress.step = 0.001
	progress.value = 0.0
	progress.position = Vector2(19, 41)
	progress.size = Vector2(58, 4)
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	StyleScript.style_progress(progress, StyleScript.COLOR_BONE)
	button.add_child(progress)
	_cell_progress[node_name] = progress

	var name_label := _style.named_label("SkillName")
	name_label.text = String(slot["title"])
	name_label.position = Vector2(0, 75)
	name_label.add_theme_constant_override("outline_size", 4)
	name_label.size = SKILL_STATE_SIZE
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", SKILL_NAME_FONT_SIZE)
	name_label.clip_text = true
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(name_label)
	if _hud.compact:
		Glyph.clear_chrome(button)
		var center := Setting.CELL.x/2
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = Emblems.emblem(slot.slot_id)
		icon.position = Vector2(center-29,7)
		state_label.size.x = Setting.CELL.x
		key_label.position.x = center-key_width/2
		name_label.hide()
		key_label.position.y = 63
		key_label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		state_label.position.y = 21
		state_label.add_theme_constant_override("outline_size",6)
		var disc := ShaderMaterial.new()
		disc.shader = Disc
		icon.material = disc
		button.mouse_entered.connect(func(): disc.set_shader_parameter("highlight", 1.0))
		button.mouse_exited.connect(func(): disc.set_shader_parameter("highlight", 0.0))
	return button


func update(snapshot: Dictionary, is_auto: bool, battle_over: bool) -> void:
	_durations = snapshot.get("cooldown_ticks",{})
	_spire = snapshot.has("can_seal")
	_direct = bool(snapshot.get("direct_release",false))
	_skill_overrides = (snapshot.get("talent_skill_overrides", {}) as Dictionary).duplicate(true)
	var attack_cooldown := maxf(0.0, float(snapshot.get("attack_cooldown_seconds", 0.0)))
	var mark_cooldown := maxf(0.0, float(snapshot.get("hunter_mark_cooldown_seconds", 0.0)))
	var dash_cooldown := maxf(0.0, float(snapshot.get("dash_cooldown_seconds", 0.0)))
	var dodge_cooldown := maxf(0.0, float(snapshot.get("dodge_cooldown_seconds", 0.0)))
	var has_target := bool(snapshot.get("has_target", false))
	var target_in_range := bool(snapshot.get("target_in_range", false))
	# Attack targeting can be narrower than the arena's nearby-target query. Keep the
	# legacy values as API defaults so snapshots from before the pointer contract retain
	# both their wording and their enabled state.
	var attack_has_target := bool(snapshot.get("attack_has_target", has_target))
	var attack_target_in_range := bool(snapshot.get("attack_target_in_range", target_in_range))
	var attack_target_source := String(snapshot.get("attack_target_source", ""))
	var attack_target_status := String(snapshot.get("attack_target_status", "none"))
	var mark_equipped := bool(snapshot.get("hunter_mark_equipped", false))
	# Loose string pays on Mark. There is never a seal left for Dash.
	var dash_equipped := bool(snapshot.get("dash_equipped", false)) and not (_spire and _direct)
	var seal_ready := not _spire or bool(snapshot.get("sealed",false))
	if _hud.compact:
		var row := (_cell_buttons.Skill1Button as Button).get_parent() as GridContainer
		var count := 2 + int(mark_equipped) + int(dash_equipped)
		_cell_buttons.Skill2Button.visible = mark_equipped
		_cell_buttons.Skill3Button.visible = dash_equipped
		for key in SkillRules.TECHNIQUES:
			var rule: Dictionary = SkillRules.TECHNIQUES[key]
			var unlocked: bool = int(snapshot.get("ranger_level", 1)) >= rule.level
			_cell_buttons[key].visible = unlocked
			if not unlocked:
				continue
			count += 1
			var seconds := float(snapshot.get(key + "_ticks", 0)) / SkillRules.TICKS_PER_SECOND
			var reachable := has_target and attack_target_in_range
			if key == "frost":
				reachable = float(snapshot.get("nearest_distance", INF)) <= float(rule.radius)
			var tone := _tone_for(is_auto, battle_over, seconds > 0, reachable, true)
			var title := String(rule.key) + "  ·  " + tr(rule.title)
			var info := title + "\n" + tr(rule.tip)
			if not reachable:
				info += "\n" + tr("Out of Range" if has_target else "No Target")
			_apply_cell(key, "", info, tone, tone != "ready", seconds)
		var index := 0
		for child: Setting in row.get_children():
			if child.visible:
				child.set_ends(index==0,index==count-1)
				index += 1
		var half := count*Setting.CELL.x*0.5
		row.offset_left = -half
		row.offset_right = half
	var mark_in_range := bool(snapshot.get("mark_target_in_range", false)) and bool(snapshot.get("can_seal",true))
	var mark_remaining := maxf(0.0, float(snapshot.get("hunter_mark_remaining_seconds", 0.0)))
	var marked_id := int(snapshot.get("marked_entity_id", 0))
	var marked_target_label := String(snapshot.get("marked_target_label", "")).strip_edges()
	if marked_target_label.is_empty():
		marked_target_label = "Target"
	var mark_active := marked_id > 0 and mark_remaining > 0.0
	var dash_active := bool(snapshot.get("dash_active", false))
	var attack_phase_label := "" if battle_over else String(snapshot.get("attack_phase_label", ""))
	var attack_held := not battle_over and bool(snapshot.get("attack_held", false))
	var attack_buffered := not battle_over and bool(snapshot.get("attack_buffered", false))
	var attack_request_open := bool(snapshot.get("attack_request_open", attack_cooldown <= 0.0))

	var attack_state := TextScript.action_state(is_auto, battle_over, attack_cooldown, attack_has_target, attack_target_in_range)
	if is_auto:
		if not attack_phase_label.is_empty():
			attack_state = "%s\nProxy Cast" % attack_phase_label
	elif attack_target_source == "pointer":
		var pointer_state := TextScript.pointer_target_state(attack_target_status, attack_has_target, attack_target_in_range)
		if not attack_phase_label.is_empty():
			attack_state = attack_phase_label
			if attack_buffered and pointer_state == "Pointer Lock":
				attack_state += "\nTarget Lock Buffered"
			elif not pointer_state.is_empty():
				attack_state += "\n%s" % pointer_state
		elif attack_buffered and pointer_state == "Pointer Lock":
			attack_state = "Target Lock Buffered"
		elif attack_buffered:
			attack_state = "Target Lock Buffered"
		elif attack_held:
			attack_state = pointer_state if not pointer_state.is_empty() else "Pointer Lock"
		elif not battle_over and attack_cooldown <= 0.0 and not pointer_state.is_empty():
			attack_state = pointer_state
	elif not attack_phase_label.is_empty():
		attack_state = attack_phase_label
		if attack_buffered:
			attack_state += "\nNext Shot Buffered"
		elif attack_held:
			attack_state += "\nHold to Repeat"
	elif attack_buffered:
		attack_state = "Next Shot Buffered"
	elif attack_held:
		attack_state = "Hold to Repeat"
	var attack_active := not attack_phase_label.is_empty() or attack_buffered or (attack_held and not is_auto)
	if (_hud.compact or attack_target_source=="pointer") and (not attack_has_target or not attack_target_in_range) and attack_phase_label.is_empty():
		attack_active = false
	var attack_tone := "active" if attack_active else _tone_for(is_auto, battle_over, attack_cooldown > 0.0, attack_has_target and attack_target_in_range, true)
	var attack_disabled := is_auto or battle_over or not attack_request_open or not attack_has_target or not attack_target_in_range
	var attack_live_detail := TextScript.cooldown_text(attack_cooldown) if attack_cooldown > 0.0 else ""
	_apply_cell("Skill1Button", attack_state, attack_state, attack_tone, attack_disabled, attack_cooldown)

	var mark_state := "Unequipped"
	if mark_equipped:
		if is_auto:
			mark_state = "AUTO Locked"
		elif battle_over:
			mark_state = "Combat Ended"
		elif mark_active:
			mark_state = "%s\nRemaining %.1fs" % [marked_target_label, mark_remaining]
		elif mark_cooldown > 0.0:
			mark_state = TextScript.cooldown_text(mark_cooldown)
		elif not has_target:
			mark_state = "No Target"
		elif not mark_in_range:
			mark_state = "Out of Range"
		else:
			mark_state = "Ready"
	var mark_detail := "%s · Remaining %.1fs · Cooldown %.1fs" % [marked_target_label, mark_remaining, mark_cooldown] if mark_active else mark_state
	_apply_cell("Skill2Button", mark_state, mark_detail, _tone_for(is_auto, battle_over, mark_cooldown > 0.0, has_target and mark_in_range, mark_equipped), not mark_equipped or is_auto or battle_over or mark_cooldown > 0.0 or not has_target or not mark_in_range, mark_cooldown)

	var dash_state := "Unequipped"
	if dash_equipped:
		if is_auto:
			dash_state = "AUTO Locked"
		elif battle_over:
			dash_state = "Combat Ended"
		elif not seal_ready:
			dash_state = "Seal first"
		elif dash_active:
			dash_state = "Dashing\n%s" % TextScript.cooldown_text(dash_cooldown)
		elif dash_cooldown > 0.0:
			dash_state = TextScript.cooldown_text(dash_cooldown)
		else:
			dash_state = "Ready"
	_apply_cell("Skill3Button", dash_state, dash_state, _tone_for(is_auto, battle_over, dash_cooldown > 0.0, seal_ready, dash_equipped), not seal_ready or not dash_equipped or is_auto or battle_over or dash_cooldown > MOBILITY_BUFFER_SECONDS or dash_active, dash_cooldown)

	var dodge_state := "Proxy Control" if is_auto else ("Combat Ended" if battle_over else (TextScript.cooldown_text(dodge_cooldown) if dodge_cooldown > 0.0 else "Ready"))
	_apply_cell("DodgeButton", dodge_state, dodge_state, _tone_for(is_auto, battle_over, dodge_cooldown > 0.0, true, true), is_auto or battle_over or dodge_cooldown > MOBILITY_BUFFER_SECONDS, dodge_cooldown)

	var bow_note := _skill_tooltip("piercing_arrow", attack_state, attack_live_detail)
	var mark_note := _skill_tooltip("hunter_mark",mark_detail)
	var dash_note := _skill_tooltip("dash",dash_state)
	if _hud.compact:
		# The Spire gives Q and E another job. Its seal prompt has priority.
		var manual := not (is_auto or battle_over)
		var step := int(snapshot.get("combo_step",0)) if manual and not _spire and mark_equipped and dash_equipped else 0
		var boost := int(snapshot.get("quickdraw_age",-1)) if manual else -1
		var stored := float(snapshot.get("stored_damage",0)) if manual else 0.0
		var next_mark := step==1 and mark_cooldown<=0 and has_target and mark_in_range
		var next_dash := step==2 and dash_cooldown<=0 and not dash_active
		_cell_buttons.Skill1Button.accent(3 if step==3 else 0,boost,stored>0)
		_cell_buttons.Skill2Button.accent(1 if next_mark else 0,-1,false)
		_cell_buttons.Skill3Button.accent(2 if next_dash else 0,-1,false)
		if next_mark:
			mark_note += "\n"+tr("Quickdraw  ·  Mark, then Dash.")
		if next_dash:
			dash_note += "\n"+tr("Quickdraw  ·  Dash to finish.")
		if step==3:
			bow_note += "\n"+tr("Quickdraw  ·  Next draw time −20%.")
		if stored>0:
			var amount := String.num(stored,2).trim_suffix(".0")
			bow_note += "\n"+tr("Stored Shot  ·  +%s damage")%amount
	_update_detail("Skill1Button",bow_note)
	_update_detail("Skill2Button",mark_note)
	_update_detail("Skill3Button",dash_note)
	_update_detail("DodgeButton", _skill_tooltip("basic_dodge", dodge_state))


func _skill_tooltip(skill_id: String, current_state: String, live_detail: String = "") -> String:
	if _hud.compact:
		if _spire:
			if skill_id=="hunter_mark":
				return tr("Q  ·  Seal and release\nSpend a full charge to pay the seal at once.") if _direct else tr("Q  ·  Seal\nSeal a full charge. Dash before the timer ends.")
			if skill_id=="dash" and current_state=="Seal first":
				return tr("E  ·  Return\nUse Mark to create a seal first.")
			if skill_id=="dash" and not _direct:
				return tr("E  ·  Return\nDash back into range of the marked guardian to use your seal.")
			if skill_id=="piercing_arrow":
				return tr("Space  ·  Piercing Arrow\nHold to fire. Each contact builds charge.")
		var tip: String = {
			"dash":"E  ·  Dash\nTravel farther. You can still take damage.",
			"basic_dodge":"Shift  ·  Dodge\nEvade damage during a short roll.",
			"hunter_mark":"Q  ·  Hunter's Mark\nDeal 25% more damage to the marked target.",
			"piercing_arrow":"Space  ·  Piercing Arrow\nHold to shoot. Click a foe or its health bar to aim.",
		}[skill_id]
		if current_state in ["Out of Range","No Target"]:
			return tr(tip)+"\n"+tr(current_state)
		return tr(tip)
	var detail := _player_readable.format_skill(_current_skill(skill_id))
	if skill_id == "piercing_arrow":
		detail += "\nCopper arrow on the field: current firing direction"
	if skill_id == "basic_dodge":
		detail += "\nControls: SHIFT · CTRL · RMB"
	if not live_detail.is_empty():
		detail += "\nLive %s" % live_detail
	return "%s\nCurrent State: %s" % [detail, current_state]


func _current_skill(skill_id: String) -> Dictionary:
	var skill: Dictionary = _skill_registry.get_skill(skill_id).duplicate(true)
	for key in (_skill_overrides.get(skill_id, {}) as Dictionary):
		skill[key] = _skill_overrides[skill_id][key]
	return skill


func _request_for(node_name: String) -> void:
	match node_name:
		"Skill1Button":
			_hud.skill_one_requested.emit()
		"Skill2Button":
			_hud.skill_two_requested.emit()
		"Skill3Button":
			_hud.skill_three_requested.emit()
		"DodgeButton":
			_hud.dodge_requested.emit()


func _apply_cell(node_name: String, text: String, detail: String, tone: String, disabled: bool, cooldown_remaining: float) -> void:
	var button: Button = _cell_buttons.get(node_name)
	var icon: TextureRect = _cell_icons.get(node_name)
	var state_label: Label = _cell_states.get(node_name)
	var progress: ProgressBar = _cell_progress.get(node_name)
	if button == null or icon == null or state_label == null or progress == null:
		return
	button.disabled = disabled
	state_label.text = TextScript.compact_cell_state(node_name, text)
	state_label.visible = state_label.text != "Ready"
	state_label.add_theme_color_override("font_outline_color", Color("02070c"))
	state_label.add_theme_font_size_override("font_size", SKILL_STATE_FONT_SIZE)
	state_label.add_theme_color_override("font_color", Color("ffd997") if tone in ["ready", "active"] else (StyleScript.COLOR_PROXY if tone == "locked" else Color("e0e8ed")))
	icon.modulate = Color.WHITE if not disabled or tone == "active" else (Color(0.18, 0.21, 0.24) if tone == "unequipped" else Color(0.56, 0.58, 0.64))
	_apply_cooldown_progress(node_name, cooldown_remaining, tone)
	if _hud.compact:
		var mask: TextureProgressBar = _cooldown_masks[node_name]
		var disc := icon.material as ShaderMaterial
		(button as Setting).set_state(tone)
		var rim := Color("84eaf0") if node_name in ["frost","DodgeButton"] else Color("f8cb79")
		if tone == "active":
			rim = Color("85fff3")
		elif disabled or tone == "cooldown":
			rim = Color("8097af")
		disc.set_shader_parameter("rim", rim)
		disc.set_shader_parameter("remaining", mask.value)
		disc.set_shader_parameter("out_of_reach",tone=="blocked")
		progress.hide()
		mask.hide()
		state_label.visible = cooldown_remaining > 0.0 and node_name != "Skill1Button"
		if state_label.visible:
			state_label.text = "%.1f" % (ceilf(cooldown_remaining * 10.0) / 10.0)
	else:
		StyleScript.style_action_button(button, disabled, tone)
	if node_name in SkillRules.TECHNIQUES:
		_update_detail(node_name, detail)


## A full bar is ready. Talents and Spire kit changes alter the duration.
## Classic snapshots use the loaded registry when no live value is supplied.
func _apply_cooldown_progress(node_name: String, cooldown_remaining: float, tone: String) -> void:
	var progress: ProgressBar = _cell_progress.get(node_name)
	if progress == null:
		return
	if progress.value > 0.0 and tone != "cooldown":
		progress.value = 0.0
	if progress.visible and tone != "cooldown":
		progress.visible = false
	if tone == "cooldown":
		var seconds := maxf(0.0, cooldown_remaining)
		var slot := {}
		for candidate in SKILL_SLOTS:
			if String(candidate["node_name"]) == node_name:
				slot = candidate
				break
		var skill: Dictionary = SkillRules.TECHNIQUES[node_name] if SkillRules.TECHNIQUES.has(node_name) else _current_skill(String(slot.get("slot_id", "")))
		var id := String(slot.get("slot_id",node_name))
		var total := int(_durations.get(id,skill.get("cooldown_ticks",0)))
		var maximum := float(total)/float(maxi(1,_skill_registry.ticks_per_second))
		progress.visible = seconds > 0.0 and maximum >= seconds
		if seconds > 0.0 and maximum >= seconds:
			progress.value = clampf((maximum - seconds) / maximum, 0.0, 1.0)
		elif progress.value > 0.0:
			progress.value = 0.0
	var mask: TextureProgressBar = _cooldown_masks[node_name]
	mask.visible = progress.visible
	mask.value = 1.0 - progress.value if progress.visible else 0.0


func _update_detail(node_name: String, detail: String) -> void:
	_cell_details[node_name] = detail
	var button: Button = _cell_buttons.get(node_name)
	if button == null:
		return
	if button.tooltip_text!=detail:
		button.tooltip_text = detail
		button.accessibility_description = detail


func _tone_for(is_auto: bool, battle_over: bool, on_cooldown: bool, in_reach: bool, equipped: bool) -> String:
	if not equipped:
		return "unequipped"
	if is_auto:
		return "locked"
	if battle_over:
		return "ended"
	if on_cooldown:
		return "cooldown"
	if not in_reach:
		return "blocked"
	return "ready"
