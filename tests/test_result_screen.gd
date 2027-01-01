extends SceneTree

const ResultScreenScript = preload("res://src/presentation/result_screen.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const Assert := preload("res://tests/helpers/assert.gd")

## The approved English UI floor (approved baseline: Text 18-22 display pixels).
const FONT_FLOOR := 18
const EDGE_EPSILON := 0.5
const FULL_INSTANCE_ID := "drop_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
const LONG_DROP_COUNT := 10
const ICON_ATLAS_PATH := "res://art/production/p1/early_loop_v01/atlas.json"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var won_clock := {"rewards":{"bonus_earned":true}}
	var missed_clock := {"rewards":{"bonus_lost":true}}
	var speed := preload("res://src/presentation/result/result_text.gd")
	var both := {"room_results":[won_clock,{},missed_clock],"rewards":{"bonus_earned":true,"bonus_lost":true}}
	_expect(speed.speed_goals(both)==Vector2i(1,2) and speed.speed_goals(missed_clock)==Vector2i(0,1)
		and speed.speed_goals({})==Vector2i.ZERO,"count each time goal once and ignore unscored encounters",failures)
	var screen = ResultScreenScript.new()
	root.add_child(screen)
	var review_requests: Array[Dictionary] = []
	screen.loadout_review_requested.connect(func(instance_id: String, slot: String) -> void:
		review_requests.append({"instance_id": instance_id, "slot": slot})
	)
	screen.present({
		"outcome": "victory",
		"unlock": {
			"proxy_unlocked": true,
			"components": [
				{"id": "near_enemy_horizon", "name": "Near-Enemy Sight"},
				{"id": "direct_gait", "name": "Direct-Approach Legs"},
				{"id": "single_key_execution", "name": "Single-Key Executor"},
				{"id": "short_trace_memory", "name": "Short-Trace Memory"},
			],
		},
		"rewards": {"drop_label": "Common Core Chest"},
	})
	var text: String = screen.get_reward_text()
	_expect(text.contains("Proxy Bay Unlocked") and text.contains("Near-Enemy Sight, Direct-Approach Legs, Single-Key Executor, Short-Trace Memory"), "result: first proxy unlock did not list the four human-readable cores", failures)
	_expect(text.contains("visit the Proxy Bay for Auto contracts"), "result: first proxy unlock omitted the next step", failures)
	var core_rewards: GridContainer = screen.find_child("FirstKillCoreRewards", true, false)
	_expect(core_rewards != null and core_rewards.visible and core_rewards.get_child_count() == 4,
		"result: real first-unlock reward must render the four published core cards", failures)
	for core_id in ["near_enemy_horizon", "direct_gait", "single_key_execution", "short_trace_memory"]:
		_expect(screen.find_child("CoreReward_" + core_id, true, false) != null,
			"result: first-unlock core icon missing: " + core_id, failures)
	var compact_summary := screen.find_child("RewardSummary", true, false) as Label
	_expect(compact_summary != null and compact_summary.text.contains("Proxy Cores: 4")
		and not compact_summary.text.contains("\n"),
		"result: first-unlock summary stayed a long text wall", failures)
	screen.present({"outcome": "victory", "unlock": {"proxy_unlocked": true,
		"components": [{"id": "near_enemy_horizon", "name": "Near-Enemy Sight"}]}})
	_expect(core_rewards.get_child_count() == 1,
		"result: explicit partial reward was incorrectly padded to four granted cores", failures)
	screen.present({"outcome": "victory", "rewards": {"law_tallies_delta": {"inscribe": 1, "rewrite": 0, "refine": 0}, "drop_label": "Common Longbow"}})
	text = screen.get_reward_text()
	_expect(text.contains("Inscribe Law Tokens: 1") and text.contains("Common Longbow") and not text.contains("dice") and not text.contains("Proxy Bay Unlocked"), "result: canonical ordinary reward was not rendered", failures)
	_expect(not core_rewards.visible and core_rewards.get_child_count() == 0,
		"result: ordinary reward retained first-kill core cards", failures)

	# --- proxy component drops: separate inventory semantics, no equipment action ---
	screen.present(_proxy_drop_payload())
	text = screen.get_reward_text()
	var proxy_cards: Array[String] = screen.get_proxy_component_card_texts()
	_expect(text.contains("Proxy component stored · Not Installed") and text.contains("Current proxy build unchanged"),
		"result: proxy component settlement summary lost its uninstalled semantics", failures)
	_expect(proxy_cards.size() == 2 and proxy_cards[0].contains("Mark Prism · Perception Slot")
		and proxy_cards[0].contains("Protocol: Distinguish marked targets, elites, and bosses; retain 2 candidates")
		and proxy_cards[1].contains("Range-Keeping Legs · Action Slot")
		and proxy_cards[1].contains("bands follow Piercing Arrow's actual range")
		and proxy_cards[0].contains("Not installed; current proxy build unchanged"),
		"result: proxy component cards lost English name, slot, full protocol, or unchanged-build copy", failures)
	var proxy_protocol := screen.find_child("ProxyComponentProtocol", true, false) as Label
	var proxy_detail := screen.find_child("ProxyComponentDetailButton", true, false) as Button
	_expect(proxy_protocol != null and not proxy_protocol.is_visible_in_tree()
		and proxy_detail != null and proxy_detail.text == "Protocol Details",
		"result: low-frequency proxy protocols were expanded into the main decision view", failures)
	_expect(screen.get_equipment_card_count() == 1
		and screen.find_child("ProxyComponentDrops", true, false) != screen.find_child("EquipmentCards", true, false)
		and screen.find_child("ReviewDrop_marking_prism", true, false) == null,
		"result: proxy component drops were mixed into equipment drops or actions", failures)
	screen.present({"outcome": "victory", "rewards": {}})
	_expect(screen.get_proxy_component_card_texts().is_empty()
		and not screen.get_reward_text().contains("Proxy component stored"),
		"result: repeated presentation retained stale proxy component drops", failures)

	var forge_unlock := {"outcome":"victory","expedition":true,"first_reward_tags":["law_forge_unlock"],
		"room_results":[missed_clock],"rewards":{"law_tallies_delta":{"inscribe":1,"rewrite":1,"refine":1}}}
	var stored := forge_unlock.duplicate(true)
	screen.present(forge_unlock)
	(screen.find_child("RewardDetailButton",true,false) as Button).pressed.emit()
	var lesson := screen.find_child("ForgeExamples",true,false) as Control
	var examples := PackedStringArray()
	for label: Label in lesson.find_children("*","Label",true,false):
		examples.append(label.text)
	_expect(lesson.is_visible_in_tree() and "Chain Chance  +6 points" in examples and
		"Chain Chance  +7 points" in examples and "Arrow Speed  +10%" in examples and forge_unlock==stored,
		"result: the Anvil examples use the catalog without touching the receipt",failures)
	var ticket := screen.find_child("RewardDetailText",true,false) as Label
	_expect("Loot unchanged" in ticket.text,"result: explain a missed speed goal in the receipt",failures)
	(screen.find_child("RewardDetailButton",true,false) as Button).pressed.emit()
	_expect(not lesson.visible,"result: examples close with the receipt",failures)

	# --- equipment drops: multiple pieces ---
	var drops: Array = [
		{
			"instance_id": "drop_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
			"base_item_id": "oak_short_bow",
			"slot": "main_hand",
			"affixes": [{"family_id": "piercing_probability", "tier": 2}],
			"source": {"type": "campaign_drop", "id": "room_1"},
		},
		{
			"instance_id": "drop_fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210",
			"base_item_id": "leather_gloves",
			"slot": "gloves",
			"affixes": [{"family_id": "damage", "tier": 1}, {"family_id": "critical", "tier": 3}],
			"source": {"type": "campaign_drop", "id": "room_2"},
		},
		"not-a-dictionary",
		{"slot": "ring_1"},
	]
	screen.present({
		"outcome": "victory",
		"first_reward_tags": ["hunter_mark_skill", "equipment_compare_unlock", "breeding_split_item"],
		"rewards": {
			"drop_label": "Old Drop",
			"equipment_drops": drops,
			"equipment_drop_count": 2,
		},
	}, {}, {"inventory": {"equipment": drops}, "active_build": {"equipped_item_ids": {}}})
	text = screen.get_reward_text()
	var cards: Array[String] = _all_equipment_audits(screen)
	_expect(text.contains("Equipment Gained: 2 Items"), "result: equipment header missing or wrong count", failures)
	_expect(text.contains("First-Clear Rewards") and text.contains("Hunter's Mark") and text.contains("Equipment comparison unlocked")
		and text.contains("Split Shot equipment added to storage"),
		"result: first-clear acquisition facts disappeared when equipment also dropped", failures)
	_expect(cards.size() == 2, "result: expected exactly 2 equipment cards (bad entries skipped), got %d" % cards.size(), failures)
	if cards.size() == 2:
		_expect(cards[0].contains("Main Hand") and cards[0].contains("oak_short_bow") and cards[0].contains("piercing_probability T2") and cards[0].contains("drop_01234567"), "result: first equipment card missing slot/base/affix/short id: " + cards[0], failures)
		_expect(cards[1].contains("Gloves") and cards[1].contains("damage T1") and cards[1].contains("critical T3"), "result: second equipment card missing multi-affix detail: " + cards[1], failures)
	var review_button := screen.find_child("ReviewDrop_drop_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef", true, false) as Button
	var page_two := screen.find_child("EquipmentNextPage", true, false) as Button
	_expect(review_button != null and review_button.text == "Compare at Loadout", "result: equipment drop has no direct loadout comparison action", failures)
	if review_button != null:
		var actions := review_button.get_parent()
		var long_summary := actions.get_parent().find_child("EquipmentCardText", false, false)
		_expect(long_summary != null and actions.get_index() < long_summary.get_index(),
			"result: the direct comparison action is hidden below the long equipment description", failures)
		review_button.pressed.emit()
	_expect(review_requests == [{"instance_id": drops[0].instance_id, "slot": "main_hand"}],
		"result: loadout review action emitted the wrong drop identity or slot", failures)
	var face: Array[String] = screen.get_equipment_card_summaries()
	var first_detail := _open_equipment_detail_text(screen)
	_expect(first_detail.contains("Unknown Affix Tier II") and not first_detail.contains("piercing_probability"),
		"result: unknown affix should be readable without raw IDs", failures)
	var next_face: Array[String] = []
	if page_two != null and not page_two.disabled:
		page_two.pressed.emit()
		next_face = screen.get_equipment_card_summaries()
	_expect(face.size() == 1 and next_face.size() == 1, "result: expected one card per page", failures)
	if face.size() == 1 and next_face.size() == 1:
		_expect(face[0].contains("In Bag") and face[0].contains("Unknown Affix Tier II"),
			"result: missing inventory state or readable affix: " + face[0], failures)
		_expect(face[0].contains("Unknown Equipment") and not face[0].contains("oak_short_bow") and not face[0].contains("piercing_probability"),
			"result: raw item IDs leaked onto card face", failures)
		_expect(not face[0].contains("drop_0123") and not next_face[0].contains("drop_fedc") and not face[0].contains("Power"),
			"result: internal identity or power recommendation leaked onto card face", failures)

	# --- repeated present must not accumulate cards ---
	screen.present({
		"outcome": "victory",
		"rewards": {"equipment_drops": drops, "equipment_drop_count": 2},
	})
	_expect(screen.get_equipment_card_count() == 1, "result: re-present accumulated equipment cards: %d" % screen.get_equipment_card_count(), failures)

	# --- count=0 falls back to legacy view, no phantom equipment ---
	screen.present({
		"outcome": "victory",
		"rewards": {"drop_id": "old_drop", "equipment_drops": drops, "equipment_drop_count": 0},
	})
	text = screen.get_reward_text()
	_expect(screen.get_equipment_card_count() == 0, "result: count=0 still rendered equipment cards", failures)
	_expect(screen.find_children("ReviewDrop_*", "Button", true, false).is_empty(), "result: a legacy-only reward exposed a phantom equipment review action", failures)
	_expect(not text.contains("Equipment Gained"), "result: count=0 claimed equipment gains", failures)
	_expect(text.contains("old_drop"), "result: count=0 fallback lost legacy drop text: " + text, failures)

	# --- missing count field still shows drops; missing drops keeps legacy ---
	screen.present({"outcome": "victory", "rewards": {"equipment_drops": [drops[0]]}})
	_expect(screen.get_equipment_card_count() == 1 and screen.get_reward_text().contains("Equipment Gained: 1 Items"), "result: drops without explicit count not displayed", failures)
	screen.present({"outcome": "victory", "first_reward_tags": ["dash_skill"], "rewards": {"equipment_drops": [drops[0]], "equipment_drop_count": "1"}})
	_expect(screen.get_equipment_card_count() == 1 and screen.get_reward_text().contains("Dash"), "result: numeric string count or first reward was not rendered", failures)
	screen.present({"outcome": "victory", "first_reward_tags": ["early_campaign_complete"], "rewards": {}})
	_expect(screen.get_reward_text().contains("Early journey complete"), "result: Auto certification did not present the early-game graduation reward", failures)
	_expect(not (screen.get("_ending_button") as Button).visible, "result: ordinary victory exposed the ending action", failures)
	screen.present({"outcome": "final_victory", "first_reward_tags": ["early_campaign_complete"], "rewards": {}})
	_expect((screen.get("_ending_button") as Button).visible, "result: final victory did not expose the ending action", failures)

	# --- boss defeat: the first screen shows the single primary cause, its action,
	#     and the short report without losing rewards or equipment cards ---
	var defeat_drops: Array = [drops[0]]
	screen.present({
		"outcome": "defeat",
		"report": "DEFEAT — the ranger fell after 12.0s. Refit at base.",
		"primary_bottleneck": {
			"id": "growth_convergent",
			"title": "Growth converged; the piercing chain could not grow",
			"action": "Find growth-chance affixes in targeted side contracts, then return with a growing piercing chain",
			"destination": "mainline_05_growth_gate",
		},
		"first_reward_tags": ["hunter_mark_skill"],
		"rewards": {"equipment_drops": defeat_drops, "equipment_drop_count": 1},
	})
	var diagnosis: String = screen.get_diagnosis_text()
	_expect(diagnosis.contains("Main Failure Cause") and diagnosis.contains("Growth converged")
		and diagnosis.contains("Suggested Action") and diagnosis.contains("Find growth-chance affixes"),
		"result: defeat first screen did not show the single primary cause and action", failures)
	var report_text: String = screen.get_report_text()
	_expect(report_text.contains("Battle Report") and report_text.contains("DEFEAT"),
		"result: defeat first screen did not show the short report", failures)
	_expect(screen.get_equipment_card_count() == 1
		and screen.get_reward_text().contains("Equipment Gained: 1 Items")
		and screen.get_reward_text().contains("Hunter's Mark"),
		"result: defeat diagnosis hid rewards or equipment cards", failures)

	# --- defeat without a bottleneck renders no phantom diagnosis; report still shows ---
	screen.present({"outcome": "defeat", "report": "short defeat note", "rewards": {}})
	_expect(screen.get_diagnosis_text().is_empty()
		and screen.get_report_text().contains("short defeat note"),
		"result: defeat without a bottleneck mis-rendered diagnosis or report", failures)

	# --- non-defeat outcomes never surface the defeat diagnosis ---
	screen.present({"outcome": "victory", "report": "won", "primary_bottleneck": {"id": "x", "title": "t", "action": "a"}})
	_expect(screen.get_diagnosis_text().is_empty() and screen.get_report_text().is_empty(),
		"result: victory surfaced the defeat diagnosis", failures)

	screen.present({"outcome": "victory", "rewards": {"drop_label": "Common Core Chest"}})
	_expect(screen.get_equipment_card_count() == 0 and screen.get_reward_text().contains("Common Core Chest"), "result: legacy-only result leaked equipment state", failures)

	# --- a settlement that never reported a reading must not draw a zero for it,
	#     while a reading that really is 0 is drawn as the number it is ---
	screen.present({"outcome": "victory", "rewards": {}})
	await _frames(2)
	for key in ["elapsed", "kills", "casts", "rooms"]:
		var hidden_tile: Control = screen.find_child("MetricTile_%s" % key, true, false)
		_expect(hidden_tile != null and not hidden_tile.visible,
			"result: %s was drawn for a field the settlement never reported" % key, failures)
	_expect(screen.find_child("MetricTile_ticks", true, false) == null,
		"result: internal tick count escaped the test console", failures)
	var sparse_detail: String = screen.get_detail_text()
	_expect(sparse_detail.contains("Runtime Readings: Not Recorded") and not sparse_detail.contains("0.00 s") and not sparse_detail.contains("Authoritative Tick: 0"),
		"result: the detail block fabricated readings the settlement never made: %s" % sparse_detail, failures)
	screen.present({
		"outcome": "victory",
		"elapsed_seconds": 0.0,
		"ticks": 0,
		"casts": 0,
		"defeated": 0,
		"rooms_completed": 0,
		"room_count": 1,
		"rewards": {},
	})
	await _frames(2)
	for key in ["elapsed", "kills", "casts", "rooms"]:
		var shown_tile: Control = screen.find_child("MetricTile_%s" % key, true, false)
		_expect(shown_tile != null and shown_tile.visible, "result: a reported %s was hidden" % key, failures)
	var zero_kills: Label = screen.find_child("MetricValue_kills", true, false)
	var zero_elapsed: Label = screen.find_child("MetricValue_elapsed", true, false)
	var zero_rooms: Label = screen.find_child("MetricValue_rooms", true, false)
	var drawn := [
		zero_kills.text if zero_kills != null else "<missing>",
		zero_elapsed.text if zero_elapsed != null else "<missing>",
		zero_rooms.text if zero_rooms != null else "<missing>",
	]
	_expect(zero_kills != null and zero_kills.text == "0" and zero_elapsed != null and zero_elapsed.text == "0.00 s"
		and zero_rooms != null and zero_rooms.text == "0 / 1",
		"result: reported zeros were not drawn as the readings they are: %s" % str(drawn), failures)
	_expect(screen.get_detail_text().contains("Authoritative Tick: 0") and screen.get_detail_text().contains("Kills: 0"),
		"result: the detail table dropped a reported zero: %s" % screen.get_detail_text(), failures)

	# --- real card structure: one card per drop, the published English name and
	#     affixes on the face, the complete field line still readable for audit ---
	screen.present({
		"outcome": "victory",
		"rewards": {
			"equipment_drops": [{
				"instance_id": FULL_INSTANCE_ID,
				"base_item_id": "ashwood_longbow",
				"slot": "main_hand",
				"affixes": [{"family_id": "piercing_probability", "tier": 2}],
			}],
			"equipment_drop_count": 1,
		},
	})
	await _frames(3)
	var card_nodes := _find_all(screen, "EquipmentCard")
	_expect(card_nodes.size() == 1, "result: the drop did not render exactly one named card", failures)
	var card_texts: Array[String] = screen.get_equipment_card_texts()
	_expect(card_texts.size() == 1 and card_texts[0].contains(FULL_INSTANCE_ID),
		"result: get_equipment_card_texts shortened the authoritative instance id: %s" % str(card_texts), failures)
	_expect(card_texts.size() == 1 and card_texts[0].contains("ashwood_longbow") and card_texts[0].contains("piercing_probability T2") and card_texts[0].contains("Main Hand"),
		"result: the card lost a slot, base or affix name", failures)
	var published_face: Array[String] = screen.get_equipment_card_summaries()
	_expect(published_face.size() == 1 and published_face[0].contains("Ash Longbow") and published_face[0].contains("Main Hand")
		and not published_face[0].contains("ashwood_longbow") and not published_face[0].contains(FULL_INSTANCE_ID),
		"result: the card face did not lead with the published item name and slot: %s" % str(published_face), failures)
	# The affix family the content table publishes is named; one it does not cover
	# keeps its raw id, which the earlier drop already exercised.
	screen.present({
		"outcome": "victory",
		"rewards": {
			"equipment_drops": [{
				"instance_id": FULL_INSTANCE_ID,
				"base_item_id": "ashwood_longbow",
				"slot": "main_hand",
				"affixes": [{"family_id": "piercing_continuation", "tier": 2}],
			}],
			"equipment_drop_count": 1,
		},
	})
	await _frames(2)
	var named_affix_face: Array[String] = [_open_equipment_detail_text(screen)]
	_expect(named_affix_face.size() == 1 and named_affix_face[0].contains("Echoing Ash Longbow")
		and named_affix_face[0].contains("Tier II") and named_affix_face[0].contains("Chain Chance")
		and named_affix_face[0].contains("+7 points") and named_affix_face[0].contains("20% chance plus 7 percentage points gives 27%")
		and named_affix_face[0].contains("Base") and named_affix_face[0].contains("Damage") and named_affix_face[0].contains("×1.12")
		and named_affix_face[0].contains("Stats as found  ·  Check Loadout for current gear")
		and not named_affix_face[0].contains("piercing_continuation"),
		"result: a published affix family was not shown under its English name: %s" % str(named_affix_face), failures)
	# Full semantic payloads expose rune/law copy and optional current-to-equipped values.
	screen.present({
		"outcome": "victory",
		"rewards": {
			"equipment_drops": [{
				"instance_id": FULL_INSTANCE_ID,
				"base_item_id": "ashwood_longbow",
				"slot": "main_hand",
				"affixes": [{"family_id": "piercing_continuation", "tier": 2}],
				"rune_id": "breeding_split",
				"law_id": "pack_hunt_mark",
				"current_parameters": {"damage": 100.0, "turn": 0.4},
				"equipped_parameters": {"damage": 112.0, "turn": 0.36},
			}],
			"equipment_drop_count": 1,
		},
	})
	await _frames(2)
	var semantic_face: Array[String] = [_open_equipment_detail_text(screen)]
	_expect(semantic_face.size() == 1 and semantic_face[0].contains("Split Shot") and semantic_face[0].contains("Shared Prey")
		and semantic_face[0].contains("Current -> Equipped") and semantic_face[0].contains("Turn Time (Lower Is Better)"),
		"result: rune/law semantics or comparison copy missing: %s" % str(semantic_face), failures)
	screen.present({
		"outcome": "victory",
		"rewards": {
			"equipment_drops": [{
				"instance_id": FULL_INSTANCE_ID,
				"base_item_id": "ashwood_longbow",
				"slot": "main_hand",
				"affixes": [{"family_id": "piercing_probability", "tier": 2}],
			}],
			"equipment_drop_count": 1,
		},
	})
	await _frames(2)
	# The re-present swapped the cards, so the icon checks address the live nodes.
	card_nodes = _find_all(screen, "EquipmentCard")
	if FileAccess.file_exists(ICON_ATLAS_PATH) and card_nodes.size() == 1:
		var slot_badge := card_nodes[0].find_child("EquipmentSlotBadge", true, false) as TextureRect
		var subject_icon := card_nodes[0].find_child("EquipmentBaseIcon", true, false) as TextureRect
		_expect(slot_badge != null and subject_icon != null, "result: the published slot badge and the item icon were not both drawn", failures)
		if slot_badge != null and subject_icon != null:
			_expect(String(slot_badge.get_meta("canonical_id", "")) == "equipment_slot.main_hand"
				and String(subject_icon.get_meta("canonical_id", "")) == "equipment.ashwood_longbow",
				"result: the card icons are not addressed by canonical id", failures)
			_expect(subject_icon.custom_minimum_size == Vector2(64.0, 64.0) and slot_badge.custom_minimum_size == Vector2(32.0, 32.0),
				"result: the slot badge and the item icon must not be two same-size images: %s / %s" % [str(subject_icon.custom_minimum_size), str(slot_badge.custom_minimum_size)], failures)
		var full_size := 0
		for icon in _texture_rects(card_nodes[0]):
			if icon.custom_minimum_size.x >= 64.0:
				full_size += 1
		_expect(full_size == 1, "result: the card drew %d full-size icons instead of one subject" % full_size, failures)

	# --- raw authority fields remain available to the test console provider, but
	#     never create a second technical panel in the player result screen ---
	var settlement_payload := {
		"outcome": "defeat",
		"contract_id": "threshold_colossus",
		"mode": "Manual",
		"seed": 4242,
		"rooms_completed": 1,
		"room_count": 2,
		"ticks": 360,
		"elapsed_seconds": 12.0,
		"casts": 24,
		"defeated": 3,
		"failure_reason": "enemy/391/fan_ranged",
		"report": "DEFEAT — the ranger fell after 12.0s.",
		"room_results": [
			{"outcome": "victory", "ticks": 100, "casts": 9, "defeated": 3},
			{"outcome": "defeat", "ticks": 260, "casts": 15, "defeated": 0, "failure_reason": "enemy/391/fan_ranged"},
		],
		"future_authority_field": {"note": "kept"},
		"rewards": {"equipment_drops": [{"instance_id": FULL_INSTANCE_ID, "base_item_id": "ashwood_longbow", "slot": "main_hand", "affixes": []}], "equipment_drop_count": 1, "future_reward_field": 7},
	}
	screen.present(settlement_payload)
	await _frames(3)
	var detail_panel: Control = screen.find_child("ResultDetailPanel", true, false)
	var detail_toggle: Button = screen.find_child("DetailToggleButton", true, false)
	_expect(detail_panel == null and detail_toggle == null and not screen.is_detail_visible(),
		"result: raw result controls escaped the test console", failures)
	var detail: String = screen.get_detail_text()
	_expect(detail.contains(FULL_INSTANCE_ID), "result: the detail block dropped the untruncated instance id", failures)
	_expect(detail.contains("future_authority_field") and detail.contains("future_reward_field"),
		"result: metadata outside the known table was silently dropped: %s" % detail, failures)
	_expect(detail.contains("Ember Mage") and detail.contains("Room 2"),
		"result: the per-room failure source was not presented as English copy", failures)
	var bottleneck_tooltip := (screen.find_child("EvidenceBody_bottleneck", true, false) as Label).tooltip_text
	var visible_failure_copy := screen.get_run_facts_text() + "\n" + detail + "\n" + bottleneck_tooltip
	_expect(visible_failure_copy.contains("Ember Mage") and not visible_failure_copy.contains("enemy/391/fan_ranged")
		and not visible_failure_copy.contains("fan_ranged") and not visible_failure_copy.contains("/391/"),
		"result: visible failure copy leaked a raw source id: %s" % visible_failure_copy, failures)
	_expect(screen.get_run_facts_text().contains("threshold_colossus") and screen.get_run_facts_text().contains("End Reason: Ember Mage"),
		"result: the visible facts line lost the contract or the named loss: %s" % screen.get_run_facts_text(), failures)

	# --- the settlement payload is readable back for evidence capture ---
	_expect(String(screen.get_presented_result().get("contract_id", "")) == "threshold_colossus"
		and String(screen.get_presented_result().get("failure_reason", "")) == "enemy/391/fan_ranged"
		and String(settlement_payload.get("failure_reason", "")) == "enemy/391/fan_ranged",
		"result: the presented payload did not retain the raw failure reason", failures)

	# --- screen-bounded workspace: pinned header/footer, one scrolling middle,
	#     nothing past the sides, and no English copy under 18px ---
	for logical_size in [Vector2i(1024, 576), Vector2i(1280, 720), Vector2i(1600, 900)]:
		var host := SubViewport.new()
		host.size = logical_size
		root.add_child(host)
		var sized_screen = ResultScreenScript.new()
		host.add_child(sized_screen)
		sized_screen.present(_proxy_drop_payload())
		await _frames(3)
		_expect(sized_screen.size == Vector2(logical_size),
			"result: proxy component layout did not adopt %dx%d: %s" % [logical_size.x, logical_size.y, str(sized_screen.size)], failures)
		for control in _visible_controls(sized_screen):
			var proxy_rect := control.get_global_rect()
			if proxy_rect.size.x <= 0.0 or proxy_rect.size.y <= 0.0:
				continue
			_expect(proxy_rect.position.x >= -EDGE_EPSILON and proxy_rect.end.x <= float(logical_size.x) + EDGE_EPSILON,
				"result: proxy component layout overflows horizontally at %dx%d: %s %s" % [logical_size.x, logical_size.y, control.name, str(proxy_rect)], failures)
		root.remove_child(host)
		host.free()
	screen.present(_long_drop_payload())
	await _frames(4)
	var bounds := Rect2(Vector2.ZERO, screen.size)
	var header: Control = screen.find_child("ResultHeader", true, false)
	var footer: Control = screen.find_child("ResultFooter", true, false)
	var scroll: ScrollContainer = screen.find_child("CurrentRunScroll", true, false)
	var content: Control = screen.find_child("ResultContent", true, false)
	_expect(screen.size == Vector2(1280.0, 720.0), "result: the screen did not take the 1280x720 shell canvas: %s" % str(screen.size), failures)
	_expect(bounds.encloses(header.get_global_rect()), "result: the header left the screen: %s" % str(header.get_global_rect()), failures)
	_expect(bounds.encloses(footer.get_global_rect()), "result: the action footer is not reachable on screen: %s" % str(footer.get_global_rect()), failures)
	_expect(scroll.get_v_scroll_bar().get_theme_stylebox("scroll") is StyleBoxEmpty
		and scroll.get_v_scroll_bar().get_theme_stylebox("grabber") is StyleBoxEmpty,
		"result: outer page scrollbar chrome should be hidden", failures)
	_expect(header.get_global_rect().position.y + header.get_global_rect().size.y <= scroll.get_global_rect().position.y + EDGE_EPSILON,
		"result: the body overlaps the header", failures)
	_expect(scroll.get_global_rect().position.y + scroll.get_global_rect().size.y <= footer.get_global_rect().position.y + EDGE_EPSILON,
		"result: the body overlaps the footer", failures)
	_expect(content.size.x <= screen.size.x + EDGE_EPSILON and scroll.get_h_scroll_bar().max_value <= scroll.size.x + EDGE_EPSILON,
		"result: the body can scroll sideways or is wider than the screen", failures)
	_expect(screen.find_child("ResultLootScroll", true, false) is ScrollContainer,
		"result: loot text needs a bounded scroll area independent of pagination", failures)
	var all_cards := _all_equipment_audits(screen)
	_expect(all_cards.size() == LONG_DROP_COUNT, "result: pagination lost equipment", failures)
	for index in all_cards.size():
		_expect(all_cards[index].contains("%s%d" % [FULL_INSTANCE_ID.substr(0, 40), index]),
			"result: pagination changed authoritative item identity/order at %d" % index, failures)
	_expect(screen.get_equipment_card_count() == 1, "result: paging accumulated cards", failures)

	for label in _visible_labels(screen):
		var font_size := label.get_theme_font_size("font_size")
		_expect(font_size >= FONT_FLOOR, "result: %s is drawn at %dpx, under the %dpx floor" % [label.name, font_size, FONT_FLOOR], failures)
	for control in _visible_controls(screen):
		var rect := control.get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		_expect(rect.position.x >= -EDGE_EPSILON and rect.position.x + rect.size.x <= screen.size.x + EDGE_EPSILON,
			"result: %s reaches past the screen horizontally: %s" % [control.name, str(rect)], failures)
	for selector in ["ResultTitle", "ResultSubtitle", "ResultMetrics", "MetricValue_outcome", "ResultColumns", "ReportPanel", "DropPanel", "RewardSummary", "EquipmentCards", "ResultFooter", "ReturnToBaseButton", "EndingButton"]:
		_expect(screen.find_child(selector, true, false) != null, "result: the stable selector %s is missing" % selector, failures)
	_expect((screen.find_child("EndingButton", true, false) as Button).visible,
		"result: the long-drop payload was a final victory but the ending action stayed hidden", failures)

	await _check_best_shot(screen, failures)
	await _check_road_rewards(screen, failures)
	await _check_first_victory_layout(drops.slice(0, 2), failures)
	await _check_localized_metrics(failures)
	root.remove_child(screen)
	screen.free()
	# The test installs a scripted translation directly; remove it while the
	# script runtime and TranslationServer are still alive.
	Locale.shutdown()
	await _frames(2)
	if failures.is_empty():
		print("PASS  test_result_screen.gd")
		quit(0)
		return
	for failure in failures:
		printerr("- %s" % failure)
	quit(1)


func _check_best_shot(screen: Control, failures: Array[String]) -> void:
	var run := {"shots":40,"hits":57,"generation":6,"peak":4,"previous_peak":2,
		"failed":30,"expired":4,"blocked":2,"lost":3}
	var receipt := {"outcome":"victory","expedition":true,"arrow_run":run,"room_results":[{}]}
	var line := screen.find_child("BestShotLine",true,false) as Label
	for invalid in [{},{"hits":3},{"waves":[1,2],"length":2,"hits":4,"stop":"failed"},
			{"waves":[1,2,"X"],"length":3,"hits":6,"stop":"lost"},
			{"waves":[1,2],"length":2,"hits":3,"stop":"hidden_stop_id"}]:
		receipt.room_results[0].best_shot = invalid
		screen.present(receipt,{},{})
		_expect(not line.is_visible_in_tree() and line.text.is_empty(),"Older or incomplete results invented a best shot",failures)
	receipt.room_results[0].best_shot = {"hits":7,"length":3,"waves":[1,2,4],"stop":"lost"}
	Locale.select("en")
	screen.present(JSON.parse_string(JSON.stringify(receipt)),{},{})
	await _frames(3)
	_expect(line.is_visible_in_tree() and line.text.contains("7 hits") and line.text.contains("1 → 2 → 4")
		and line.tooltip_text.contains("No next target"),"lost the winning chain on reload",failures)
	var plot := screen.find_child("ShotHistory",true,false) as Control
	var toggle := screen.find_child("InspectBestShot",true,false) as Button
	toggle.grab_focus()
	for code in [KEY_ENTER,KEY_HOME,KEY_RIGHT,KEY_END,KEY_LEFT]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = true
		root.push_input(event)
		var release := event.duplicate() as InputEventKey
		release.pressed = false
		root.push_input(release)
		await _frames(2)
		_expect(plot.is_visible_in_tree() and toggle.has_focus(),"graph lost keyboard control",failures)
	var leave := InputEventKey.new()
	leave.keycode = KEY_ESCAPE
	leave.pressed = true
	root.push_input(leave)
	await _frames(2)
	_expect(not plot.is_visible_in_tree() and toggle.has_focus(),"Escape should close only the plot",failures)
	var details := screen.find_child("ReportDetailButton",true,false) as Button
	details.pressed.emit()
	Locale.select("zh_CN")
	await _frames(2)
	var body := screen.find_child("EvidenceBody_observed",true,false) as Label
	_expect(not line.is_visible_in_tree() and not body.text.contains("Best shot") and body.text.contains("7"),
		"the expanded record stayed in English",failures)
	details.pressed.emit()
	_expect(line.is_visible_in_tree() and not line.text.contains("hits") and line.text.contains("1 → 2 → 4"),
		"hidden record survived a language switch",failures)
	Locale.select("en")


func _check_road_rewards(screen: Control, failures: Array[String]) -> void:
	var drops := [
		{"instance_id":"road1","base_item_id":"ashwood_longbow","slot":"main_hand","affixes":[{"family_id":"turn_response","tier":2}]},
		{"instance_id":"road2","base_item_id":"ashwood_longbow","slot":"main_hand","affixes":[{"family_id":"piercing_continuation","tier":3}]},
		{"instance_id":"road3","base_item_id":"turnfeather_gloves","slot":"gloves","rune_id":"breeding_split",
			"source":{"type":"campaign_first_reward","id":"mainline_03_first_elite"}},
	]
	var receipt := {"contract_id":"mainline_03_first_elite","mode":"Manual","expedition":true,"outcome":"victory",
		"rewards":{"equipment_drops":drops,"law_tallies_delta":{"inscribe":0,"rewrite":0,"refine":0}},
		"first_reward_tags":["breeding_split_item"],
		"arrow_run":{"shots":40,"hits":57,"generation":6,"peak":4,"previous_peak":2,"failed":30,"expired":4,"blocked":2,"lost":3}}
	var original := receipt.duplicate(true)
	screen.present(receipt,{},{"inventory":{"equipment":drops}})
	await _frames(4)
	var pair := screen.find_child("Pairing",true,false) as Control
	var page := screen.find_child("EquipmentPageLabel",true,false) as Label
	var tray := screen.find_child("RewardTray",true,false) as Control
	_expect(page.text=="3 / 3" and pair!=null and pair.is_visible_in_tree()
		and screen.get_equipment_card_summaries()[0].contains("Split Shot"),
		"road: the first-clear effect must be visible ahead of repeat gear", failures)
	_expect((screen.find_child("ArrowSummary",true,false) as Label).text.contains("4 arrows"),
		"road: did not distinguish the observed maximum from previous or total hits", failures)
	_open_equipment_detail_text(screen)
	var seal := screen.find_child("RuneSeal",true,false)
	_expect(seal!=null,"road: quest reward lost its Split Shot mark",failures)
	for i in 3:
		(tray.get_child(i) as Button).pressed.emit()
		await _frames(3)
		_expect(page.text=="%d / 3" % (i+1) and screen.get_equipment_card_texts()[0].contains("road%d" % (i+1))
			and tray.get_child(i).has_focus(), "road: item choice misplaced on page %d" % i, failures)
		if i == 1:
			var shown: String = screen.get_equipment_card_summaries()[0]
			_expect(shown.contains("Tier III  Echoing  Chain Chance  +9 percentage points"),
				"road: relate the first word to the actual chance roll on the item: "+shown,failures)
	_expect(receipt==original and screen.get_presented_result()==original,"road: selection changed the receipt",failures)
	var swaps := {
		"road1":{"current":{"R":1.2,"final_parameters":{"p":0.6,"v":600.0}},
			"candidate":{"R":1.4,"final_parameters":{"p":0.7,"v":520.0}}},
		"road2":{"current":{"R":1.2,"final_parameters":{"p":0.6}},
			"candidate":{"R":0.7,"final_parameters":{"p":0.7}}},
	}
	screen.present(receipt,{},{"inventory":{"equipment":drops}},swaps)
	await _frames(3)
	var impact := screen.find_child("RewardChanges",true,false) as Control
	_expect(not impact.visible,"road: a missing preview invented changes",failures)
	screen.focus_equipment("road1")
	await _frames(3)
	_expect(impact.is_visible_in_tree() and impact.accessibility_name.contains("1.2 → 1.4")
		and impact.accessibility_name.contains("600 → 520"),"road: show the gain and the loss together",failures)
	screen.focus_equipment("road2")
	await _frames(3)
	_expect(impact.accessibility_name.contains("Split Shot off"),"road: hidden loss of splitting",failures)
	Locale.select("zh_CN")
	await _frames(3)
	_expect(not impact.accessibility_name.contains("Split") and impact.accessibility_name.contains("1.2 → 0.7"),
		"road: stale preview language or stale item",failures)
	Locale.select("en")
	for profile in [{"inventory":{"equipment":[]}},{"active_build":{"equipped_item_ids":{"main_hand":"road1"}}}]:
		screen.present(receipt,{},profile,swaps)
		screen.focus_equipment("road1")
		_expect(not impact.visible and impact.accessibility_name.is_empty(),
			"road: cannot compare missing or equipped gear",failures)
	_expect(receipt==original,"road: comparing changes edited the original loot",failures)
	screen.present({"expedition":true,"outcome":"defeat","mode":"Manual","failure_reason":"melee_pursuer","casts":0,
		"room_results":[{"layout":"snowbound_road"}]})
	await _frames(3)
	(tray.get_child(0) as Button).pressed.emit()
	_expect(screen.get_equipment_card_summaries().is_empty(),"empty receipt accepted a stale pick",failures)
	var threat := screen.find_child("LastOpponent",true,false) as Label
	_expect(threat.text=="Bone Hunter" and threat.is_visible_in_tree()
		and not tray.is_visible_in_tree() and not (screen.find_child("BestFlight",true,false) as Control).visible,
		"road: defeat missing last hit or showing a previous reward",failures)
	_expect(screen.find_child("LastAttack",true,false)==null,"old receipt invented a move",failures)
	await _check_final_strike(screen,failures)
	await _check_lost_and_kept(screen,drops,failures)
	screen.present({"expedition":true,"outcome":"victory","rewards":{"law_tallies_delta":{"refine":2,"inscribe":1,"rewrite":0}}})
	await _frames(3)
	_expect(screen.find_child("Earned_inscribe",true,false)!=null and screen.find_child("Earned_refine",true,false)!=null
		and screen.find_child("Earned_rewrite",true,false)==null and not threat.visible,
		"road: the forge must show only earned tokens and clear the previous loss",failures)


func _check_lost_and_kept(screen: Control, drops: Array, failures: Array[String]) -> void:
	var taken := {"state":"forfeited_by_defeat","picked_tick":191,"picked_by":"ranger","item":drops[1]}
	var left := {"state":"forfeited_by_defeat","picked_tick":-1,"picked_by":"","item":drops[2]}
	var fall := {"failure_reason":"charging_raider","outcome":"defeat","death_tick":225,
		"finishing_blow":{"source":"charging_raider","attack":"charge","tick":225,"health":2,"damage":12},
		"room_loot_settlement":{"entities":[left,taken,taken.duplicate(true)]}}
	var receipt := {"outcome":"defeat","failure_reason":"charging_raider","expedition":true,
		"rewards":{"equipment_drops":[drops[0]]},"room_results":[{"outcome":"victory"},fall]}
	var copy := receipt.duplicate(true)
	var locale := TranslationServer.get_locale()
	Locale.select("en")
	screen.present(receipt)
	await _frames(3)
	var lost := screen.find_child("LostItem1",true,false) as Label
	var title := screen.find_child("ResultSubtitle",true,false) as Label
	_expect(lost!=null and lost.is_visible_in_tree() and lost.text.contains("Ash Longbow") and
		screen.find_child("LostItem2",true,false)==null and screen.get_equipment_card_summaries().size()==1 and
		title.text.contains("Tusk Rush") and title.text.contains("12 damage"),
		"gear on the ground, repeated entries and lost pickups must stay out of the bag",failures)
	Locale.select("zh_CN")
	await _frames(3)
	lost = screen.find_child("LostItem1",true,false) as Label
	_expect(lost!=null and not lost.text.contains("Longbow") and title.text.contains(Locale.text("Tusk Rush")),
		"loss and last strike must switch languages together",failures)
	_expect(receipt==copy,"the visual report changed the mixed settlement",failures)
	Locale.select(locale)
	screen.present({"outcome":"victory","expedition":true})
	_expect(not screen.find_child("LostGear",true,false).visible,"stale gear loss",failures)


func _check_final_strike(screen: Control, failures: Array[String]) -> void:
	var source := "threshold_colossus"
	var last := {"source":source,"attack":"sweep","tick":123,"health":4.0,"damage":14,"dash":true,"dodge_wait":0}
	var leg := {"failure_reason":source,"outcome":"defeat","death_tick":123,"finishing_blow":last}
	var result := {"expedition":true,"outcome":"defeat","mode":"Manual","casts":4,"failure_reason":source,
		"primary_bottleneck":{"id":"growth_convergent","title":"Growth converged","action":"Find growth-chance affixes"},
		"room_results":[leg]}
	var locale := TranslationServer.get_locale()
	Locale.select("en")
	screen.present(JSON.parse_string(JSON.stringify(result)))
	await _frames(3)
	var attack := screen.find_child("LastAttack",true,false) as Label
	var cause := screen.find_child("EvidenceBody_bottleneck",true,false) as Label
	var idea := screen.find_child("EvidenceBody_next",true,false) as Label
	_expect(attack!=null and attack.text=="Wide Sweep" and cause.text=="Threshold Colossus\nWide Sweep\n4 HP  →  0\nMid-Dash"
		and cause.tooltip_text==cause.text and idea.text.begins_with("Dash covers ground"),
		"the build suggestion hid the finishing move or exposed a legacy diagnosis",failures)
	Locale.select("zh_CN")
	await _frames(3)
	_expect(cause.text.contains(Locale.text("Wide Sweep")) and not cause.text.contains("HP") and not cause.text.contains("Mid-Dash"),
		"last hit retained English after a switch",failures)
	Locale.select("en")
	last.dash = false
	last.dodge_wait = 7
	screen.present(result)
	_expect(cause.text.contains("Dodge in 0.3 s") and not cause.text.contains("Growth") and idea.text.contains("Split Shot"),
		"show unavailable dodge and keep the build suggestion separate",failures)
	for stale in [{"source":"fan_ranged"},{"attack":"unseen_move"},{"damage":2},{"tick":122},{"health":-1}]:
		leg.finishing_blow = last.merged(stale,true)
		screen.present(result)
		_expect(screen.find_child("LastAttack",true,false)==null and cause.text=="Threshold Colossus",
			"unknown or mismatched final strike displayed "+str(stale),failures)
	Locale.select(locale)


func _check_first_victory_layout(drops: Array, failures: Array[String]) -> void:
	var receipt := {
		"outcome": "victory", "contract_id": "mainline_01_first_hunt", "mode": "Manual",
		"rooms_completed": 1, "room_count": 1, "ticks": 17, "elapsed_seconds": 0.57, "casts": 1, "defeated": 1,
		"first_reward_tags": ["hunter_mark_skill", "equipment_compare_unlock", "breeding_split_item"],
		"rewards": {"equipment_drops": drops, "equipment_drop_count": 2},
	}
	var profile := {"inventory": {"equipment": drops}, "active_build": {"equipped_item_ids": {}}}
	for logical_size in [Vector2i(1280, 720), Vector2i(1600, 900)]:
		var host := SubViewport.new()
		host.size = logical_size
		root.add_child(host)
		var screen = ResultScreenScript.new()
		host.add_child(screen)
		screen.present(receipt, {}, profile)
		await _frames(4)
		var report_scroll := screen.find_child("CurrentRunScroll", true, false) as ScrollContainer
		for key in ["outcome", "elapsed", "kills", "casts"]:
			var tile := screen.find_child("MetricTile_" + key, true, false) as Control
			var value := screen.find_child("MetricValue_" + key, true, false) as Label
			_expect(tile != null and tile.is_visible_in_tree() and report_scroll.get_global_rect().encloses(tile.get_global_rect())
				and value.get_visible_line_count() == value.get_line_count(),
				"result: %s is clipped in the initial report at %s: %s / %s, lines %d / %d" % [key, logical_size, tile.get_global_rect(), report_scroll.get_global_rect(), value.get_visible_line_count(), value.get_line_count()], failures)
		var loot := screen.find_child("ResultLootScroll", true, false) as ScrollContainer
		var pager := screen.find_child("EquipmentPagination", true, false) as Control
		var footer := screen.find_child("ResultFooter", true, false) as Control
		var panel := screen.find_child("DropPanel", true, false) as Control
		var summary := screen.find_child("RewardSummary", true, false) as Label
		var reward_detail_button := screen.find_child("RewardDetailButton", true, false) as Button
		var reward_detail_text := screen.find_child("RewardDetailText", true, false) as Label
		var footer_rect := footer.get_global_rect()
		var pager_rect := pager.get_global_rect()
		_expect((screen.find_child("ResultMetrics", true, false) as GridContainer).columns == 3,
			"result: settlement metrics must retain three columns", failures)
		_expect(summary.get_line_count() <= 2 and summary.text.contains("Gear received  2"),
			"result: first-clear summary remained a reading wall at %s" % logical_size, failures)
		_expect(reward_detail_button != null and reward_detail_text != null and not reward_detail_text.visible
			and reward_detail_button.text == "Reward Details",
			"result: full reward copy lacked a clear collapsed entry at %s" % logical_size, failures)
		_expect(pager.is_visible_in_tree() and not loot.is_ancestor_of(pager)
			and panel.get_global_rect().encloses(pager_rect)
			and Rect2(Vector2.ZERO, Vector2(logical_size)).encloses(pager_rect),
			"result: first-clear pagination is not pinned inside the left panel at %s" % logical_size, failures)
		_expect(loot.get_global_rect().end.y <= pager_rect.position.y + EDGE_EPSILON
			and pager_rect.end.y <= footer_rect.position.y - EDGE_EPSILON,
			"result: first-clear text/pagination overlaps the actions at %s" % logical_size, failures)
		for page in 2:
			for label_name in ["RewardSummary", "EquipmentCardText", "EquipmentCardName"]:
				var label := screen.find_child(label_name, true, false) as Label
				if label == null:
					_expect(false, "result: missing first-clear item label " + label_name, failures)
					continue
				loot.ensure_control_visible(label)
				await _frames(2)
				_expect(label.get_visible_line_count() == label.get_line_count()
					and label.get_theme_font_size("font_size") >= FONT_FLOOR
					and loot.get_global_rect().encloses(label.get_global_rect()),
					"result: item/summary text is clipped or unreachable at %s: %s" % [logical_size, label_name], failures)
			_expect(pager.get_global_rect() == pager_rect and footer.get_global_rect() == footer_rect,
				"result: scrolling moved the page/footer actions at %s" % logical_size, failures)
			var audit: Array[String] = screen.get_equipment_card_texts()
			_expect(audit.size() == 1 and audit[0].contains(String(drops[page].instance_id)),
				"result: pinned pagination did not reach the correct reward at %s" % logical_size, failures)
			if page == 0:
				(screen.find_child("EquipmentNextPage", true, false) as Button).pressed.emit()
				await _frames(3)
		if reward_detail_button != null:
			reward_detail_button.pressed.emit()
			await _frames(4)
		_expect(reward_detail_text != null and reward_detail_text.visible
			and reward_detail_text.text.contains("First-Clear Rewards")
			and reward_detail_text.get_theme_font_size("font_size") >= FONT_FLOOR,
			"result: reward detail entry did not reveal authoritative copy at %s" % logical_size, failures)
		if reward_detail_button != null and reward_detail_text != null:
			_expect(loot.get_global_rect().encloses(reward_detail_text.get_global_rect()),
				"result: opening reward details did not reveal the expanded copy at %s" % logical_size, failures)
		screen.present(receipt, {}, profile)
		screen.focus_equipment(String(drops[1].instance_id))
		await _frames(3)
		var focused_review := screen.find_child("ReviewDrop_*", true, false) as Button
		_expect(focused_review != null and host.gui_get_focus_owner() == focused_review
			and screen.get_equipment_card_texts()[0].contains(String(drops[1].instance_id))
			and screen.get_presented_result() == receipt,
			"result: returning from item review did not restore that item's page", failures)
		# Missing profile data must not be guessed from the historical receipt.
		screen.present(receipt)
		_expect(screen.get_equipment_card_summaries()[0].contains("Check Loadout")
			and not screen.get_equipment_card_summaries()[0].contains("current build unchanged"),
			"result: unavailable current state was fabricated from reward facts", failures)
		screen.present(receipt, {}, {"inventory": {"equipment": []}, "active_build": {"equipped_item_ids": {}}})
		var missing := screen.find_children("ReviewDrop_*", "Button", true, false)[0] as Button
		_expect(missing.disabled and missing.text == "No Longer in Bag"
			and screen.get_equipment_card_summaries()[0].contains("Original drop")
			and screen.get_presented_result() == receipt,
			"result: no-longer-owned reward lost its receipt or exposed an invalid action", failures)
		root.remove_child(host)
		host.free()


func _check_localized_metrics(failures: Array[String]) -> void:
	var previous_locale := Locale.current()
	for language in ["en", "zh_CN"]:
		Locale.select(language)
		for logical_size in [Vector2i(1280, 720), Vector2i(1600, 900)]:
			var host := SubViewport.new()
			host.size = logical_size
			root.add_child(host)
			var screen = ResultScreenScript.new()
			host.add_child(screen)
			screen.present({
				"outcome": "victory", "contract_id": "mainline_01_first_hunt", "mode": "Manual",
				"elapsed_seconds": 12.34, "defeated": 12, "casts": 24, "rooms_completed": 2, "room_count": 2,
				"first_reward_tags": ["hunter_mark_skill", "breeding_split_item"],
				"character_growth": {"experience_delta": 80, "level_before": 2, "level_after": 3, "talent_points_delta": 1},
				"rewards": {"equipment_drops": [
					{"instance_id": "localized_quiver", "base_item_id": "lineage_quiver", "slot": "off_hand", "affixes": []},
				]},
			})
			await _frames(4)
			var scroll := screen.find_child("CurrentRunScroll", true, false) as ScrollContainer
			for key in ["outcome", "elapsed", "kills", "casts"]:
				var tile := screen.find_child("MetricTile_" + key, true, false) as Control
				var value := screen.find_child("MetricValue_" + key, true, false) as Label
				var caption := tile.get_child(0).get_child(0) as Label
				_expect(tile.is_visible_in_tree() and scroll.get_global_rect().encloses(tile.get_global_rect())
					and tile.get_global_rect().encloses(value.get_global_rect())
					and tile.get_global_rect().encloses(caption.get_global_rect())
					and caption.get_visible_line_count() == caption.get_line_count()
					and value.get_visible_line_count() == value.get_line_count(),
					"result: %s clipped at %s in %s" % [key, logical_size, language], failures)
			var report_button := screen.find_child("ReportDetailButton", true, false) as Button
			report_button.grab_focus()
			report_button.pressed.emit()
			await _frames(4)
			var evidence := screen.find_child("ReportEvidenceCards", true, false) as GridContainer
			_expect(evidence.visible and host.gui_get_focus_owner() == report_button,
				"result: expanded localized report lost focus", failures)
			for key in ["observed", "unverified", "bottleneck", "next"]:
				var card := screen.find_child("EvidenceCard_" + key, true, false) as Control
				var body := screen.find_child("EvidenceBody_" + key, true, false) as Label
				_expect(card.is_visible_in_tree() and body.get_global_rect().position.x >= scroll.get_global_rect().position.x
					and body.get_global_rect().end.x <= scroll.get_global_rect().end.x,
					"result: %s report text overflows horizontally at %s in %s" % [key, logical_size, language], failures)
			report_button.pressed.emit()
			var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/localization/zh_CN.json"))
			var composed_copy := {
				"ResultSubtitle": ["Main 01 · First Hunt", catalog["Main 01 · First Hunt"]],
				"CharacterGrowthSummary": ["Talent Points +1", (String(catalog["   Talent Points +%d"]) % 1).strip_edges()],
				"RewardSummary": ["Gear received  1 · First-clear rewards  2", (String(catalog["Gear received  %d"]) % 1) + " · " + (String(catalog["First-clear rewards  %d"]) % 2)],
			}
			for locale in ["en", "zh_CN"]:
				Locale.select(locale)
				await _frames(2)
				for selector: String in composed_copy:
					var label := screen.find_child(selector, true, false) as Label
					var expected := String(composed_copy[selector][0 if locale == "en" else 1])
					_expect(label.text.contains(expected),
						"result: %s did not update fully for %s: %s" % [selector, locale, label.text], failures)
			Locale.select(language)
			root.remove_child(host)
			host.free()
	Locale.select(previous_locale)


func _all_equipment_audits(screen: Control) -> Array[String]:
	var all: Array[String] = []
	var previous := screen.find_child("EquipmentPreviousPage", true, false) as Button
	var next := screen.find_child("EquipmentNextPage", true, false) as Button
	for _page in 128:
		if previous == null or previous.disabled:
			break
		previous.pressed.emit()
	for _page in 128:
		all.append_array(screen.get_equipment_card_texts())
		if next == null or next.disabled:
			break
		next.pressed.emit()
	for _page in 128:
		if previous == null or previous.disabled:
			break
		previous.pressed.emit()
	return all


func _open_equipment_detail_text(screen: Control) -> String:
	var button := screen.find_child("EquipmentDetailButton", true, false) as Button
	if button == null:
		return ""
	button.pressed.emit()
	var body := screen.find_child("EquipmentDetailBody", true, false) as Label
	var text := body.text if body != null and body.is_visible_in_tree() else ""
	var panel := screen.find_child("EquipmentDetailPanel",true,false)
	if panel:
		for label: Label in panel.find_children("*","Label",true,false):
			if label!=body and label.is_visible_in_tree():
				text += "\n"+label.text
	(screen.find_child("EquipmentDetailClose", true, false) as Button).pressed.emit()
	return text


func _expect(condition: bool, message: String, failures: Array[String]) -> void: Assert.expect(condition, message, failures)


func _frames(count: int) -> void:
	for _index in count:
		await process_frame


## One real settlement payload with more drops than fit on the 720px canvas.
func _long_drop_payload() -> Dictionary:
	var drops: Array = []
	for index in LONG_DROP_COUNT:
		drops.append({
			"instance_id": "%s%d" % [FULL_INSTANCE_ID.substr(0, 40), index],
			"base_item_id": "ashwood_longbow" if index == 0 else "turnfeather_gloves",
			"slot": "main_hand" if index == 0 else "gloves",
			"affixes": [{"family_id": "damage", "tier": 1}],
		})
	return {
		"outcome": "final_victory",
		"contract_id": "auto_certification",
		"mode": "Auto",
		"rooms_completed": 1,
		"room_count": 1,
		"ticks": 14,
		"elapsed_seconds": 0.47,
		"casts": 4,
		"defeated": 1,
		"rewards": {"equipment_drops": drops, "equipment_drop_count": LONG_DROP_COUNT},
	}


func _proxy_drop_payload() -> Dictionary:
	return {
		"outcome": "victory",
		"proxy_component_drops": [
			{"id": "marking_prism", "name": "Mark Prism", "slot": "perception", "rarity": "white", "type": "proxy_core", "protocol": "Distinguish marked targets, elites, and bosses; retain 2 candidates", "source_contract": "branch_marking"},
			{"id": "distance_keeping_gait", "name": "Range-Keeping Legs", "slot": "movement", "rarity": "white", "type": "proxy_core", "protocol": "Continuously maintain the player's near, medium, or far range band; bands follow Piercing Arrow's actual range and avoid oscillation at their edges", "source_contract": "branch_distance"},
		],
		"rewards": {
			"equipment_drops": [{"instance_id": "equipment_alone", "base_item_id": "ashwood_longbow", "slot": "main_hand", "affixes": []}],
			"equipment_drop_count": 1,
		},
	}


func _find_all(node: Node, node_name: String) -> Array[Node]:
	var found: Array[Node] = []
	for child in node.get_children():
		if child.name == node_name:
			found.append(child)
		found.append_array(_find_all(child, node_name))
	return found


## Every TextureRect under a node, which is how this test counts how many published
## cells one card really draws and how large each of them is.
func _texture_rects(node: Node) -> Array[TextureRect]:
	var found: Array[TextureRect] = []
	for child in node.get_children():
		if child is TextureRect:
			found.append(child)
		found.append_array(_texture_rects(child))
	return found


func _visible_labels(node: Node) -> Array[Label]:
	var found: Array[Label] = []
	for child in node.get_children():
		if child is Label and (child as Control).visible and not (child as Label).text.strip_edges().is_empty():
			found.append(child)
		found.append_array(_visible_labels(child))
	return found


func _visible_controls(node: Node) -> Array[Control]:
	var found: Array[Control] = []
	for child in node.get_children():
		if child is Control and (child as Control).visible:
			found.append(child)
		found.append_array(_visible_controls(child))
	return found
