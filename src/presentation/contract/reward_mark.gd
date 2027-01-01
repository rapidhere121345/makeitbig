extends Control
## The same crests seen on the road, in the loadout and on settlement.
## A loose pickup and a reward for winning have different sources.
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Stats := preload("res://src/presentation/art/stat_icons.gd")
const Coins := preload("res://src/presentation/art/law_tokens.gd")
const Skills := preload("res://src/presentation/combat_skill_icons.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Cores := preload("res://src/presentation/art/core_icons.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const FAMILIES := {
	"piercing_continuation":"p", "seeking_distance":"d",
	"projectile_lifetime":"T", "carrier_power":"damage", "maximum_health":"max_health",
}
const KNOWN := {
	"equipment_compare_unlock":"inspect", "law_forge_unlock":"forge",
	"early_campaign_complete":"gate","proxy_core_fixed":"proxy","equipment_general":"cache",
	"main_hand":"loadout", "converted":"light","ranks":"star",
}
const NAMES := {
	"breeding_split_item":"Split Shot gloves", "pack_hunt_mark_item":"Shared Prey ring",
	"early_campaign_complete":"Stonechannel hunts","fixed_four_white_proxy_cores":"Four starter cores",
	"equipment_compare_unlock":"Gear comparison", "proxy_core_fixed":"Auto combat",
}
const INK := Color("071322")
const JADE := Color("76dace")
const GOLD := Color("edc078")
var _key := ""
var _tint := GOLD


func _init() -> void:
	custom_minimum_size = Vector2(58,58)
	size_flags_vertical = SIZE_SHRINK_CENTER
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func show_mark(key: String, earned: bool) -> void:
	_key = key
	_tint = GOLD if earned else JADE
	visible = not key.is_empty()
	queue_redraw()


static func _icon(key: String) -> Texture2D:
	match key:
		"hunter_mark_skill": return Skills.emblem("hunter_mark")
		"dash_skill": return Skills.emblem("dash")
		"breeding_split_item": return Gear.icon("turnfeather_gloves")
		"pack_hunt_mark_item": return Gear.icon("hawk_eye_ring")
		"piercing_probability": return Stats.icon("p")
	if key in FAMILIES:
		return Stats.icon(FAMILIES[key])
	return Enamel.get_icon(KNOWN.get(key,"cache"))


func _draw() -> void:
	var c := Vector2(29,29)
	if _key in ["hunter_mark_skill","dash_skill"]:
		draw_texture_rect(_icon(_key),Rect2(0,0,58,58),false)
		return
	Gleam.glow(self,c,78,Color(INK,.98))
	Gleam.glow(self,c,66,Color(_tint,.21))
	var rim := PackedVector2Array([Vector2(0,11), Vector2(11,0),Vector2(46,0),Vector2(57,11),
		Vector2(57,46),Vector2(46,57),Vector2(11,57),Vector2(0,46),Vector2(0,11)])
	draw_polyline(rim,Color(_tint,.42),1)
	for direction in [-1,1]:
		var p := c+Vector2(0,28*direction)
		draw_line(p-Vector2(10,0),p+Vector2(10,0),_tint,2)
		draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),_tint)
	if _key=="inscribe_tally":
		for i in 3:
			var anchor := Vector2(16+i*13,28 if i==1 else 35)
			draw_texture_rect(Coins.icon(Coins.ORDER[i]),Rect2(anchor-Vector2(14,14),Vector2(28,28)),false)
	elif _key=="fixed_four_white_proxy_cores":
		for i in 4:
			var place := Vector2(4+24*(i%2),4+24*(i/2))
			draw_texture_rect(Cores.emblem(Cores.ORDER[i]),Rect2(place,Vector2(26,26)),false)
	else:
		var stamp := _icon(_key)
		var w := 48 if _key in FAMILIES or _key=="piercing_probability" or _key.ends_with("_item") else 40
		draw_texture_rect(stamp,Rect2(c-Vector2(w,w)*.5,Vector2(w,w)),false)
