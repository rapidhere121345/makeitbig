extends RefCounted
## The images follow the original narrative milestones. Optional records can
## be missing, so indexes in a player's journal do not identify scenes.

const ArtSets := preload("res://src/presentation/art/art_sets.gd")
const SHELF := ArtSets.NORTHSTAR_V01 + "/chronicle/"
const CHAPTER := [
	"stool", "cart", "salvage", "ledger", "board", "forge",
	"supper", "threshold", "cores", "delivery",
]
const OBSERVATIONS := {
	"town_p00_door_position": "stool",
	"town_p01_outer_road_open": "cart",
	"town_p02_return_shelf": "salvage",
	"town_p03_record_desk": "ledger",
	"town_p04_route_board": "board",
	"town_p05_salvage_corner": "forge",
	"town_p06_warm_meal": "supper",
	"town_p07_recovery_road": "threshold",
	"town_p08_proxy_bay": "cores",
	"town_p09_direct_delivery": "delivery",
}


const PAGES := {
	"journal_p00_place_by_the_door": ["stool", "tag", "bow"],
	"talk_p00_mira_door": ["stool", "joint", "watch", "threshold"],
	"talk_p00_leia_stool": ["stool", "needle", "needle"],
	"journal_p01_outer_road": ["cart", "tracks"],
	"talk_p01_taren_route": ["cart", "tracks", "bow"],
	"journal_p02_unexpected_find": ["satchel", "twins"],
	"talk_p02_oren_unlisted": ["satchel", "twins"],
	"journal_p03_more_then_no_more": ["ledger", "first_trial"],
	"talk_p03_iven_where_stopped": ["first_trial", "twins", "bullseye"],
	"journal_p04_knowing_where_to_look": ["manifest", "tag", "watch"],
	"talk_p04_taren_source": ["bow", "twins", "board"],
	"talk_p04_mira_watch": ["mittens", "satchel"],
	"talk_p04_leia_cold_meal": ["watch", "needle"],
	"journal_p05_what_to_keep": ["chalk", "needle", "joint"],
	"talk_p05_oren_keep": ["chalk", "twins", "forge"],
	"talk_p05_mira_dry_gloves": ["mittens", "supper"],
	"talk_p05_leia_handoff": ["needle", "joint"],
	"talk_p05_oren_local_part": ["tongs", "joint"],
	"journal_p06_first_real_difference": ["branches", "scrap", "supper"],
	"talk_p06_iven_last_piece": ["branches", "twins", "ledger"],
	"talk_p06_mira_meal": ["ledger", "supper"],
	"talk_p06_iven_blank": ["scrap", "ledger"],
	"journal_p07_threshold_colossus": ["shackle", "cores", "stool"],
	"talk_p07_taren_door": ["shackle", "cart", "roster"],
	"talk_p07_mira_route": ["tracks", "joint", "supper"],
	"talk_p07_oren_leave_closed": ["tongs", "joint"],
	"talk_p07_leia_stool_wait": ["shackle", "stool", "mittens"],
	"journal_p08_let_it_follow_the_plan": ["delivery", "knee", "needle"],
	"talk_p08_iven_which_step": ["cores", "knee"],
	"talk_p08_leia_compare": ["needle", "watch"],
	"talk_p08_oren_proxy_mount": ["knee", "delivery"],
	"talk_p08_taren_short_route": ["bullseye", "delivery"],
	"journal_p09_open_again": ["boots", "warmth", "tongs", "supper_table"],
	"talk_p09_mira_steady": ["holding", "joint", "supper_table"],
	"talk_p09_leia_stool_nearer": ["warmth", "supper", "supper_table"],
	"talk_p09_iven_small_record": ["ledger", "manifest", "supper_table"],
	"talk_p09_taren_direct_note": ["roster", "boots"],
	"talk_p09_oren_temporary": ["tongs", "ribbon"],
}
const TRIAL := {"convergent": "fades", "critical": "holds", "exponential": "branches"}


const LIGHTS := {
	"stool": Vector2(73,72), "warmth": Vector2(73,72), "cart": Vector2(177,52),
	"salvage": Vector2(212,52), "ledger": Vector2(212,52), "scrap": Vector2(212,52),
	"board": Vector2(175,58), "supper": Vector2(47,56), "delivery": Vector2(75,43),
	"needle": Vector2(195,66), "holding": Vector2(195,66), "watch": Vector2(45,71),
	"joint": Vector2(196,37), "tongs": Vector2(197,57), "satchel": Vector2(202,52),
	"twins": Vector2(56,77), "knee": Vector2(202,52), "chalk": Vector2(47,41),
	"mittens": Vector2(191,65), "ribbon": Vector2(191,65), "forge": Vector2(83,69),
	"boots": Vector2(220,67), "tracks": Vector2(196,51), "manifest": Vector2(42,64),
	"bullseye": Vector2(194,66), "roster": Vector2(197,64), "supper_table": Vector2(133,39),
}
const OUTDOORS := ["tracks", "threshold", "spire", "tag", "cart", "board", "bullseye"]
const STEAM := {"supper": Vector2(111,53), "supper_table": Vector2(164,89)}


static func _window(key: String) -> Vector4:
	match key:
		"warmth", "stool": return Vector4(4,9,46,55)
		"salvage", "ledger", "scrap": return Vector4(21,0,80,53)
		"needle", "holding", "watch", "joint", "tongs": return Vector4(6,11,53,65)
		"supper": return Vector4(138,0,242,47)
		"delivery": return Vector4(8,0,58,47)
		"satchel", "twins", "knee": return Vector4(4,12,56,63)
		"mittens", "ribbon": return Vector4(3,14,46,61)
		"manifest": return Vector4(168,12,240,62)
		"fades", "holds", "branches": return Vector4(4,5,48,40)
		"roster": return Vector4(2,25,50,68)
		"supper_table": return Vector4(37,6,98,57)
	return Vector4.ZERO


static func illuminate(plate: TextureRect) -> void:
	if plate.texture == null or not plate.texture.resource_path.begins_with(SHELF):
		return
	var key := plate.texture.resource_path.get_file().get_basename()
	var graph := key in TRIAL.values()
	var has_core := key in ["cores", "knee", "delivery"]
	if not (key in LIGHTS or key in OUTDOORS or has_core or graph): return
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://src/presentation/art/chronicle_light.gdshader")
	surface.set_shader_parameter("lamp", LIGHTS.get(key, Vector2(18,74) if graph else Vector2.ZERO))
	surface.set_shader_parameter("window_bounds", _window(key))
	surface.set_shader_parameter("steam", STEAM.get(key, Vector2.ZERO))
	surface.set_shader_parameter("hearth", key in ["mittens", "ribbon", "forge"])
	surface.set_shader_parameter("plot", graph)
	surface.set_shader_parameter("core", has_core)
	surface.set_shader_parameter("outdoors", key in OUTDOORS)
	plate.material = surface


static func page(entry: Dictionary, index: int, first_growth: String = "") -> Texture2D:
	var id := String(entry.get("id", ""))
	var sequence: Array = PAGES.get(id, [])
	if index < 0 or index >= sequence.size():
		return journal(entry)
	var key: String = sequence[index]
	# First impressions stay with the original trial even after changing gear.
	if key == "first_trial":
		key = TRIAL.get(first_growth, "bullseye")
	elif id == "talk_p03_iven_where_stopped" and first_growth == "exponential":
		key = "bullseye" if index == 1 else "tracks"
	return scene(key)


static func journal(entry: Dictionary) -> Texture2D:
	var stage := int(entry.get("stage", -1))
	return scene(CHAPTER[stage] if stage >= 0 and stage < CHAPTER.size() else "ledger")


static func observation(change: Dictionary) -> Texture2D:
	return scene(OBSERVATIONS.get(change.get("id", ""), "stool"))


static func scene(key: String) -> Texture2D:
	var path := SHELF + key + ".png"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return preload("res://src/presentation/shell_theme.gd").illustration_texture("settlement_table")
