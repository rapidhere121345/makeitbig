class_name ResultLootPanel
extends RefCounted
## The left-hand loot lane of the ResultScreen, extracted from it. This
## collaborator owns the reward summary, the paginated equipment cards, the
## proxy-component cards, the first-clear core rewards and the equipment
## detail overlay, reaching the settlement, the live profile, the icon batch
## and the equipment model through the untyped screen reference.

const ShellThemeScript = preload("res://src/presentation/shell_theme.gd")
const Seals := preload("res://src/presentation/art/pair_seals.gd")
const Stats := preload("res://src/presentation/facility/inscriptions.gd")
const SideGear := preload("res://src/presentation/side_gear.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const ResultTextScript = preload("res://src/presentation/result/result_text.gd")
const Engraving := preload("res://src/presentation/result/result_engraving.gd")
const ResultWidgetsScript = preload("res://src/presentation/result/result_widgets.gd")

const ItemPlinth := preload("res://src/presentation/item_plinth.gd")
const Traits := preload("res://src/presentation/facility/item_detail.gd")
const LEDGER := preload("res://art/production/p1/northstar_v01/chronicle/ledger.png")
const CoreNames := preload("res://src/localization/core_names.gd")
const Cores := preload("res://src/presentation/art/core_icons.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const SkillIcons := preload("res://src/presentation/combat_skill_icons.gd")
const ForgeExamples := preload("res://src/presentation/result/forge_examples.gd")
const Receipt := preload("res://src/presentation/result/gear_receipt.gd")
const GearChange := preload("res://src/presentation/result/gear_change.gd")
const Tray := preload("res://src/presentation/result/reward_tray.gd")
const Inset := preload("res://src/presentation/result/reward_inset.gd")
const DROP_HEADING := "Rewards"
const REVIEW_DROP_TEXT := "Compare at Loadout"
const EQUIPMENT_DETAIL_TEXT := "Details"
const EQUIPMENT_DETAIL_CLOSE_TEXT := "Close Details"
const PREVIOUS_PAGE_TEXT := "Previous Page"
const NEXT_PAGE_TEXT := "Next Page"
const REWARD_DETAIL_SHOW_TEXT := "Reward Details"
const REWARD_DETAIL_HIDE_TEXT := "Hide Details"
const PROXY_DETAIL_SHOW_TEXT := "Protocol Details"
const PROXY_DETAIL_HIDE_TEXT := "Hide Protocol"

const CARD_NODE_NAME := "EquipmentCard"
const CARD_TEXT_NODE_NAME := "EquipmentCardText"
const CARD_NAME_NODE_NAME := "EquipmentCardName"
const BASE_ICON_NODE_NAME := "EquipmentBaseIcon"
const SLOT_BADGE_NODE_NAME := "EquipmentSlotBadge"
## The complete field line of one drop, kept on its card so
## get_equipment_card_texts can read it back whatever the card face shows.
const CARD_AUDIT_META := "audit_text"

## Read by the screen after apply(): the drops and proxy components this
## settlement produced, which also feed the header copy.
var equipment_drop_entries: Array = []
var proxy_component_count := 0
var reward_label: Label
var _reward_summary_parts: Array[String] = []

var _counts: Label
var _changes: GearChange
var _tray: Tray
var _inset: Inset
var _heading: HBoxContainer
var _skill_badge: TextureRect
var _screen
var _equipment_page := 0
var _loot_scroll: ScrollContainer
var _reward_detail_button: Button
var _reward_detail_label: Label
var _skill_cue_label: Label
var _proxy_component_box: VBoxContainer
var _proxy_detail_button: Button
var _equipment_box: VBoxContainer
var _equipment_pagination: HBoxContainer
var _previous_page_button: Button
var _next_page_button: Button
var _page_label: Label
var _equipment_detail_overlay: Control
var _equipment_detail_title: Label
var _equipment_detail_body: Label
var _bonuses: Stats
var _unit_key: Label
var _drop_effects: VBoxContainer
var _detail_review: Button
var _detail_index := -1
var _plinth: ItemPlinth
var _ledger_page: HBoxContainer
var _ledger_art: TextureRect
var _examples: ForgeExamples
var _receipt: Receipt
var _main_loot: VBoxContainer
var _equipment_detail_return_focus: Control = null
var _core_rewards: GridContainer


func _init(screen) -> void:
	_screen = screen


func build_detail_overlay() -> void:
	_equipment_detail_overlay = Control.new()
	_equipment_detail_overlay.name = "EquipmentDetailOverlay"
	_equipment_detail_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_equipment_detail_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_equipment_detail_overlay.visible = false
	_screen.add_child(_equipment_detail_overlay)
	var detail_dim := ColorRect.new()
	detail_dim.color = Color(ShellThemeScript.INK, 0.86)
	detail_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_equipment_detail_overlay.add_child(detail_dim)
	var detail_panel := Engraving.new(Engraving.Kind.REPORT, Vector4(28, 24, 28, 24))
	detail_panel.name = "EquipmentDetailPanel"
	detail_panel.set_anchors_preset(Control.PRESET_CENTER)
	detail_panel.set_offsets_preset(Control.PRESET_CENTER)
	detail_panel.size = Vector2.ZERO
	detail_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	detail_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	detail_panel.offset_left = -450.0
	detail_panel.offset_right = 450.0
	detail_panel.offset_top = -300.0
	detail_panel.offset_bottom = 300.0
	_equipment_detail_overlay.add_child(detail_panel)
	var detail_column := VBoxContainer.new()
	detail_column.add_theme_constant_override("separation", 14)
	detail_panel.add_child(detail_column)
	var detail_header := HBoxContainer.new()
	detail_header.add_theme_constant_override("separation", 12)
	detail_column.add_child(detail_header)
	_equipment_detail_title = Label.new()
	_equipment_detail_title.name = "EquipmentDetailTitle"
	_equipment_detail_title.text = EQUIPMENT_DETAIL_TEXT
	_equipment_detail_title.add_theme_font_override("font",ShellThemeScript.ui_font())
	_equipment_detail_title.add_theme_font_size_override("font_size", 28)
	_equipment_detail_title.add_theme_color_override("font_color", ShellThemeScript.BONE)
	_equipment_detail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equipment_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_header.add_child(_equipment_detail_title)
	var close_button := Button.new()
	ResultWidgetsScript.style_link(close_button)
	close_button.name = "EquipmentDetailClose"
	close_button.text = EQUIPMENT_DETAIL_CLOSE_TEXT
	close_button.pressed.connect(_on_equipment_detail_closed)
	detail_header.add_child(close_button)
	detail_column.add_child(ResultWidgetsScript.rule())
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation",21)
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_column.add_child(spread)
	_plinth = ItemPlinth.new()
	spread.add_child(_plinth)
	_equipment_detail_body = Label.new()
	_equipment_detail_body.name = "EquipmentDetailBody"
	_equipment_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_equipment_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_equipment_detail_body.add_theme_constant_override("line_spacing",4)
	_equipment_detail_body.add_theme_font_size_override("font_size", ShellThemeScript.BODY_FONT_SIZE)
	_equipment_detail_body.add_theme_color_override("font_color", ShellThemeScript.BONE)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.name = "EquipmentDetailScroll"
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.add_child(detail_scroll)
	var sheet := VBoxContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_constant_override("separation",13)
	detail_scroll.add_child(sheet)
	_bonuses = Stats.new()
	sheet.add_child(_bonuses)
	_unit_key = ResultWidgetsScript.report_note("")
	_unit_key.name = "AffixReading"
	_unit_key.add_theme_color_override("font_color",ShellThemeScript.NEUTRAL)
	sheet.add_child(_unit_key)
	_drop_effects = VBoxContainer.new()
	_drop_effects.name = "DropEffects"
	sheet.add_child(_drop_effects)
	sheet.add_child(_equipment_detail_body)
	_detail_review = Button.new()
	_detail_review.name = "EquipmentDetailReview"
	_detail_review.size_flags_horizontal = Control.SIZE_SHRINK_END
	ResultWidgetsScript.style_compare(_detail_review)
	_detail_review.pressed.connect(_review_from_sheet)
	detail_column.add_child(_detail_review)


func build(parent: Control) -> void:
	_tray = Tray.new()
	_inset = Inset.new()
	var panel := Engraving.new(Engraving.Kind.REWARDS, ResultWidgetsScript.LANE_PADDING)
	panel.name = "DropPanel"
	panel.size_flags_stretch_ratio = 1.55
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var heading := ResultWidgetsScript.section(DROP_HEADING, "cache")
	_heading = heading
	column.add_child(heading)
	_counts = Label.new()
	_counts.name = "RewardCounts"
	_counts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_counts.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_counts.clip_text = true
	_counts.add_theme_font_size_override("font_size",18)
	_counts.add_theme_color_override("font_color",Color("cbdce8"))
	_counts.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	heading.add_child(_counts)
	_loot_scroll = ScrollContainer.new()
	_loot_scroll.name = "ResultLootScroll"
	_loot_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loot_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_loot_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_loot_scroll.follow_focus = true
	column.add_child(_loot_scroll)
	var loot := VBoxContainer.new()
	loot.name = "LootContent"
	loot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loot.add_theme_constant_override("separation", 6)
	var pages := VBoxContainer.new()
	pages.add_theme_constant_override("separation",8)
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loot_scroll.add_child(pages)
	_main_loot = loot
	pages.add_child(loot)
	var summary_row := HBoxContainer.new()
	summary_row.name = "RewardSummaryRow"
	summary_row.add_theme_constant_override("separation", 8)
	loot.add_child(summary_row)
	reward_label = Label.new()
	reward_label.name = "RewardSummary"
	reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_label.add_theme_font_size_override("font_size", ResultWidgetsScript.SECONDARY_FONT_SIZE)
	reward_label.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	summary_row.add_child(reward_label)
	_changes = GearChange.new()
	summary_row.add_child(_changes)
	_counts.resized.connect(_fit_counts)
	_reward_detail_button = Button.new()
	ResultWidgetsScript.style_link(_reward_detail_button)
	_reward_detail_button.name = "RewardDetailButton"
	_reward_detail_button.text = REWARD_DETAIL_SHOW_TEXT
	_reward_detail_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reward_detail_button.pressed.connect(_on_reward_detail_pressed)
	heading.add_child(_reward_detail_button)
	_skill_cue_label = Label.new()
	_skill_cue_label.name = "FirstSkillCue"
	_skill_cue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_cue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_cue_label.add_theme_font_size_override("font_size", ResultWidgetsScript.SECONDARY_FONT_SIZE)
	_skill_cue_label.add_theme_color_override("font_color", ShellThemeScript.AMBER)
	_skill_cue_label.visible = false
	loot.add_child(_inset)
	var learned := HBoxContainer.new()
	learned.name = "LearnedSkill"
	learned.add_theme_constant_override("separation",10)
	loot.add_child(learned)
	_skill_badge = ResultWidgetsScript.icon_node(null,false)
	learned.add_child(_skill_badge)
	learned.add_child(_skill_cue_label)
	_skill_cue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_equipment_box = VBoxContainer.new()
	_equipment_box.name = "EquipmentCards"
	_equipment_box.add_theme_constant_override("separation", 8)
	loot.add_child(_equipment_box)
	loot.move_child(_equipment_box, 0)
	_core_rewards = GridContainer.new()
	_core_rewards.name = "FirstKillCoreRewards"
	_core_rewards.columns = 2
	_core_rewards.add_theme_constant_override("h_separation", 14)
	_core_rewards.add_theme_constant_override("v_separation", 4)
	loot.add_child(_core_rewards)
	_proxy_component_box = VBoxContainer.new()
	_proxy_component_box.name = "ProxyComponentDrops"
	_proxy_component_box.resized.connect(_fit_protocol)
	_proxy_component_box.add_theme_constant_override("separation", 8)
	loot.add_child(_proxy_component_box)
	_reward_detail_label = Label.new()
	_reward_detail_label.name = "RewardDetailText"
	_reward_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reward_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reward_detail_label.add_theme_font_size_override("font_size", ResultWidgetsScript.SUBTITLE_FONT_SIZE)
	_reward_detail_label.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	_reward_detail_label.visible = false
	_ledger_page = HBoxContainer.new()
	_ledger_page.name = "RewardsLedger"
	_ledger_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ledger_page.add_theme_constant_override("separation",16)
	_ledger_page.hide()
	pages.add_child(_ledger_page)
	pages.move_child(_ledger_page,0)
	_receipt = Receipt.new()
	_receipt.hide()
	_receipt.chosen.connect(_from_receipt)
	pages.add_child(_receipt)
	pages.move_child(_receipt,1)
	_examples = ForgeExamples.new()
	pages.add_child(_examples)
	pages.move_child(_examples,2)
	_loot_scroll.resized.connect(_fit_ledger)
	var ledger_art := TextureRect.new()
	_ledger_art = ledger_art
	ledger_art.name = "RewardLedgerArt"
	ledger_art.texture = LEDGER
	ledger_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ledger_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ledger_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ledger_art.custom_minimum_size = Vector2(200,150)
	ledger_art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_ledger_page.add_child(ledger_art)
	_reward_detail_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_reward_detail_label.add_theme_constant_override("line_spacing",4)
	_ledger_page.add_child(_reward_detail_label)
	_equipment_pagination = HBoxContainer.new()
	_equipment_pagination.name = "EquipmentPagination"
	_equipment_pagination.add_theme_constant_override("separation", 8)
	_equipment_pagination.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_equipment_pagination)
	_previous_page_button = Button.new()
	ResultWidgetsScript.style_link(_previous_page_button)
	_previous_page_button.name = "EquipmentPreviousPage"
	_previous_page_button.text = "‹"
	_page_style(_previous_page_button,PREVIOUS_PAGE_TEXT)
	_previous_page_button.pressed.connect(_on_previous_equipment_page)
	_equipment_pagination.add_child(_previous_page_button)
	_equipment_pagination.add_child(_tray)
	_tray.chosen.connect(_select_pick)
	_page_label = Label.new()
	_page_label.name = "EquipmentPageLabel"
	_page_label.add_theme_font_size_override("font_size", ResultWidgetsScript.SECONDARY_FONT_SIZE)
	_page_label.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_page_label.custom_minimum_size.x = 58
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next_page_button = Button.new()
	ResultWidgetsScript.style_link(_next_page_button)
	_next_page_button.name = "EquipmentNextPage"
	_next_page_button.text = "›"
	_page_style(_next_page_button,NEXT_PAGE_TEXT)
	_next_page_button.pressed.connect(_on_next_equipment_page)
	_equipment_pagination.add_child(_next_page_button)
	_equipment_pagination.add_child(_page_label)


func _page_style(button: Button, caption: String) -> void:
	button.accessibility_name = caption
	button.tooltip_text = caption
	button.custom_minimum_size = Vector2(44,48)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size",24)


func _select_pick(index: int) -> void:
	_set_equipment_page(index)
	_tray.show_index(_equipment_page,true)


func _on_reward_detail_pressed() -> void:
	_set_ledger(not _ledger_page.visible)


func _from_receipt(index: int) -> void:
	if index>=0 and index<equipment_drop_entries.size():
		_set_equipment_page(index)
		_focus_current_equipment()


func _fit_ledger() -> void:
	var with_list: bool = _screen.result.get("expedition",false) and not equipment_drop_entries.is_empty()
	_ledger_page.custom_minimum_size.y = 0 if with_list or _examples.visible else _loot_scroll.size.y
	if _ledger_art:
		var tall := with_list and equipment_drop_entries.size()>=6
		if _examples.visible:
			_ledger_art.custom_minimum_size = Vector2(80,100)
		elif _ledger_art.texture!=LEDGER:
			_ledger_art.custom_minimum_size = Vector2.ONE*64
		else:
			_ledger_art.custom_minimum_size = Vector2(100,75) if tall else (Vector2(116,87) if with_list else Vector2(200,150))
		var alignment := Control.SIZE_SHRINK_CENTER if _screen.result.get("expedition",false) and not with_list else Control.SIZE_SHRINK_BEGIN
		_ledger_art.size_flags_vertical = alignment
		_reward_detail_label.size_flags_vertical = alignment


func _ledger_emblem(result: Dictionary, cores: Array) -> Texture2D:
	if result.get("expedition",false):
		if ForgeExamples.unlocked(result):
			return ForgeExamples.Portrait
		if not cores.is_empty():
			var core := Cores.emblem(cores.front().id)
			if core:
				return core
		var cues := ResultTextScript.first_skill_cues(result)
		if not cues.is_empty():
			return SkillIcons.emblem(cues.front().skill_id,64)
	return LEDGER


func _return_to_items() -> void:
	if _ledger_page.visible:
		_set_ledger(false)


func _set_ledger(open: bool) -> void:
	var road: bool = _screen.result.get("expedition",false)
	_main_loot.visible = not (open and road)
	_receipt.visible = open and road and not equipment_drop_entries.is_empty()
	_equipment_pagination.visible = _main_loot.visible and _equipment_page_count()>1
	if _receipt.visible:
		_receipt.present(equipment_drop_entries,_screen.equipment_model,_equipment_page)
	_ledger_page.visible = open
	_examples.visible = open and not _receipt.visible and ForgeExamples.unlocked(_screen.result)
	if _examples.visible:
		_examples.present(_screen.player_readable)
	_fit_ledger()
	_reward_detail_label.visible = open
	_reward_detail_button.text = REWARD_DETAIL_HIDE_TEXT if open else REWARD_DETAIL_SHOW_TEXT
	_loot_scroll.scroll_vertical = 0


func dismiss_disclosure() -> bool:
	if _ledger_page.visible:
		_set_ledger(false)
		_reward_detail_button.grab_focus()
		return true
	if _proxy_detail_button != null and _proxy_detail_button.text==PROXY_DETAIL_HIDE_TEXT:
		_on_proxy_detail_pressed()
		_proxy_detail_button.grab_focus()
		return true
	return false


func _apply_first_skill_cue() -> void:
	if _skill_cue_label == null:
		return
	var lines: Array[String] = []
	for cue in ResultTextScript.first_skill_cues(_screen.result):
		if lines.is_empty():
			_skill_badge.texture = SkillIcons.emblem(cue.skill_id,32)
		if _skill_ready_in_build(String(cue.skill_id), int(cue.slot_index)):
			lines.append("%s · %s" % [cue.name, cue.hint])
		else:
			## The tag alone is not equip state: if the granted slot is occupied
			## or absent in the resolved build, promise only the unlock.
			lines.append("First-clear skill unlock: %s · Unlocked; equip at Loadout %s" % [cue.name, cue.slot])
	_skill_cue_label.text = "\n".join(lines)
	_skill_cue_label.tooltip_text = _skill_cue_label.text
	_skill_cue_label.visible = not lines.is_empty()
	_skill_cue_label.get_parent().visible = _skill_cue_label.visible


func _skill_ready_in_build(skill_id: String, slot_index: int) -> bool:
	## Readiness comes from the resolved loadout, not the reward tag: the skill
	## must sit in its own hotkey slot (the grant can no-op when that slot is
	## occupied), mirroring main.gd's _is_skill_equipped(slot_index, skill_id).
	var active := UiKit.as_dictionary(_screen.current_profile.get("active_build", {}))
	var skills: Variant = active.get("skills", [])
	if not (skills is Array):
		return false
	var slots := skills as Array
	return slot_index >= 0 and slot_index < slots.size() and String(slots[slot_index]) == skill_id


func _render_core_rewards(rewards: Dictionary) -> void:
	UiKit.clear_children_immediate(_core_rewards)
	_core_rewards.visible = ResultTextScript.is_first_proxy_unlock(_screen.result, rewards)
	if not _core_rewards.visible:
		return
	# Only the actual first-unlock record may display the fixed reward set.
	# Explicit future/partial payloads are not padded to four granted objects.
	var granted_names := ResultTextScript.proxy_core_names(_screen.result, rewards)
	var featured := equipment_drop_entries.is_empty() and ResultTextScript.proxy_component_entries(_screen.result).is_empty()
	_core_rewards.add_theme_constant_override("v_separation", 12 if featured else 4)
	for core_id in ResultTextScript.FIXED_CORE_IDS:
		var core_name := String(ResultTextScript.PROXY_CORE_LABELS[core_id])
		if _screen.result.get("expedition",false):
			core_name = CoreNames.TITLES[core_id]
		if not core_name in granted_names:
			continue
		var texture: Texture2D = Cores.emblem(core_id) if _screen.result.get("expedition",false) else _screen.art.icon("core." + core_id)
		if texture == null:
			continue
		var reward := PanelContainer.new()
		reward.name = "CoreReward_" + core_id
		reward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reward.add_theme_stylebox_override("panel", ShellThemeScript.section_style() if featured else StyleBoxEmpty.new())
		_core_rewards.add_child(reward)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12 if featured else 6)
		reward.add_child(row)
		var icon := ResultWidgetsScript.icon_node(texture, featured)
		if featured:
			icon.custom_minimum_size = Vector2(96, 96)
		icon.set_meta("canonical_id", "core." + core_id)
		row.add_child(icon)
		var label := Label.new()
		label.text = core_name
		if _screen.result.get("expedition",false):
			label.tooltip_text = CoreNames.EFFECT[core_id]
			label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", ShellThemeScript.BODY_FONT_SIZE if featured else ResultWidgetsScript.SUBTITLE_FONT_SIZE)
		row.add_child(label)


## The pager keeps long equipment descriptions inside one bounded reading area.
func _render_equipment_cards() -> void:
	_clear_equipment_cards()
	if not equipment_drop_entries.is_empty():
		_equipment_box.add_child(_equipment_card(equipment_drop_entries[_equipment_page], _equipment_page))
	_equipment_box.visible = not equipment_drop_entries.is_empty()
	_sync_equipment_pagination()
	_refresh_changes()


func _refresh_changes() -> void:
	var preview := {}
	if not equipment_drop_entries.is_empty() and _screen.result.get("expedition",false):
		var entry: Dictionary = equipment_drop_entries[_equipment_page]
		if _equipment_state(entry)=="owned":
			preview = UiKit.as_dictionary(_screen.reward_previews.get(entry.get("instance_id","")))
	_changes.present(preview,_screen.player_readable.everlife)
	reward_label.visible = not _changes.visible
	_fit_counts()


func _fit_counts() -> void:
	_counts.text = ""
	if not _changes.visible or _counts.size.x<=0:
		return
	var line := reward_label.text
	if _counts.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>_counts.size.x:
		var n := equipment_drop_entries.size()
		line = tr("1 item") if n==1 else tr("%d items") % n
	_counts.text = line


func _equipment_page_count() -> int:
	return maxi(1, equipment_drop_entries.size())


func _sync_equipment_pagination() -> void:
	if _equipment_pagination == null:
		return
	var page_count := _equipment_page_count()
	_equipment_page = clampi(_equipment_page, 0, page_count - 1)
	_equipment_pagination.visible = page_count > 1
	_tray.show_index(_equipment_page)
	_page_label.text = "%d / %d" % [_equipment_page + 1, page_count]
	UiKit.set_action_disabled(_previous_page_button, _equipment_page == 0)
	UiKit.set_action_disabled(_next_page_button, _equipment_page >= page_count - 1)


## Proxy components are settlement inventory records, not equipment. Their own
## section has no loadout-comparison action and states that the frozen build did
## not change when the drop entered inventory.
func _render_proxy_component_cards(entries: Array) -> void:
	UiKit.clear_children_immediate(_proxy_component_box)
	_proxy_component_box.visible = not entries.is_empty()
	if entries.is_empty():
		_proxy_detail_button = null
		return
	var heading_row := HBoxContainer.new()
	heading_row.name = "ProxyComponentHeadingRow"
	heading_row.add_theme_constant_override("separation", 8)
	_proxy_component_box.add_child(heading_row)
	var heading := Label.new()
	heading.name = "ProxyComponentDropHeading"
	heading.text = "Proxy Components x%d · Stored, Not Installed" % entries.size()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size", ShellThemeScript.BODY_FONT_SIZE)
	heading.add_theme_color_override("font_color", ShellThemeScript.PROXY)
	heading_row.add_child(heading)
	var compact: bool = _screen.result.get("expedition",false) and entries.size()==1
	heading.visible = not compact
	_proxy_detail_button = Button.new()
	_proxy_detail_button.name = "ProxyComponentDetailButton"
	ResultWidgetsScript.style_link(_proxy_detail_button)
	_proxy_detail_button.text = PROXY_DETAIL_SHOW_TEXT
	_proxy_detail_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_proxy_detail_button.pressed.connect(_on_proxy_detail_pressed)
	_proxy_detail_button.focus_entered.connect(_return_to_items)
	heading_row.add_child(_proxy_detail_button)
	for entry_value in entries:
		var entry := entry_value as Dictionary
		var card := PanelContainer.new()
		card.name = "ProxyComponentDrop_%s" % UiKit.stable_node_token(String(entry.get("id", "")))
		card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		if compact:
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			heading_row.add_child(card)
			heading_row.move_child(card,0)
		else:
			_proxy_component_box.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 4)
		var core_id := String(entry.get("id",""))
		var symbol := Cores.emblem(core_id) if _screen.result.get("expedition",false) else null
		if symbol != null:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation",10)
			card.add_child(line)
			line.add_child(UiKit.icon_node(symbol,Vector2(48,48),true,TextureRect.STRETCH_SCALE))
			body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(body)
		else:
			card.add_child(body)
		var title := Label.new()
		title.name = "ProxyComponentName"
		title.text = "%s · %s" % [String(entry.get("name", entry.get("id", "Unknown Core"))), ResultTextScript.proxy_slot_label(String(entry.get("slot", "")))]
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.add_theme_font_size_override("font_size", ShellThemeScript.BODY_FONT_SIZE)
		if compact:
			title.add_theme_color_override("font_color", Color("93e5df"))
		body.add_child(title)
		var protocol := Label.new()
		protocol.name = "ProxyComponentProtocol"
		protocol.text = "Protocol: %s\nNot installed; current proxy build unchanged" % String(entry.get("protocol", "Not Recorded"))
		if symbol != null:
			if core_id=="marking_prism":
				protocol.text = "Install at the Proxy Bay to favor elites and Ember Mages. Equip Hunter’s Mark to mark them too."
			elif core_id=="distance_keeping_gait":
				protocol.text = "Install at the Proxy Bay to choose when to retreat. Near, Mid and Far scale with your bow’s range."
		protocol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		protocol.add_theme_font_size_override("font_size", ResultWidgetsScript.SUBTITLE_FONT_SIZE)
		protocol.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
		body.add_child(protocol)
		protocol.visible = false
		card.tooltip_text = protocol.text
		title.tooltip_text = protocol.text
		if compact and core_id in ["marking_prism","distance_keeping_gait"]:
			# One road upgrade fits on a single line beneath its name.
			# The longer explanation is also available on hover.
			_proxy_detail_button.hide()
			title.text = CoreNames.TITLES.get(core_id,entry.get("name",""))
			protocol.text = "Install at the Proxy Bay to favor elites and Ember Mages." if core_id=="marking_prism" else "Set a retreat distance at the Proxy Bay."
			protocol.show()
			body.add_theme_constant_override("separation",0)
		card.mouse_filter = Control.MOUSE_FILTER_STOP


func _on_proxy_detail_pressed() -> void:
	if _proxy_detail_button == null:
		return
	var expanded := _proxy_detail_button.text == PROXY_DETAIL_HIDE_TEXT
	for card in _proxy_component_box.get_children():
		var protocol := card.find_child("ProxyComponentProtocol", true, false) as Label
		if protocol != null:
			protocol.visible = not expanded
	_proxy_detail_button.text = PROXY_DETAIL_SHOW_TEXT if expanded else PROXY_DETAIL_HIDE_TEXT
	if expanded:
		_loot_scroll.scroll_vertical = 0


func _fit_protocol() -> void:
	if _proxy_detail_button != null and _proxy_detail_button.text==PROXY_DETAIL_HIDE_TEXT and _proxy_component_box.is_visible_in_tree():
		_loot_scroll.ensure_control_visible(_proxy_component_box)


## The featured item shows its published icon, name and use in the current build.
func _equipment_card(entry: Dictionary, entry_index: int) -> PanelContainer:
	var card := Engraving.new(Engraving.Kind.ITEM, Vector4(16, 10, 16, 10))
	card.name = CARD_NODE_NAME
	card.set_meta(CARD_AUDIT_META, equipment_field_text(entry))

	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 8)
	card.add_child(lines)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	lines.add_child(row)
	var canonical_id: String = _screen.art.canonical_id("equipment_base", String(entry.get("base_item_id", "")))
	var subject_texture := SideGear.icon(canonical_id)
	if subject_texture == null and not canonical_id.is_empty():
		subject_texture = _screen.art.icon(canonical_id)
	if subject_texture != null:
		var icon_well := Engraving.new(Engraving.Kind.MOUNT, Vector4(32, 32, 32, 32))
		icon_well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon_well)
		var subject := ResultWidgetsScript.icon_node(subject_texture)
		subject.name = BASE_ICON_NODE_NAME
		subject.set_meta("canonical_id", canonical_id)
		icon_well.add_child(subject)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	body.add_child(title_row)
	var name_label := ResultWidgetsScript.heading(_item_display_name(entry))
	name_label.name = CARD_NAME_NODE_NAME
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_override("font", ShellThemeScript.ui_font())
	_fit_title(name_label)
	title_row.add_child(name_label)
	var slot := String(entry.get("slot", "")).strip_edges()
	var slot_texture: Texture2D = _screen.art.icon("equipment_slot.%s" % slot) if not slot.is_empty() else null
	if slot_texture != null:
		var badge := ResultWidgetsScript.icon_node(slot_texture, false)
		badge.name = SLOT_BADGE_NODE_NAME
		badge.set_meta("canonical_id", "equipment_slot.%s" % slot)
		title_row.add_child(badge)

	var actions := HBoxContainer.new()
	actions.name = "EquipmentActions"
	actions.add_theme_constant_override("separation", 10)
	body.add_child(actions)
	var instance_id := String(entry.get("instance_id", "")).strip_edges()
	if not instance_id.is_empty() and not slot.is_empty():
		var review_button := Button.new()
		review_button.name = "ReviewDrop_%s" % UiKit.stable_node_token(instance_id)
		var equipment_state := _equipment_state(entry)
		review_button.text = String({
			"equipped": "Inspect (Equipped)",
			"missing": "No Longer in Bag",
		}.get(equipment_state, REVIEW_DROP_TEXT))
		UiKit.set_action_disabled(review_button, equipment_state == "missing")
		if not review_button.disabled:
			ResultWidgetsScript.style_compare(review_button)
			review_button.pressed.connect(_screen.on_review_drop_pressed.bind(instance_id, slot))
			review_button.focus_entered.connect(_return_to_items)
		actions.add_child(review_button)

	var detail_button := Button.new()
	ResultWidgetsScript.style_link(detail_button)
	detail_button.name = "EquipmentDetailButton"
	detail_button.text = EQUIPMENT_DETAIL_TEXT
	detail_button.tooltip_text = "Show this item's full stats"
	detail_button.pressed.connect(_on_equipment_detail_pressed.bind(entry_index))
	detail_button.focus_entered.connect(_return_to_items)
	actions.add_child(detail_button)
	var spelled_out := _explain_name(lines,entry)
	var summary := ResultWidgetsScript.report_note(_equipment_summary_text(entry,spelled_out))
	summary.add_theme_constant_override("line_spacing",2)
	summary.name = CARD_TEXT_NODE_NAME
	summary.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	body.add_child(summary)
	return card


## Link each word in the name to its actual roll. The grant and
## token insets retain priority on mixed receipts.
func _explain_name(lines: VBoxContainer, entry: Dictionary) -> bool:
	var rolls := UiKit.as_array(entry.get("affixes",[]))
	if not _screen.result.get("expedition",false) or rolls.is_empty() or rolls.size()>3:
		return false
	var awards := UiKit.as_dictionary(_screen.result.get("rewards",{}))
	var tokens := UiKit.as_dictionary(awards.get("law_tallies_delta",{}))
	for key in Inset.TOKENS:
		if ResultTextScript.coerce_int(tokens.get(key,0))>0:
			return false
	if proxy_component_count>0 or ResultTextScript.is_first_proxy_unlock(_screen.result,awards):
		return false
	var words := Stats.new()
	var traits := Traits.item_traits(entry,_screen.equipment_model.affix_families)
	words.present(entry,_screen.player_readable,traits,true,true)
	if words.get_child_count()!=rolls.size():
		words.free()
		return false
	words.name = "DropBonuses"
	lines.add_child(words)
	if rolls.size()==1 and not words.stat_hint().is_empty():
		var hint := ResultWidgetsScript.report_note(words.stat_hint())
		hint.name = "DropBonusHint"
		hint.add_theme_color_override("font_color",Color("c3d6e1"))
		lines.add_child(hint)
	return true


## Ownership and equipment come from the current profile, independently of the
## immutable item record in the settlement receipt.
func _equipment_state(entry: Dictionary) -> String:
	if _screen.current_profile.is_empty():
		return "unknown"
	var instance_id := String(entry.get("instance_id", ""))
	var active := UiKit.as_dictionary(_screen.current_profile.get("active_build", {}))
	var equipped := UiKit.as_dictionary(active.get("equipped_item_ids", {}))
	if not instance_id.is_empty() and String(equipped.get(String(entry.get("slot", "")), "")) == instance_id:
		return "equipped"
	var inventory := UiKit.as_dictionary(_screen.current_profile.get("inventory", {}))
	var items: Variant = inventory.get("equipment", [])
	if items is Array:
		for item: Variant in items:
			if item is Dictionary and String(item.get("instance_id", "")) == instance_id:
				return "owned"
	return "missing"


func _equipment_status_text(entry: Dictionary) -> String:
	match _equipment_state(entry):
		"equipped": return "Stats as found  ·  Now equipped"
		"owned": return "Stats as found  ·  In your bag"
		"missing": return "Stats as found  ·  No longer in your bag"
	return "Stats as found  ·  Check Loadout for current gear"


func _equipment_summary_text(entry: Dictionary, spelled_out := false) -> String:
	var lines := PackedStringArray([tr(_equipment_status_summary(entry))])
	var rune := String(entry.get("rune_id",""))
	var law := String(entry.get("law_id",""))
	var filled := not UiKit.as_array(entry.get("affixes",[])).is_empty()
	if rune=="breeding_split" and filled:
		lines[0] += "   ·   "+tr(_screen.player_readable.rune_title(rune))
	elif rune == "breeding_split":
		lines.append(tr("Split Shot  ·  Pair with Shared Prey to fire two arrows."))
	elif not rune.is_empty():
		lines.append(tr(_screen.player_readable.rune_title(rune)))
	if law=="pack_hunt_mark" and filled:
		lines[0] += "   ·   "+tr(_screen.player_readable.law_title(law))
	elif law == "pack_hunt_mark":
		lines.append(tr("Shared Prey  ·  Pair with Split Shot to keep splitting."))
	elif not law.is_empty():
		lines.append(tr(_screen.player_readable.law_title(law)))
	if spelled_out:
		return "\n".join(lines)
	var effects := PackedStringArray()
	var registry = _screen.player_readable.item_registry
	for affix in UiKit.as_array(entry.get("affixes",[])):
		if not affix is Dictionary:
			continue
		var description := ""
		if registry != null:
			description = SideGear.stat(registry.modifier_for_affix(String(affix.get("family_id","")),ResultTextScript.coerce_int(affix.get("tier",0))))
		if description.is_empty():
			description = tr(", ".join(_screen.equipment_model.affix_labels([affix],true)))
		if not description.is_empty():
			effects.append(description)
	if effects.size()>2:
		var extra := effects.size()-2
		effects.resize(2)
		effects.append(tr("%d more") % extra)
	if not effects.is_empty():
		lines.append("  ·  ".join(effects))
	return "\n".join(lines)


func _equipment_status_summary(entry: Dictionary) -> String:
	match _equipment_state(entry):
		"equipped": return "%s · Equipped" % _screen.player_readable.slot_label(String(entry.get("slot", "")))
		"owned": return "%s · In Bag" % _screen.player_readable.slot_label(String(entry.get("slot", "")))
		"missing": return "%s · Original drop" % _screen.player_readable.slot_label(String(entry.get("slot", "")))
	return "%s · Check Loadout" % _screen.player_readable.slot_label(String(entry.get("slot", "")))


func _describe_effects(entry: Dictionary) -> void:
	UiKit.clear_children_immediate(_drop_effects)
	var reader = _screen.player_readable
	if _screen.result.get("expedition",false):
		for key in ["rune_id","law_id"]:
			var id := String(entry.get(key,"")).strip_edges()
			if not Seals.icon(id):
				continue
			var rune: bool = key=="rune_id"
			var title: String = reader.rune_title(id) if rune else reader.law_title(id)
			var name := ResultWidgetsScript.report_note(title)
			name.add_theme_font_size_override("font_size",22)
			name.add_theme_color_override("font_color",Color("8cebd9") if rune else Color("ffe0a1"))
			name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			name.autowrap_mode = TextServer.AUTOWRAP_OFF
			var line := Seals.with_icon(id,name)
			var kind := ResultWidgetsScript.report_note("Rune" if rune else "Law")
			kind.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(kind)
			_drop_effects.add_child(line)
			var explanation: String = reader.rune_description(id) if rune else reader.law_description(id)
			var text := ResultWidgetsScript.report_note(explanation)
			text.add_theme_color_override("font_color",ShellThemeScript.BONE)
			_drop_effects.add_child(text)
	_drop_effects.visible = _drop_effects.get_child_count()>0


func _equipment_full_text(entry: Dictionary) -> String:
	var current := UiKit.as_dictionary(entry.get("current_parameters", {}))
	var replacement := UiKit.as_dictionary(entry.get("equipped_parameters", {}))
	var readable = _screen.player_readable
	var rows := PackedStringArray()
	var registry = readable.item_registry
	if not registry or not entry.get("base_item_id","") in registry.base_items:
		rows.append("Base Stats: Data Not Connected")
	for affix in UiKit.as_array(entry.get("affixes",[])):
		if affix is Dictionary and (not registry or registry.modifier_for_affix(str(affix.get("family_id","")),int(affix.get("tier",0))).is_empty()):
			rows.append("• "+readable.format_affix(affix))
	for key in ["rune_id","law_id"]:
		var id := String(entry.get(key,"")).strip_edges()
		if not id.is_empty() and not (_screen.result.get("expedition",false) and Seals.icon(id)):
			rows.append(readable.format_rune(id) if key=="rune_id" else readable.format_law(id))
	var comparison: String = readable.format_comparison(current,replacement)
	if not comparison.is_empty():
		rows.append("Equipment preview at acquisition:\nCurrent -> Equipped:\n"+comparison)
	rows.append(_equipment_status_text(entry))
	return "\n".join(rows)


## The complete field line of one drop, printed as it stands: slot, published name,
## base id, affixes by their raw family ids, the untruncated instance id and the
## rest of the item record. This is what get_equipment_card_texts reads back.
func equipment_field_text(entry: Dictionary) -> String:
	return _screen.equipment_model.result_audit(entry)


func _clear_equipment_cards() -> void:
	UiKit.clear_children_immediate(_equipment_box)


func _open_equipment_detail(entry_index: int) -> void:
	var bounded := clampi(entry_index, 0, maxi(equipment_drop_entries.size() - 1, 0))
	if equipment_drop_entries.is_empty():
		return
	if not _equipment_detail_overlay.visible:
		var focus_owner: Control = _screen.get_viewport().gui_get_focus_owner() if _screen.is_inside_tree() else null
		_equipment_detail_return_focus = focus_owner if focus_owner is Control and _screen.is_ancestor_of(focus_owner) else null
	var entry := equipment_drop_entries[bounded] as Dictionary
	_equipment_detail_title.text = _item_display_name(entry)
	_describe_effects(entry)
	_equipment_detail_body.text = _equipment_full_text(entry)
	var panel := _equipment_detail_overlay.get_node("EquipmentDetailPanel") as Control
	var traits := Traits.item_traits(entry,_screen.equipment_model.affix_families)
	_plinth.present(entry,traits)
	_bonuses.present(entry,_screen.player_readable,traits)
	_unit_key.text = _bonuses.reading()
	_unit_key.visible = not _unit_key.text.is_empty()
	_detail_index = bounded
	var state := _equipment_state(entry)
	_detail_review.visible = _screen.result.get("expedition",false) and state in ["owned","equipped"] \
		and not String(entry.get("instance_id","")).is_empty() and not String(entry.get("slot","")).is_empty()
	_detail_review.text = "Inspect (Equipped)" if state=="equipped" else REVIEW_DROP_TEXT
	# A short item needs enough height for the mount. Further rows each
	# consume 40 px plus a 3 px rule. Reserve the action outside the scroll.
	var depth := 362.0 + 43.0*maxi(0,_bonuses.get_child_count()-2)
	if _detail_review.visible:
		depth += 68
	if _drop_effects.visible:
		depth += 72*_drop_effects.get_child_count()/2
	if _equipment_detail_body.text.length()>=180:
		depth = maxf(560,depth)
	var extent := Vector2(minf(888.0, _screen.size.x - 64.0), minf(depth, _screen.size.y - 64.0))
	panel.offset_left = -extent.x / 2.0
	panel.offset_right = extent.x / 2.0
	panel.offset_top = -extent.y / 2.0
	panel.offset_bottom = extent.y / 2.0
	(_equipment_detail_overlay.find_child("EquipmentDetailScroll", true, false) as ScrollContainer).scroll_vertical = 0
	_equipment_detail_overlay.visible = true
	var close_button := _equipment_detail_overlay.find_child("EquipmentDetailClose", true, false) as Button
	# Open on Close. Tab and directional navigation stay inside the sheet.
	_focus_pair(close_button,_detail_review if _detail_review.visible else close_button)
	_focus_pair(_detail_review,close_button)
	close_button.grab_focus()


func _focus_pair(button: Button, other: Button) -> void:
	var target := button.get_path_to(other)
	button.focus_next = target
	button.focus_previous = target
	button.focus_neighbor_left = target
	button.focus_neighbor_right = target
	button.focus_neighbor_top = target
	button.focus_neighbor_bottom = target


func scroll_detail(key: Key) -> bool:
	if not is_detail_open() or key not in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END]:
		return false
	var scroll := _equipment_detail_overlay.find_child("EquipmentDetailScroll",true,false) as ScrollContainer
	var bar := scroll.get_v_scroll_bar()
	var distance := maxi(24,int(bar.page)-32)
	match key:
		KEY_PAGEUP: scroll.scroll_vertical -= distance
		KEY_PAGEDOWN: scroll.scroll_vertical += distance
		KEY_HOME: scroll.scroll_vertical = 0
		KEY_END: scroll.scroll_vertical = ceili(bar.max_value)
	return true


func _review_from_sheet() -> void:
	if not is_detail_open() or not _detail_review.visible or _detail_index<0 or _detail_index>=equipment_drop_entries.size():
		return
	var entry: Dictionary = equipment_drop_entries[_detail_index]
	if _equipment_state(entry) not in ["owned","equipped"]:
		return
	close_equipment_detail()
	_screen.on_review_drop_pressed(entry.instance_id,entry.slot)


func close_equipment_detail() -> void:
	_detail_index = -1
	if _equipment_detail_overlay != null:
		var current_focus: Control = _screen.get_viewport().gui_get_focus_owner() if _screen.is_inside_tree() else null
		if current_focus != null and _screen.is_ancestor_of(current_focus) \
				and not _equipment_detail_overlay.is_ancestor_of(current_focus):
			_equipment_detail_return_focus = current_focus
		_equipment_detail_overlay.visible = false
	var restored_focus := _equipment_detail_return_focus
	_equipment_detail_return_focus = null
	if restored_focus != null and is_instance_valid(restored_focus) and _screen.is_ancestor_of(restored_focus):
		restored_focus.grab_focus()
	else:
		_screen.focus_default_action()


func _on_equipment_detail_pressed(entry_index: int) -> void:
	_open_equipment_detail(entry_index)


func _on_equipment_detail_closed() -> void:
	close_equipment_detail()


func _on_previous_equipment_page() -> void:
	_set_equipment_page(_equipment_page - 1, _previous_page_button)


func focus_equipment(instance_id: String) -> void:
	for index in equipment_drop_entries.size():
		if String(equipment_drop_entries[index].get("instance_id", "")) == instance_id:
			_set_equipment_page(index)
			_focus_current_equipment.call_deferred()
			return


func _on_next_equipment_page() -> void:
	_set_equipment_page(_equipment_page + 1, _next_page_button)


func _set_equipment_page(page: int, focus_after_render: Control = null) -> void:
	if equipment_drop_entries.is_empty():
		return
	_equipment_page = clampi(page, 0, _equipment_page_count() - 1)
	_set_ledger(false)
	_equipment_detail_return_focus = focus_after_render
	close_equipment_detail()
	_loot_scroll.scroll_vertical = 0
	_render_equipment_cards()
	_inset.explain_pair(equipment_drop_entries[_equipment_page])
	if focus_after_render is Button and focus_after_render.disabled:
		_focus_current_equipment()


func _focus_current_equipment() -> void:
	if is_detail_open():
		return
	var review := _equipment_box.find_child("ReviewDrop_*", true, false) as Button
	if review != null and not review.disabled:
		review.grab_focus()
		return
	var detail := _equipment_box.find_child("EquipmentDetailButton", true, false) as Button
	if detail != null:
		detail.grab_focus()


## The player-facing name of one dropped item: an explicit name field on the drop
## first, then the published base item of the content table. Unknown raw ids stay
## in the folded diagnostic text instead of leaking onto the player-facing card.
## Keep "of Reach" and similar endings together on the reward plaque.
## The narrow cut lets even the longest two-affix names fit the same row.
func _fit_title(label: Label) -> void:
	var font: Font = ShellThemeScript.ui_font()
	var title := tr(label.text)
	var pixels := 28
	while pixels>23 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>357:
		pixels -= 1
	if font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>357:
		font = ShellThemeScript.data_font()
		pixels = 26
		while pixels>22 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>357:
			pixels -= 1
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",pixels)


func _item_display_name(entry: Dictionary) -> String:
	return _screen.equipment_model.display_name(entry)


func get_equipment_card_count() -> int:
	return _equipment_box.get_child_count() if _equipment_box != null else 0


func get_proxy_component_card_texts() -> Array[String]:
	var texts: Array[String] = []
	if _proxy_component_box == null:
		return texts
	for card in _proxy_component_box.get_children():
		var name_label := card.find_child("ProxyComponentName", true, false) as Label
		var protocol_label := card.find_child("ProxyComponentProtocol", true, false) as Label
		if name_label != null and protocol_label != null:
			texts.append("%s\n%s" % [name_label.text, protocol_label.text])
	return texts


## The complete field set of every card, in card order: slot, published name, base
## id, raw affix families, the untruncated instance id and the rest of the item
## record. The card face shows the name, the slot and the affixes; this accessor is
## what the evidence harness reads back, so a shortened id cannot pass unnoticed.
func get_equipment_card_texts() -> Array[String]:
	var texts: Array[String] = []
	if _equipment_box == null:
		return texts
	for child in _equipment_box.get_children():
		var text_value := _card_audit_text(child)
		if not text_value.is_empty():
			texts.append(text_value)
	return texts


## What each card really shows, read from its visible labels rather than from a
## cached string, so a drift between the card and this accessor cannot pass.
func get_equipment_card_summaries() -> Array[String]:
	var texts: Array[String] = []
	if _equipment_box == null:
		return texts
	for child in _equipment_box.get_children():
		var parts: Array[String] = []
		for node_name in [CARD_NAME_NODE_NAME, CARD_TEXT_NODE_NAME]:
			var label := child.find_child(node_name, true, false) as Label
			if label != null and not label.text.strip_edges().is_empty():
				parts.append(label.text)
		var words := child.find_child("DropBonuses",true,false)
		if words:
			for row in words.get_children():
				var fields := PackedStringArray()
				for node in row.get_children():
					if node is Label:
						fields.append(node.text)
				parts.append("  ".join(fields))
		if not parts.is_empty():
			texts.append(" · ".join(parts))
	return texts


## A card's own complete field line, wherever the card structure puts it.
func _card_audit_text(card: Node) -> String:
	var stored := String(card.get_meta(CARD_AUDIT_META, ""))
	if not stored.is_empty():
		return stored
	if card is Label:
		return (card as Label).text
	var label := card.find_child(CARD_TEXT_NODE_NAME, true, false) as Label
	return label.text if label != null else ""

## Rebuild the whole lane for a new settlement: the equipment page resets, the
## detail overlay closes, and the reward summary is recomputed from `rewards`.
func apply(result: Dictionary, rewards: Dictionary) -> void:
	equipment_drop_entries = ResultTextScript.equipment_entries(result, rewards)
	_equipment_page = _featured_index()
	_tray.prepare(equipment_drop_entries,_screen.equipment_model,_screen.equipment_model.affix_families)
	_loot_scroll.scroll_vertical = 0
	close_equipment_detail()
	var proxy_component_entries := ResultTextScript.proxy_component_entries(result)
	proxy_component_count = proxy_component_entries.size()
	_render_proxy_component_cards(proxy_component_entries)
	_render_equipment_cards()
	var full_reward_text := "\n".join(ResultTextScript.reward_lines(result, rewards, equipment_drop_entries, proxy_component_entries))
	reward_label.tooltip_text = full_reward_text
	_reward_detail_label.text = full_reward_text
	_ledger_art.texture = _ledger_emblem(result,proxy_component_entries)
	_set_ledger(false)
	_apply_first_skill_cue()
	_reward_summary_parts = ResultTextScript.compact_reward_parts(result, rewards, equipment_drop_entries, proxy_component_entries)
	apply_locale()
	_reward_detail_button.visible = " · ".join(_reward_summary_parts) != full_reward_text
	_render_core_rewards(rewards)
	var regroup: bool = _reward_summary_parts == [ResultTextScript.NO_REWARD_TEXT] and result.get("outcome")=="defeat"
	(_heading.get_child(0) as TextureRect).texture = Enamel.get_icon("gate" if regroup else "cache")
	var brought_back: bool = result.get("outcome")=="defeat" and result.get("expedition",false) and not equipment_drop_entries.is_empty()
	(_heading.get_child(1) as Label).text = "The road home" if regroup else ("Kept gear" if brought_back else DROP_HEADING)
	reward_label.get_parent().visible = not regroup
	_inset.present(result,rewards,equipment_drop_entries.is_empty() and not _core_rewards.visible and proxy_component_count==0)
	if not equipment_drop_entries.is_empty():
		_inset.explain_pair(equipment_drop_entries[_equipment_page])


# Highlight a granted growth effect without sorting the receipt. Ordinary
# drops and returns from an item comparison retain their original indices.
func _featured_index() -> int:
	for index in equipment_drop_entries.size():
		var entry: Dictionary = equipment_drop_entries[index]
		if UiKit.as_dictionary(entry.get("source",{})).get("type","")!="campaign_first_reward":
			continue
		if not String(entry.get("rune_id","")).is_empty() or not String(entry.get("law_id","")).is_empty():
			return index
	return 0


func apply_locale() -> void:
	_tray.refresh_names()
	if _screen.result.get("expedition",false):
		var text: String = _receipt.summary(_screen.result,equipment_drop_entries.size(),_skill_ready_in_build)
		_reward_detail_label.text = text
		reward_label.tooltip_text = text
	if _receipt.visible:
		_receipt.present(equipment_drop_entries,_screen.equipment_model,_equipment_page)
	if _examples.visible:
		_examples.present(_screen.player_readable)
	if not equipment_drop_entries.is_empty():
		var heading := _equipment_box.find_child(CARD_NAME_NODE_NAME,true,false) as Label
		if heading:
			_fit_title(heading)
		var summary := _equipment_box.find_child(CARD_TEXT_NODE_NAME,true,false) as Label
		if summary:
			var words := _equipment_box.find_child("DropBonuses",true,false)
			summary.text = _equipment_summary_text(equipment_drop_entries[_equipment_page],words!=null)
	var localized_parts: Array[String] = []
	for part in _reward_summary_parts:
		localized_parts.append(String(TranslationServer.translate(part)))
	reward_label.text = " · ".join(localized_parts)
	_refresh_changes()


func is_detail_open() -> bool:
	return _equipment_detail_overlay != null and _equipment_detail_overlay.visible
