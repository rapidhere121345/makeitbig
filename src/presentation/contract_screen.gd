class_name ContractScreen
extends Control

signal start_requested(config: Dictionary)
signal cancel_requested

const Frame := preload("res://src/presentation/result/result_engraving.gd")
const ShellThemeScript = preload("res://src/presentation/shell_theme.gd")
const EarlyCampaignRegistryScript = preload("res://src/content/early_campaign_registry.gd")
const RewardMark := preload("res://src/presentation/contract/reward_mark.gd")
const Departure := preload("res://src/presentation/contract/departure_card.gd")
const Routes := preload("res://src/presentation/contract/route_book.gd")
const Modal := preload("res://src/presentation/modal_frame.gd")
const Guide := preload("res://src/presentation/contract/ranger_guide.gd")
const Dispatch := preload("res://src/presentation/contract/dispatch_art.gd")
const Belt := preload("res://src/presentation/contract/departure_belt.gd")
const EarlySkillRegistryScript = preload("res://src/content/early_skill_registry.gd")
const PlayerReadableBuildScript = preload("res://src/presentation/player_readable_build.gd")
const ContractBuildTextScript = preload("res://src/presentation/contract_build_text.gd")
const PlayerFacingStatusScript = preload("res://src/presentation/player_facing_status.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const Hunts := preload("res://src/systems/stonechannel.gd")
const MODES := ["Manual", "Auto"]
const NODE_TITLES := {
	Hunts.IRON: "Stonechannel · Ironfall",
	Hunts.PRISM: "Stonechannel · Prism Ford",
	"tutorial_ranger_basics": "Prologue · Ranger Basics",
	"mainline_01_first_hunt": "Main 01 · First Hunt",
	"mainline_02_priority_under_pressure": "Main 02 · Raiders and Mages",
	"mainline_03_first_elite": "Main 03 · The Shielded Elite",
	"mainline_04_hazard_and_forge": "Main 04 · Hazards and the Forge",
	"mainline_05_growth_gate": "Main 05 · Shared Prey",
	"threshold_colossus": "Boss · Threshold Colossus",
	"auto_certification": "Auto Trial · First Delivery",
	"side_targeted_equipment": "Side · Gear Hunt",
	"side_affix_and_law_tallies": "Side · Arrow Gear and Tokens",
	"first_contract": "First Contract",
}
const TAG_LABELS := {
	"starter_fixed": "Fixed Starter Gear",
	"equipment_general": "Random gear",
	"main_hand": "Main Hand",
	"off_hand": "Off Hand",
	"gloves": "Gloves",
	"ring": "Ring",
	"piercing_probability": "Chain Chance",
	"shared_lifetime": "Chain Duration",
	"projectile_speed": "Arrow Speed",
	"targeting_distance": "Range",
	"turn_time": "Turn Time",
	"damage": "Damage",
	"critical": "Crit Chance",
	"survival": "Survival",
	"inscribe_tally": "Inscribe Law Tokens",
	"rewrite_tally": "Rewrite Law Tokens",
	"refine_tally": "Refine Law Tokens",
	"proxy_core_fixed": "Fixed Common Proxy Core",
	"starter_loadout": "Starter Equipment",
	"hunter_mark_skill": "Hunter's Mark",
	"dash_skill": "Dash",
	"equipment_compare_unlock": "Equipment Comparison",
	"breeding_split_item": "Guide Gloves with Split Shot · Equip at Loadout",
	"pack_hunt_mark_item": "Hawkeye Ring with Shared Prey · Equip at Loadout",
	"law_forge_unlock": "Tempering Anvil",
	"fixed_four_white_proxy_cores": "Four Common Proxy Cores",
	"early_campaign_complete": "Stonechannel hunts",
}
## Five values for deciding whether to leave town; the complete rules live in details.
const BUILD_PARAMETER_ORDER: Array[String] = ["damage", "max_health", "d", "p", "T"]
const ROAD_CONTEXT := {
	"mainline_01_first_hunt": "Outer Old Road · Hearthside's gates grow cold. Clear the road and bring back useful supplies.",
	"mainline_02_priority_under_pressure": "Old Road Loading Grounds · Follow the old freight route, watching for threats near and far.",
	"mainline_03_first_elite": "Salvage Grounds · Seek loot that can transform your gear, but deal with the elite's barrier first.",
	"mainline_04_hazard_and_forge": "Hazard Grounds · Navigate exposed ground and firelines to bring Law Tokens back to the town's forge.",
	"mainline_05_growth_gate": "Deep Old Road · Bring your prepared equipment and test it against reinforcements and hazards.",
	"threshold_colossus": "Threshold · The colossus guards the road. Face it when you are ready.",
	"auto_certification": "Proxy Trial · Send your proxy down the road with Taren’s first delivery.",
	"side_targeted_equipment": "Old Road Salvage · Fill gaps in your main hand, off hand, gloves, and ring slots.",
	"side_affix_and_law_tallies": "Old Road Salvage · Hunt for arrow bonuses and tokens to spend at the Forge.",
}
## Give story contracts an immediate job. The route book lists every encounter.
const ROAD_JOBS := {
	"mainline_01_first_hunt": "Clear the road for Taren’s cart",
	"mainline_02_priority_under_pressure": "Take back the loading grounds",
	"mainline_03_first_elite": "Bring down the shielded elite",
	"mainline_04_hazard_and_forge": "Bring Law Tokens back to Oren",
	"mainline_05_growth_gate": "Defeat the elite and its reinforcements",
	"threshold_colossus": "Defeat the Threshold Colossus",
	"auto_certification": "Make Taren’s first delivery",
}
const ROAD_NOTES := {
	"mainline_01_first_hunt": "Outer Old Road · Hearthside needs supplies before the next frost.",
	"mainline_02_priority_under_pressure": "Old Road Loading Grounds · Watch for a charge while you aim at the mages.",
	"mainline_03_first_elite": "Salvage Grounds · Fire when the elite’s barrier drops.",
	"threshold_colossus": "Threshold · Past the gate lies Stonechannel.",
	"auto_certification": "Proxy Trial · Watch your four cores guide the Ranger.",
}
const FALLBACK_LAYOUT := "snowbound_road"
## Hunts roll their rooms on departure. Each keeps the scenery of its region.
const HUNT_LAYOUTS := {Hunts.IRON: "quarry_pass", Hunts.PRISM: "river_crossing"}
const DESTINATION_MIN_HEIGHT := 90.0
const EMBER := Color("f29a78")
const MAX_SAFE_SEED_TEXT := "9007199254740991"

var _built := false
var _profile: Dictionary = {}
var _previous_config: Dictionary = {}
var _build_snapshot: Dictionary = {}
var _skill_registry = EarlySkillRegistryScript.new()
var _player_readable = PlayerReadableBuildScript.new()
var _status_message := ""
var _objective_label: Label
var _objective_caption: Label
var _objective_meta: Label
var _risk_label: Label
var _details_button: Button
var _details_dialog: AcceptDialog
var _details_label: Label
var _campaign_registry = EarlyCampaignRegistryScript.new()
var _profile_label: Label
var _build_label: Label
var _skill_row: Belt
var _parameter_grid: GridContainer
var _parameter_values := {}
var _health_caption: Label
var _contract_picker: OptionButton
var _contract_info_label: Label
var _reward_label: Label
var _first_reward_label: Label
var _first_caption: Label
var _loot_caption: Label
var _loot_mark: RewardMark
var _first_mark: RewardMark
var _first_reward_card: Control
var _contract_details_dialog: AcceptDialog
var _mode_picker: OptionButton
var _auto_lock_label: Label
var _seed_edit: LineEdit
var _status_label: Label
var _start_button: Button
var _cancel_button: Button
var _campaign_nodes: Array[Dictionary] = []
var _workspace: HBoxContainer
var _contract_scroll: ScrollContainer
var _build_scroll: ScrollContainer
var _destination_art: TextureRect
var _destination_heading: Label
var _destination_layout := FALLBACK_LAYOUT
var _start_transition_active := false
var _start_emitted := false
var _pending_start_config: Dictionary = {}
var _transition_overlay: Control
var _confirmation_button: Button
var _transition_tween: Tween
var _transition_control_state: Dictionary = {}
var _presentation_enabled_override: Variant = null


func _ready() -> void:
	_build_ui()
	_apply_presentation()
	_contract_picker.grab_focus()


func present(profile: Dictionary, previous_config: Dictionary = {}, status_message: String = "", build_snapshot: Dictionary = {}) -> void:
	if _start_transition_active:
		_end_start_transition()
	_profile = profile.duplicate(true)
	_previous_config = previous_config.duplicate(true)
	_build_snapshot = build_snapshot.duplicate(true)
	_status_message = status_message
	_start_emitted = false
	if _built:
		_apply_presentation()


func _build_ui() -> void:
	if _built:
		return
	_skill_registry.load_all()
	_campaign_registry.load_campaign()
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ShellThemeScript.create()
	ShellThemeScript.add_backdrop(self, "contract_screen")
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 28)
	margins.add_theme_constant_override("margin_top", 18)
	margins.add_theme_constant_override("margin_right", 28)
	margins.add_theme_constant_override("margin_bottom", 18)
	add_child(margins)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margins.add_child(page)
	_build_title(page)
	_workspace = HBoxContainer.new()
	_workspace.name = "ContractWorkspace"
	_workspace.add_theme_constant_override("separation", 20)
	_workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_workspace)
	_build_destination()
	_build_loadout()
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", EMBER)
	page.add_child(_status_label)
	_build_departure(page)
	_link_reading_order([_contract_picker, find_child("ContractDetailsButton", true, false),
		_details_button, _mode_picker, _start_button, _cancel_button])


func _build_title(page: VBoxContainer) -> void:
	var title_header := HBoxContainer.new()
	page.add_child(title_header)
	var title := Label.new()
	title.text = "East Gate · Contract Board"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_font_override("font", ShellThemeScript.ui_font())
	title_header.add_child(title)
	_profile_label = Label.new()
	_profile_label.add_theme_font_size_override("font_size", 18)
	_profile_label.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	title_header.add_child(_profile_label)


## Reads downward as choice, place, goal, danger and loot. The picture and the
## goal share spare height, so long copy borrows from the scenery.
func _build_destination() -> void:
	_contract_scroll = _workspace_scroll("ContractScroll")
	_contract_scroll.size_flags_stretch_ratio = 3.0
	var content := _workspace_card(_contract_scroll, "ContractPanel")
	_contract_picker = UiKit.picker()
	_contract_picker.name = "ContractPicker"
	_contract_picker.fit_to_longest_item = false
	_contract_picker.add_theme_constant_override("h_separation",12)
	_contract_picker.get_popup().add_theme_constant_override("h_separation",13)
	_contract_picker.get_popup().add_theme_constant_override("v_separation",9)
	_contract_picker.item_selected.connect(_on_contract_selected)
	content.add_child(_contract_picker)
	content.add_child(_create_destination_view())

	var brief := VBoxContainer.new()
	brief.name = "ContractBrief"
	brief.alignment = BoxContainer.ALIGNMENT_CENTER
	brief.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brief.add_theme_constant_override("separation", 4)
	content.add_child(brief)
	_objective_caption = _field_label("Possible Objectives")
	_objective_caption.name = "ObjectiveCaption"
	_objective_caption.add_theme_font_size_override("font_size", 18)
	_objective_caption.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	brief.add_child(_objective_caption)
	_objective_label = _field_label("")
	_objective_label.name = "CombatObjective"
	_objective_label.add_theme_font_size_override("font_size", 28)
	brief.add_child(_objective_label)
	_contract_info_label = _field_label("")
	_contract_info_label.name = "ContractInfoLabel"
	_contract_info_label.add_theme_font_size_override("font_size", 18)
	_contract_info_label.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	brief.add_child(_contract_info_label)
	_risk_label = _field_label("")
	_risk_label.name = "ContractRisk"
	_risk_label.add_theme_font_size_override("font_size", 20)
	_risk_label.add_theme_color_override("font_color", EMBER)
	brief.add_child(_risk_label)

	content.add_child(_bronze_rule())
	var reward_grid := GridContainer.new()
	reward_grid.columns = 2
	reward_grid.name = "ContractRewardChoices"
	reward_grid.add_theme_constant_override("h_separation", 20)
	content.add_child(reward_grid)
	_loot_mark = RewardMark.new()
	_first_mark = RewardMark.new()
	_reward_label = _reading_tile(reward_grid, "Loot Focus", "ContractRewardLabel", 22)
	_first_reward_label = _reading_tile(reward_grid, "First-Clear Rewards", "ContractFirstRewardLabel", 22)
	for reward: Label in [_reward_label, _first_reward_label]:
		reward.theme_type_variation = "DataLabel"
		reward.add_theme_color_override("font_color", Color("ffdc9e"))
	var receipt := HBoxContainer.new()
	receipt.add_theme_constant_override("separation", 16)
	content.add_child(receipt)
	_objective_meta = _field_label("")
	_objective_meta.name = "ContractScope"
	_objective_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objective_meta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_objective_meta.add_theme_font_size_override("font_size", 18)
	_objective_meta.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	receipt.add_child(_objective_meta)
	var contract_details := Button.new()
	contract_details.name = "ContractDetailsButton"
	contract_details.text = "Route and Reward Details"
	contract_details.pressed.connect(_open_contract_details)
	receipt.add_child(contract_details)

	var seed_label := _field_label("Contract Seed")
	seed_label.visible = false
	content.add_child(seed_label)
	_seed_edit = LineEdit.new()
	_seed_edit.name = "ContractSeed"
	_seed_edit.placeholder_text = "Example: 52969"
	_seed_edit.max_length = 20
	_seed_edit.visible = false
	content.add_child(_seed_edit)


## The place name sits on the scenery above a soft shade. The frame paints last
## so its corner clasps stay whole over the art.
func _create_destination_view() -> PanelContainer:
	var view := PanelContainer.new()
	view.name = "DestinationView"
	view.custom_minimum_size.y = DESTINATION_MIN_HEIGHT
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.size_flags_stretch_ratio = 3.4
	view.clip_contents = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_destination_art = TextureRect.new()
	_destination_art.name = "ContractDestinationArt"
	_destination_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_destination_art.stretch_mode = TextureRect.STRETCH_SCALE
	_destination_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_destination_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_destination_art.resized.connect(_frame_destination)
	view.add_child(_destination_art)

	var ramp := Gradient.new()
	ramp.set_color(0, Color(ShellThemeScript.INK, 0.0))
	ramp.set_color(1, Color(ShellThemeScript.INK, 0.88))
	ramp.set_offset(0, 0.3)
	var fade := GradientTexture2D.new()
	fade.gradient = ramp
	fade.width = 4
	fade.height = 128
	fade.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.name = "DestinationShade"
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(shade)

	var inset := MarginContainer.new()
	inset.size_flags_vertical = Control.SIZE_SHRINK_END
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.add_theme_constant_override("margin_left", 16)
	inset.add_theme_constant_override("margin_right", 16)
	inset.add_theme_constant_override("margin_bottom", 8)
	view.add_child(inset)
	var place := HBoxContainer.new()
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_theme_constant_override("separation", 10)
	inset.add_child(place)
	var icon := _create_station_icon(Dispatch.Enamel.get_icon("gate"))
	icon.name = "ContractMark"
	icon.custom_minimum_size = Vector2(40,40)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	place.add_child(icon)
	_destination_heading = _field_label("Choose Your Destination")
	_destination_heading.name = "ContractSourceHeading"
	_destination_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_destination_heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_destination_heading.add_theme_font_override("font", ShellThemeScript.ui_font())
	_destination_heading.add_theme_font_size_override("font_size", 26)
	_destination_heading.add_theme_color_override("font_outline_color", ShellThemeScript.INK)
	_destination_heading.add_theme_constant_override("outline_size", 5)
	place.add_child(_destination_heading)
	view.add_child(Frame.new(Frame.Kind.FRAME))
	return view


func _build_loadout() -> void:
	_build_scroll = _workspace_scroll("ContractBuildScroll")
	_build_scroll.size_flags_stretch_ratio = 2.0
	var content := _workspace_card(_build_scroll, "LoadoutPanel")
	content.name = "ContractBuildContent"
	content.add_child(Dispatch.portrait())
	_build_label = _field_label("")
	_build_label.name = "BuildLabel"
	_build_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(_build_label)
	_skill_row = Belt.new()
	content.add_child(_skill_row)
	content.add_child(_bronze_rule())
	_parameter_grid = GridContainer.new()
	_parameter_grid.name = "DepartureParameters"
	_parameter_grid.columns = 3
	_parameter_grid.add_theme_constant_override("h_separation", 8)
	_parameter_grid.add_theme_constant_override("v_separation", 8)
	content.add_child(_parameter_grid)
	for spec in [["damage", "Damage"], ["max_health", "Max Health"], ["d", "Range"], ["p", "Chain Chance"], ["T", "Chain Duration"], ["training", "Arrow growth"]]:
		_parameter_values[spec[0]] = _reading_tile(_parameter_grid, String(spec[1]), "Departure_" + String(spec[0]), 22 if spec[0] == "training" else 26)
	_details_button = Button.new()
	_details_button.name = "BuildDetailsButton"
	_details_button.text = "Skill and Build Details"
	_details_button.tooltip_text = "Change equipment at the Loadout; review your current skills and build here."
	_details_button.pressed.connect(_open_build_details)
	content.add_child(_details_button)


## The two footer groups share the workspace proportions, so the departure
## action sits squarely below the loadout it commits.
func _build_departure(page: VBoxContainer) -> void:
	var actions := HBoxContainer.new()
	actions.name = "ContractActions"
	actions.add_theme_constant_override("separation", 20)
	page.add_child(actions)
	var choices := HBoxContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.size_flags_stretch_ratio = 3.0
	choices.add_theme_constant_override("separation", 20)
	actions.add_child(choices)
	_cancel_button = Button.new()
	_cancel_button.name = "CancelContractButton"
	_cancel_button.text = "Return to Hearthside"
	_cancel_button.size_flags_vertical = Control.SIZE_SHRINK_END
	_cancel_button.pressed.connect(_on_cancel_pressed)
	choices.add_child(_cancel_button)

	var mode_panel := PanelContainer.new()
	mode_panel.name = "ContractModePanel"
	mode_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	choices.add_child(mode_panel)
	var mode_content := VBoxContainer.new()
	mode_content.name = "ContractModeContent"
	mode_content.add_theme_constant_override("separation", 2)
	mode_panel.add_child(mode_content)
	var caption := HBoxContainer.new()
	caption.add_theme_constant_override("separation", 12)
	mode_content.add_child(caption)
	var mode_heading := Label.new()
	mode_heading.name = "ModeHeading"
	mode_heading.text = "Expedition Mode"
	mode_heading.add_theme_font_size_override("font_size", 18)
	caption.add_child(mode_heading)
	_auto_lock_label = _field_label("")
	_auto_lock_label.name = "AutoLockLabel"
	_auto_lock_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_auto_lock_label.add_theme_font_size_override("font_size", 18)
	caption.add_child(_auto_lock_label)
	_mode_picker = UiKit.picker()
	_mode_picker.name = "ModePicker"
	_mode_picker.tooltip_text = "Expedition Mode · Locked on Departure"
	for mode: String in MODES:
		_mode_picker.add_icon_item(Dispatch.stamp(Dispatch.COMBAT if mode=="Manual" else Dispatch.PROXY),mode)
	_mode_picker.item_selected.connect(_skill_row.mode)
	mode_content.add_child(_mode_picker)

	_start_button = Button.new()
	_start_button.name = "StartButton"
	_start_button.text = "Accept Contract · Depart"
	ShellThemeScript.apply_primary_button(_start_button)
	_start_button.add_theme_font_size_override("font_size", 22)
	_start_button.custom_minimum_size.y = 58
	_start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_button.size_flags_stretch_ratio = 2.0
	_start_button.size_flags_vertical = Control.SIZE_SHRINK_END
	_start_button.pressed.connect(_on_start_pressed)
	actions.add_child(_start_button)


## Tab follows the decision from destination to departure, with the way back last.
func _link_reading_order(stops: Array) -> void:
	for index in stops.size():
		var current: Control = stops[index]
		var next: Control = stops[(index + 1) % stops.size()]
		current.focus_next = current.get_path_to(next)
		next.focus_previous = next.get_path_to(current)


func _bronze_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(ShellThemeScript.AMBER, 0.45)
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func _workspace_scroll(node_name: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ShellThemeScript.hide_passive_scrollbar_chrome(scroll)
	_workspace.add_child(scroll)
	return scroll


func _workspace_card(scroll: ScrollContainer, node_name: String) -> VBoxContainer:
	var panel := Frame.folio(node_name == "ContractPanel")
	panel.name = node_name
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	return content


func _field_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## Unknown destinations keep the snowbound road in view.
func show_destination(layout_id: String) -> void:
	_destination_layout = layout_id if Dispatch.LANDMARKS.has(layout_id) else FALLBACK_LAYOUT
	_frame_destination()


## Authored routes show their final stop. Rolled routes show their first possible
## region, because their rooms are only chosen on departure.
func destination_layout(node: Dictionary) -> String:
	var id := String(node.get("id", ""))
	if HUNT_LAYOUTS.has(id):
		return HUNT_LAYOUTS[id]
	var definition: Dictionary = _campaign_registry.get_node(id)
	var rooms: Array = definition.get("room_sequence", [])
	if not rooms.is_empty():
		return String(rooms.back().get("layout_id", FALLBACK_LAYOUT))
	var template: Dictionary = definition.get("room_template", {})
	var regions: Array = template.get("layout_ids", [])
	return FALLBACK_LAYOUT if regions.is_empty() else String(regions[0])


func _destination_name(node: Dictionary) -> String:
	var id := String(node.get("id", ""))
	if HUNT_LAYOUTS.has(id):
		return String(NODE_TITLES[id]).get_slice(" · ", 1)
	if _names_place_in_heading(id):
		return String(ROAD_CONTEXT[id]).get_slice(" · ", 0)
	if _campaign_registry.get_node(id).is_empty():
		return "Choose Your Destination"
	return String(_campaign_registry.layout_info(destination_layout(node)).get("display_name", "Choose Your Destination"))


## Rolled side routes have no single stop, so their authored place name leads.
func _names_place_in_heading(id: String) -> bool:
	return ROAD_CONTEXT.has(id) and _campaign_registry.get_node(id).get("room_sequence", []).is_empty()


func _frame_destination() -> void:
	if is_instance_valid(_destination_art):
		Dispatch.frame(_destination_art,Dispatch.horizon(_destination_layout),Dispatch.LANDMARKS[_destination_layout])


func _reading_tile(parent: Control, caption: String, value_name: String, value_size: int) -> Label:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var material := ShellThemeScript.section_style()
	material.content_margin_left = 0
	material.content_margin_right = 0
	material.content_margin_top = 2
	material.content_margin_bottom = 2
	tile.add_theme_stylebox_override("panel", material)
	parent.add_child(tile)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 2)
	var title := _field_label(caption)
	if value_name == "Departure_max_health":
		_health_caption = title
	if value_name in ["ContractFirstRewardLabel","ContractRewardLabel"]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",12)
		tile.add_child(line)
		var gift := value_name=="ContractFirstRewardLabel"
		if gift:
			_first_caption = title
			_first_reward_card = tile
		else:
			_loot_caption = title
		var mark := _first_mark if gift else _loot_mark
		mark.name = value_name+"Mark"
		line.add_child(mark)
		body.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(body)
	else:
		tile.add_child(body)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	body.add_child(title)
	var value := _field_label("—")
	value.name = value_name
	value.mouse_filter = Control.MOUSE_FILTER_PASS
	value.add_theme_font_size_override("font_size", value_size)
	body.add_child(value)
	return value


## Presentation reads the resolved Build; it never recomputes equipment stats.
func _present_departure_build(build: Dictionary, level: int) -> void:
	var resolved := _resolved_build()
	var skills := ContractBuildTextScript.component_values(build, resolved, "skills", "skill_id")
	_skill_row.present(skills,_skill_registry,level)
	_build_label.text = "Current build data unavailable" if resolved.is_empty() else ""
	_build_label.visible = resolved.is_empty()
	_parameter_grid.visible = not resolved.is_empty()
	var parameters: Dictionary = resolved.get("final_parameters", {}) if resolved.get("final_parameters", {}) is Dictionary else {}
	var immortal := bool(_build_snapshot.get("expedition",false)) and PlayerReadableBuildScript.immortal(_profile)
	_health_caption.text = "Life" if immortal else "Max Health"
	for key: String in BUILD_PARAMETER_ORDER:
		var label: Label = _parameter_values[key]
		label.theme_type_variation = "DataLabel"
		label.get_parent().get_parent().visible = parameters.has(key)
		if key == "max_health":
			if immortal:
				label.text = "Immortal"
				label.add_theme_color_override("font_color", Guide.JADE)
				label.tooltip_text = PlayerReadableBuildScript.EVERLIFE_HINT
				continue
			label.remove_theme_color_override("font_color")
		label.text = _player_readable.format_parameter_value(key, parameters.get(key)).trim_suffix(" distance units")
		label.tooltip_text = _player_readable.format_parameter(key, parameters.get(key))
	var conclusion := _growth_conclusion(resolved)
	(_parameter_values.training as Label).text = PlayerReadableBuildScript.growth_title(conclusion)
	(_parameter_values.training as Label).tooltip_text = PlayerReadableBuildScript.growth_hint(conclusion)


func _create_station_icon(texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(112, 112)
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _apply_presentation() -> void:
	var class_id := str(_profile.get("initial_class", "Not Created"))
	_profile_label.text = "Current profile: %s" % ("Ranger" if class_id == "ranger" else class_id)
	var level := 0
	if _build_snapshot.get("expedition", false) and _profile.has("character"):
		level = CharacterProgression.snapshot(_profile.character).level
		_profile_label.text = "Ranger   ·   Lv.%d" % level
	_present_departure_build(_active_build(), level)
	if _details_dialog != null:
		_details_dialog.hide()
	if _contract_details_dialog != null:
		_contract_details_dialog.hide()
	_campaign_nodes = _campaign_node_snapshot()
	_populate_contract_picker()
	_seed_edit.text = str(_previous_config.get("seed", 52969))
	_apply_selected_contract()
	_set_status(_status_message)


func _campaign_node_snapshot() -> Array[Dictionary]:
	var campaign_value: Variant = _build_snapshot.get("campaign", {})
	var campaign: Dictionary = campaign_value if campaign_value is Dictionary else {}
	var nodes_value: Variant = campaign.get("nodes", _build_snapshot.get("campaign_nodes", []))
	var nodes: Array[Dictionary] = []
	if nodes_value is Array:
		for entry_value in nodes_value:
			if entry_value is Dictionary:
				nodes.append((entry_value as Dictionary).duplicate(true))
	if not nodes.is_empty():
		return nodes
	return [{
		"id": "first_contract",
		"kind": "legacy",
		"available": true,
		"completed": false,
		"repeatable": true,
		"allowed_modes": MODES.duplicate(),
		"room_count": 1,
		"drop_tags": [],
		"first_reward_tags": [],
		"unlock_prerequisites": [],
	}]


func _populate_contract_picker() -> void:
	_contract_picker.clear()
	for node in _campaign_nodes:
		var node_id := String(node.get("id", ""))
		var completed := bool(node.get("completed", false))
		var repeatable := bool(node.get("repeatable", false))
		var available := bool(node.get("available", false))
		var title := String(NODE_TITLES.get(node_id,node_id))
		_contract_picker.add_icon_item(Dispatch.order(node),title)
		var index := _contract_picker.item_count - 1
		_contract_picker.set_item_metadata(index, node.duplicate(true))
		if completed and not repeatable:
			_contract_picker.set_item_tooltip(index,"[Complete] "+title)
		elif not available:
			_contract_picker.set_item_tooltip(index,"[Locked] "+title)
		_contract_picker.set_item_disabled(index, not available or (completed and not repeatable))

	var campaign_value: Variant = _build_snapshot.get("campaign", {})
	var campaign: Dictionary = campaign_value if campaign_value is Dictionary else {}
	var requested_id := String(_previous_config.get("contract_id", ""))
	if requested_id.is_empty() or _find_selectable_contract(requested_id) < 0:
		requested_id = String(campaign.get("next_mainline_node_id", ""))
	if requested_id.is_empty():
		# New arrivals see the next unmastered hunt. Replays preserve the
		# explicitly selected route, including the two earlier side contracts.
		for node in _campaign_nodes:
			if node.has("hunt_rank") and node.completion_count < Hunts.MAX_RANK:
				requested_id = node.id
				break
	var selected := _find_selectable_contract(requested_id)
	if selected < 0:
		selected = _first_selectable_contract()
	if selected >= 0:
		_contract_picker.select(selected)
	_start_button.disabled = selected < 0


func _find_selectable_contract(node_id: String) -> int:
	for index in _contract_picker.item_count:
		var node_value: Variant = _contract_picker.get_item_metadata(index)
		if node_value is Dictionary and String((node_value as Dictionary).get("id", "")) == node_id and not _contract_picker.is_item_disabled(index):
			return index
	return -1


func _first_selectable_contract() -> int:
	for index in _contract_picker.item_count:
		if not _contract_picker.is_item_disabled(index):
			return index
	return -1


func _selected_contract() -> Dictionary:
	if _contract_picker == null or _contract_picker.selected < 0:
		return {}
	var value: Variant = _contract_picker.get_item_metadata(_contract_picker.selected)
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


func _apply_selected_contract() -> void:
	var node := _selected_contract()
	show_destination(destination_layout(node))
	_destination_heading.text = _destination_name(node)
	_objective_caption.hide()
	if node.is_empty():
		_auto_lock_label.hide()
		_objective_meta.text = ""
		_objective_label.text = "No contracts are currently available"
		_contract_info_label.text = "Return to town to prepare first."
		_risk_label.text = ""
		_loot_mark.hide()
		_loot_caption.text = "Loot Focus"
		_reward_label.tooltip_text = ""
		_reward_label.text = "No confirmed reward record is available."
		_first_reward_card.hide()
		_start_button.disabled = true
		return
	var auto_unlocked := bool(_build_snapshot.get("auto_mode_unlocked", false))
	var allowed_modes_value: Variant = node.get("allowed_modes", ["Manual"])
	var allowed_modes: Array = allowed_modes_value if allowed_modes_value is Array else ["Manual"]
	for index in MODES.size():
		var mode := String(MODES[index])
		var disabled := mode not in allowed_modes or (mode == "Auto" and not auto_unlocked)
		_mode_picker.set_item_disabled(index, disabled)
		_mode_picker.set_item_tooltip(index, "Defeat the Threshold Colossus first." if mode == "Auto" and not auto_unlocked else "")
	var requested_mode := String(_previous_config.get("mode", "Manual"))
	var requested_index := MODES.find(requested_mode)
	if requested_index < 0 or _mode_picker.is_item_disabled(requested_index):
		requested_index = -1
		for index in MODES.size():
			if not _mode_picker.is_item_disabled(index):
				requested_index = index
				break
	if requested_index >= 0:
		_mode_picker.select(requested_index)
		_skill_row.mode(requested_index)
	_present_mode_lock(allowed_modes, auto_unlocked)
	_objective_meta.text = "Expedition · 2–3 min" if _build_snapshot.get("expedition", false) else "%d stages" % maxi(1, int(node.get("room_count", 1)))
	if node.has("experience_reward"):
		_objective_meta.text += "  ·  Completion XP %d" % int(node.get("experience_reward", 0))
	var tasks := _combat_objective(node).get_slice("\n", 1)
	_objective_label.text = ROAD_JOBS.get(node.id,tasks) if _build_snapshot.get("expedition",false) else tasks
	_objective_caption.visible = bool(node.get("repeatable", false)) and not node.has("hunt_rank")
	_contract_info_label.text = _contract_brief(node)
	_risk_label.text = _route_risks(node, true)
	_risk_label.visible = not _risk_label.text.is_empty()
	_show_rewards(node)
	if node.has("hunt_rank"):
		_present_hunt(node)
	_apply_suggested_seed(node)
	_start_button.disabled = requested_index < 0


func _show_rewards(node: Dictionary) -> void:
	var drops: Array = node.get("drop_tags",[])
	var grants: Array = node.get("first_reward_tags",[])
	var source := str(drops.front()) if not drops.is_empty() else ""
	_loot_caption.text = "Unlock" if source=="proxy_core_fixed" else "Loot Focus"
	_loot_mark.show_mark("inscribe_tally" if "inscribe_tally" in drops else source,false)
	_first_mark.show_mark(str(grants.front()) if not grants.is_empty() else "",true)
	_reward_label.text = _compact_tags(drops)
	_reward_label.tooltip_text = _tag_summary(node.get("drop_tags", []))
	_first_caption.text = "Ranks Cleared" if node.has("hunt_rank") else "First-Clear Rewards"
	_first_reward_card.visible = not node.get("repeatable",false) and not node.get("completed",false) and not grants.is_empty()
	_first_reward_label.text = _compact_tags(node.get("first_reward_tags", []))
	_first_reward_label.tooltip_text = _tag_summary(grants)
	if source=="proxy_core_fixed":
		_reward_label.tooltip_text = "Auto unlocks after the Threshold Colossus"
	var affinity := _focus_key(node)
	if affinity!="":
		_first_reward_card.show()
		_first_mark.show_mark(affinity,true)
		_first_caption.text = _focus_source(node)
		_first_reward_label.text = _focus_stat(affinity)
		_first_reward_label.tooltip_text = _focus_hint(node)


func _focus_key(node: Dictionary) -> String:
	var family := str(node.get("pickup_affix",node.get("cycle_affix","")))
	if family=="maximum_health" and _profile.get("immortality", {}).get("unlocked",false):
		return "converted"
	return family if family in RewardMark.FAMILIES else ""


func _focus_stat(key: String) -> String:
	if key=="converted":
		return "Converted gear"
	return RewardMark.Gear.TYPES[RewardMark.FAMILIES[key]]


func _focus_source(node: Dictionary) -> String:
	if node.has("pickup_affix"):
		return "Road pickup"
	return "Guaranteed on victory" if node.get("cycle_due",false) else "Every third victory"


func _focus_hint(node: Dictionary) -> String:
	if node.has("pickup_affix"):
		return "Max Health becomes an attack bonus of the same tier." if _focus_key(node)=="converted" else "Collect the marked item before leaving the road."
	return "Your equipped gear determines the guaranteed bonus."


## Says why a mode cannot be chosen, beside the control it limits.
func _present_mode_lock(allowed_modes: Array, auto_unlocked: bool) -> void:
	var waiting := "Auto" in allowed_modes and not auto_unlocked
	if waiting:
		_auto_lock_label.text = "Auto unlocks after the Threshold Colossus"
	else:
		_auto_lock_label.text = "Your proxy leads" if not "Manual" in allowed_modes else "You control the Ranger"
	_auto_lock_label.visible = waiting or allowed_modes.size() == 1
	_auto_lock_label.add_theme_color_override("font_color", EMBER if waiting else ShellThemeScript.NEUTRAL)


func _present_hunt(node: Dictionary) -> void:
	var iron: bool = node.id == Hunts.IRON
	var rank := int(node.hunt_rank)
	var medals := mini(Hunts.MAX_RANK, int(node.completion_count))
	_first_mark.show_mark("ranks",true)
	_loot_mark.show_mark("maximum_health" if iron else "piercing_continuation",false)
	# Keep the source templates in the controls so an open board follows
	# a language switch without repopulating the route or mode pickers.
	_objective_meta.text = "Act II  ·  Rank %d/3  ·  %d XP" % [rank, node.experience_reward]
	_objective_label.text = "Break the Ironfall guard" if iron else "Clear the prism crossing"
	_contract_info_label.text = "Taren needs a safe route for the repair crews."
	if rank >= 2:
		_contract_info_label.text = "Dodge through a shockwave to refresh Frost Ring." if iron else "Dodge through a beam to refresh Volley."
	_risk_label.text = "Dodge falling iron and its shockwaves." if iron else "Step between beams. Watch the gaps."
	_risk_label.show()
	_reward_label.text = ("%d of 3 · Max Health" if iron else "%d of 3 · Chain Chance") % rank
	_reward_label.tooltip_text = ("Max Health" if iron else "Chain Chance") + "\n" + "Guaranteed on victory. Each rank focuses one more drop."
	if iron and _profile.get("immortality", {}).get("unlocked", false):
		_loot_mark.show_mark("converted",false)
		_reward_label.text = "%d of 3 · Converted gear" % rank
		_reward_label.tooltip_text = "Max Health becomes an attack bonus of the same tier."
	_first_reward_card.show()
	_first_reward_label.text = "◆".repeat(medals) + "◇".repeat(Hunts.MAX_RANK - medals)
	_first_reward_label.tooltip_text = "Clear each rank once. Rank III stays open for repeat hunts."


func _contract_brief(node: Dictionary) -> String:
	if _build_snapshot.get("expedition",false) and node.id in ROAD_JOBS:
		if Routes.has_clock(_campaign_registry.get_node(node.id)):
			return Routes.clock_note()
		if node.id in ROAD_NOTES:
			return ROAD_NOTES[node.id]
	var context := String(ROAD_CONTEXT.get(String(node.get("id", "")), "Check your loadout before deciding to depart."))
	if _names_place_in_heading(String(node.get("id", ""))):
		context = context.get_slice(" · ", 1)
	var lines: Array[String] = [context.get_slice(".", 0) + "."]
	var progress := _repeatable_progress_text(node,true)
	if not progress.is_empty():
		lines = [progress]
	return "\n".join(lines)


func _compact_tags(value: Variant) -> String:
	if not value is Array or value.is_empty():
		return "None"
	if value.has("inscribe_tally"):
		return "Gear and Law Tokens" if "piercing_probability" in value else "Inscribe · Rewrite · Refine"
	if value.has("equipment_general") and value.size()>1:
		return "Bow · Gloves" if value.size()==3 and value.has("main_hand") and value.has("gloves") else "All four gear slots"
	if value.has("piercing_probability") and value.size()>3:
		return "Arrow bonuses"
	var names: Array[String] = []
	for tag: Variant in value:
		var full := String(RewardMark.NAMES.get(tag,TAG_LABELS.get(String(tag), String(tag))))
		names.append(full.get_slice("(", 0).strip_edges())
	var brief := ("\n" if "hunter_mark_skill" in value else " · ").join(names.slice(0, 3))
	if names.size() > 3:
		brief += " · %d more" % (names.size() - 3)
	return brief


func _route_risks(node: Dictionary, brief := false) -> String:
	var definition := _campaign_registry.get_node(String(node.get("id", "")))
	var rooms: Array = definition.get("room_sequence", []).duplicate()
	if definition.get("room_template", {}) is Dictionary and not (definition.get("room_template", {}) as Dictionary).is_empty():
		rooms.append(definition.room_template)
	var names := {"exposed_ground_zone": "Exposed Ground", "moving_fireline": "Moving Fireline", "periodic_barrier": "Periodic Barrier", "summon_reinforcements": "Reinforcements"}
	var risks: Array[String] = []
	for room: Dictionary in rooms:
		for field: String in ["hazard_ids", "elite_rule_ids"]:
			for id: String in room.get(field, []):
				var label := String(names.get(id, id))
				if not label in risks: risks.append(label)
	if risks.is_empty(): return ""
	if brief and risks.size() == names.size():
		return "Exposed ground, firelines, barriers and reinforcements"
	return ("Possible encounters · " if bool(node.get("repeatable", false)) else "Watch for · ") + " / ".join(risks)


func _open_contract_details() -> void:
	if _start_transition_active: return
	var button := find_child("ContractDetailsButton", true, false) as Button
	if _contract_details_dialog == null:
		_contract_details_dialog = AcceptDialog.new()
		_contract_details_dialog.name = "ContractDetailsDialog"
		_contract_details_dialog.title = "Route and Rewards"
		_contract_details_dialog.ok_button_text = "Return to Contract"
		_contract_details_dialog.theme = theme
		_contract_details_dialog.confirmed.connect(button.grab_focus)
		_contract_details_dialog.canceled.connect(button.grab_focus)
		add_child(_contract_details_dialog)
		_contract_details_dialog.add_child(Routes.new())
	var node := _selected_contract()
	var id := String(node.get("id",""))
	var title := String(NODE_TITLES.get(id,"Contract"))
	var progress := _repeatable_progress_text(node).strip_edges()
	var story := _contract_route_summary(node).get_slice("\n",0)
	var goals := _combat_objective(node)
	var risk := _route_risks(node)
	var rewards := _contract_reward_summary(node)
	if node.has("hunt_rank"):
		story = _contract_info_label.text
		goals = _objective_label.text
		risk = _risk_label.text
		rewards = "\n".join([_reward_label.text, _reward_label.tooltip_text, _first_reward_label.tooltip_text])
		progress = _objective_meta.text
	var book := _contract_details_dialog.get_node("RouteBook") as Routes
	book.present(_campaign_registry,id,title,story,goals,risk,rewards,progress)
	Modal.present(_contract_details_dialog,Vector2i(1004,608))


	_contract_details_dialog.get_ok_button().grab_focus()


## Reads authored combat objectives. Repeatable routes show their possible tasks,
## rather than pretending their rooms have already been rolled.
func _combat_objective(node: Dictionary) -> String:
	var definition: Dictionary = _campaign_registry.get_node(String(node.get("id", "")))
	var objectives: Array[String] = []
	var names := {"clear": "Clear Enemies", "hunt_elite": "Defeat Elite", "timed_break": "Speed Clear (optional)"}
	var rooms: Array = definition.get("room_sequence", [])
	for value: Variant in rooms:
		if not value is Dictionary:
			continue
		var room: Dictionary = value
		var task := "Defeat the Threshold Colossus" if String(room.get("boss_id", "")) == "threshold_colossus" else String(names.get(String(room.get("objective_id", "")), "Complete Stage Objectives"))
		if not task in objectives:
			objectives.append(task)
	if objectives.is_empty():
		var template: Dictionary = definition.get("room_template", {})
		for value: Variant in template.get("objective_ids", []):
			objectives.append(String(names.get(String(value), "Complete Stage Objectives")))
	var prefix := "Possible Objectives" if bool(node.get("repeatable", false)) else "Combat Objectives"
	if _build_snapshot.get("expedition", false):
		return prefix + "\n" + " / ".join(objectives)
	return "%s · %d stages\n%s" % [prefix, maxi(1, int(node.get("room_count", 1))), " / ".join(objectives) if not objectives.is_empty() else "Complete the objectives marked in each stage"]


func _contract_route_summary(node: Dictionary) -> String:
	var lines: Array[String] = []
	var context := String(ROAD_CONTEXT.get(String(node.get("id", "")), "Review objectives and your loadout before departing."))
	lines.append(context)
	var progress := _repeatable_progress_text(node)
	if not progress.is_empty():
		lines.append(progress.trim_prefix("\n"))
	if not bool(node.get("available", false)):
		lines.append("Unlock requirement: %s" % _node_title_summary(node.get("unlock_prerequisites", [])))
	return "\n".join(lines)


func _contract_reward_summary(node: Dictionary) -> String:
	var lines: Array[String] = []
	if "proxy_core_fixed" in node.get("drop_tags",[]):
		lines.append("Auto unlocks after the Threshold Colossus")
	else:
		lines.append("Loot focus: %s" % _tag_summary(node.get("drop_tags", [])))
	var focus := _focus_key(node)
	if focus!="":
		lines.append(_focus_source(node)+" · "+_focus_stat(focus))
		lines.append(_focus_hint(node))
	var first: bool = not node.get("repeatable",false) and not node.get("completed",false)
	if first:
		lines.append("First-clear rewards: %s" % _tag_summary(node.get("first_reward_tags", [])))
	if node.has("experience_reward"):
		lines.append("Completion XP: %d%s" % [int(node.get("experience_reward", 0)), " (including first clear)" if first else ""])
	return "\n".join(lines)


func _apply_suggested_seed(node: Dictionary) -> void:
	var value: Variant = node.get("suggested_seed", null)
	if not _is_exact_int(value):
		return
	_seed_edit.text = str(int(value))


func _is_exact_int(value: Variant) -> bool:
	return value is int and not (value is bool)


func _is_non_negative_int(value: Variant) -> bool:
	return _is_exact_int(value) and int(value) >= 0


func _is_positive_int(value: Variant) -> bool:
	return _is_exact_int(value) and int(value) >= 1


func _repeatable_progress_text(node: Dictionary, brief := false) -> String:
	if not bool(node.get("repeatable", false)):
		return ""
	var completion_value: Variant = node.get("completion_count", null)
	var attempt_value: Variant = node.get("next_attempt_number", null)
	var completion := int(completion_value) if _is_non_negative_int(completion_value) else -1
	var attempt := int(attempt_value) if _is_positive_int(attempt_value) else -1
	if attempt < 0 and completion >= 0:
		attempt = completion + 1
	elif completion < 0 and attempt >= 1:
		completion = attempt - 1
	if attempt < 1 or completion < 0:
		return ""
	var record := "Wins  %d  ·  Run  %d" % [completion,attempt]
	if node.get("id","")!="side_affix_and_law_tallies":
		return record
	var due := int(node.get("cycle_target",attempt + (3 - attempt % 3) % 3))
	if not brief:
		return record+"\nGuaranteed targeted equipment every 3 completions"
	if due==attempt:
		return record+"  ·  Guaranteed targeted equipment this run"
	return record+"  ·  Targeted drop on win %d" % due


func _tag_summary(value: Variant) -> String:
	if not (value is Array) or (value as Array).is_empty():
		return "None"
	var labels: Array[String] = []
	for tag_value in (value as Array):
		var tag := String(tag_value)
		labels.append(String(TAG_LABELS.get(tag, tag)))
	return ", ".join(labels)


func _node_title_summary(value: Variant) -> String:
	if not (value is Array) or (value as Array).is_empty():
		return "None"
	var labels: Array[String] = []
	for node_id_value in (value as Array):
		var node_id := String(node_id_value)
		labels.append(String(NODE_TITLES.get(node_id, node_id)))
	return ", ".join(labels)


func _set_status(message: String) -> void:
	_status_label.text = PlayerFacingStatusScript.message(message)
	_status_label.visible = not message.is_empty()


func _on_start_pressed() -> void:
	## In a visible run the route leaves as soon as the transition emits, so a
	## second click is blocked for the lifetime of this screen. Headless checks use
	## the immediate path and still need to exercise validation on later inputs.
	if _start_transition_active or (_start_emitted and _should_animate_start_transition()):
		return
	var seed_text := _seed_edit.text.strip_edges()
	var parsed_seed := _parse_seed_text(seed_text)
	if not bool(parsed_seed.get("ok", false)):
		_set_status("Invalid contract preparation data. Go back and retry.")
		return
	var active_build := _active_build()
	var preset_id := str(active_build.get("preset_id", "")).strip_edges()
	if preset_id.is_empty():
		preset_id = str(_resolved_build().get("growth_classification", "")).strip_edges()
	if preset_id.is_empty():
		_set_status("Required build information is missing; the contract cannot start.")
		return
	if _mode_picker.selected < 0 or _mode_picker.is_item_disabled(_mode_picker.selected):
		_set_status("This mode is unavailable. Choose an unlocked expedition mode.")
		return
	var selected_contract := _selected_contract()
	if selected_contract.is_empty() or not bool(selected_contract.get("available", false)):
		_set_status("This node's unlock requirements have not been met.")
		return
	if bool(selected_contract.get("completed", false)) and not bool(selected_contract.get("repeatable", false)):
		_set_status("This campaign node is already complete.")
		return
	var config := {
		"contract_id": String(selected_contract.get("id", "")),
		"mode": MODES[_mode_picker.selected],
		"preset_id": preset_id,
		"seed": int(parsed_seed.get("value", 0)),
		"room_count": maxi(1, int(selected_contract.get("room_count", 1))),
	}
	_set_status("")
	_begin_start_transition(config)


## Test and automation hook: it completes a visible start transition immediately.
## The same path is used automatically when no display is available.
func complete_start_transition() -> void:
	if not _start_transition_active:
		return
	var config := _pending_start_config.duplicate(true)
	_end_start_transition()
	_start_emitted = true
	start_requested.emit(config)


func _review_departure() -> void:
	if not _start_transition_active:
		return
	_end_start_transition()
	_start_button.grab_focus()


func _end_start_transition() -> void:
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	_transition_tween = null
	if is_instance_valid(_transition_overlay):
		_transition_overlay.hide()
		_transition_overlay.queue_free()
	_transition_overlay = null
	_confirmation_button = null
	_pending_start_config.clear()
	_start_transition_active = false
	_restore_transition_controls()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or not is_visible_in_tree():
		return
	if (_details_dialog != null and _details_dialog.visible) or (_contract_details_dialog != null and _contract_details_dialog.visible):
		return
	get_viewport().set_input_as_handled()
	if _start_transition_active:
		_review_departure()
	else:
		_on_cancel_pressed()


func set_presentation_enabled(enabled: bool) -> void:
	_presentation_enabled_override = enabled


func _begin_start_transition(config: Dictionary) -> void:
	_start_transition_active = true
	_pending_start_config = config.duplicate(true)
	if _details_dialog != null:
		_details_dialog.hide()
	_lock_transition_controls()
	if not _should_animate_start_transition():
		complete_start_transition()
		return
	_transition_overlay = _create_start_transition_overlay()
	add_child(_transition_overlay)
	_confirmation_button.grab_focus()
	_transition_tween = create_tween()
	_transition_tween.set_parallel(true)
	_transition_tween.tween_property(_transition_overlay, "modulate:a", 1.0, 0.10)
	var card := _transition_overlay.get_node("Center/AcceptanceCard") as Control
	var rule := _transition_overlay.get_node("Center/AcceptanceCard/Content/Rule") as Control
	_transition_tween.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(rule, "custom_minimum_size:x", 320.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _create_start_transition_overlay() -> Control:
	var overlay := Departure.new()
	var name_on_board := String(NODE_TITLES.get(_pending_start_config.contract_id,"Contract"))
	overlay.present(name_on_board,_pending_start_config.mode,_objective_meta.text)
	_confirmation_button = overlay.leave
	overlay.leave.pressed.connect(complete_start_transition)
	overlay.review.pressed.connect(_review_departure)
	return overlay


func _lock_transition_controls() -> void:
	_transition_control_state = {
		"contract_disabled": _contract_picker.disabled,
		"mode_disabled": _mode_picker.disabled,
		"seed_editable": _seed_edit.editable,
		"start_disabled": _start_button.disabled,
		"cancel_disabled": _cancel_button.disabled,
		"details_disabled": _details_button.disabled,
		"route_disabled": (find_child("ContractDetailsButton",true,false) as Button).disabled,
	}
	_contract_picker.disabled = true
	_mode_picker.disabled = true
	_seed_edit.editable = false
	_start_button.disabled = true
	_cancel_button.disabled = true
	_details_button.disabled = true
	(find_child("ContractDetailsButton",true,false) as Button).disabled = true


func _restore_transition_controls() -> void:
	if _transition_control_state.is_empty():
		return
	_contract_picker.disabled = bool(_transition_control_state.get("contract_disabled", false))
	_mode_picker.disabled = bool(_transition_control_state.get("mode_disabled", false))
	_seed_edit.editable = bool(_transition_control_state.get("seed_editable", true))
	_start_button.disabled = bool(_transition_control_state.get("start_disabled", false))
	_cancel_button.disabled = bool(_transition_control_state.get("cancel_disabled", false))
	_details_button.disabled = _transition_control_state.details_disabled
	(find_child("ContractDetailsButton",true,false) as Button).disabled = _transition_control_state.route_disabled
	_transition_control_state.clear()


func _should_animate_start_transition() -> bool:
	if _presentation_enabled_override != null:
		return bool(_presentation_enabled_override)
	if OS.has_feature("headless"):
		return false
	var display_name := DisplayServer.get_name().to_lower()
	if display_name.is_empty() or display_name.contains("headless"):
		return false
	for raw_arg in OS.get_cmdline_user_args():
		var arg := String(raw_arg).to_lower()
		if arg == "--presentation-off" or arg.begins_with("--presentation-off=") or arg == "--auto-smoke" or arg == "--test":
			return false
	return true


func _parse_seed_text(text: String) -> Dictionary:
	var normalized := text.strip_edges()
	if normalized.is_empty():
		return {"ok": false}
	var negative := normalized.begins_with("-")
	var digits := normalized.substr(1) if negative or normalized.begins_with("+") else normalized
	if digits.is_empty():
		return {"ok": false}
	for index in digits.length():
		var codepoint := digits.unicode_at(index)
		if codepoint < 0x30 or codepoint > 0x39:
			return {"ok": false}
	while digits.length() > 1 and digits.begins_with("0"):
		digits = digits.substr(1)
	if (
		digits.length() > MAX_SAFE_SEED_TEXT.length()
		or (digits.length() == MAX_SAFE_SEED_TEXT.length() and digits > MAX_SAFE_SEED_TEXT)
	):
		return {"ok": false}
	var value := digits.to_int()
	return {"ok": true, "value": -value if negative else value}


func _on_cancel_pressed() -> void:
	if _start_transition_active:
		return
	cancel_requested.emit()


func _on_contract_selected(_index: int) -> void:
	if _start_transition_active:
		return
	_apply_selected_contract()
	_set_status("")


func _active_build() -> Dictionary:
	var nested: Variant = _build_snapshot.get("active_build", _build_snapshot)
	return nested as Dictionary if nested is Dictionary else {}


func _open_build_details() -> void:
	if _start_transition_active:
		return
	if _details_dialog == null:
		_details_dialog = AcceptDialog.new()
		_details_dialog.name = "BuildDetailsDialog"
		_details_dialog.title = "Skill and Build Details"
		_details_dialog.ok_button_text = "Return to Contract"
		_details_dialog.theme = theme
		_details_dialog.confirmed.connect(_restore_details_focus)
		_details_dialog.canceled.connect(_restore_details_focus)
		add_child(_details_dialog)
		var scroll := ScrollContainer.new()
		scroll.name = "DetailsScroll"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		scroll.offset_left = 20
		scroll.offset_top = 16
		scroll.offset_right = -20
		scroll.offset_bottom = -64
		_details_dialog.add_child(scroll)
		_details_label = _field_label("")
		_details_label.name = "FullBuildRules"
		_details_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(_details_label)
	var side := bool(_build_snapshot.get("expedition",false))
	var guide := _details_dialog.get_node_or_null("RangerGuide") as Guide
	_details_label.get_parent().visible = not side
	if guide != null:
		guide.visible = side
	if side:
		if guide == null:
			guide = Guide.new()
			_details_dialog.add_child(guide)
		var level: int = CharacterProgression.snapshot(_profile.get("character",{})).level
		guide.show_guide(_build_snapshot,level,_skill_registry,_player_readable,"build",PlayerReadableBuildScript.immortal(_profile))
		return
	var resolved := _resolved_build()
	var build := _active_build()
	_details_label.text = "%s\n\n%s\n\nGrowth Conclusion: %s\n\n%s" % [_components_summary(build, resolved), ContractBuildTextScript.parameter_line(resolved, _player_readable), _growth_conclusion(resolved), ContractBuildTextScript.core_skill_summary(build, resolved, _skill_registry, _player_readable)]
	var available := get_viewport_rect().size
	Modal.present(_details_dialog,Vector2i(minf(900, available.x - 80), minf(580, available.y - 80)))
	_details_dialog.get_ok_button().grab_focus()


func _restore_details_focus() -> void:
	_details_button.grab_focus()


func _resolved_build() -> Dictionary:
	var value: Variant = _build_snapshot.get("resolved_build", null)
	if not value is Dictionary:
		return {}
	var resolved: Dictionary = value
	if not bool(resolved.get("ok", true)):
		return {}
	return resolved


func _growth_conclusion(resolved: Dictionary) -> String:
	var training_value: Variant = _build_snapshot.get("training", {})
	var training: Dictionary = training_value if training_value is Dictionary else {}
	return ContractBuildTextScript.growth_conclusion(resolved, training)


func _components_summary(build: Dictionary, resolved: Dictionary) -> String:
	return ContractBuildTextScript.components_summary(build, resolved, _skill_registry, _player_readable)
