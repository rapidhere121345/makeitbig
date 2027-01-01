extends RefCounted
## Each emblem has a permanent cell, independent of unlock order and locale.
const SET := preload("art_sets.gd").NORTHSTAR_V01
const GIFTS := preload(SET+"/gifts.png")
const GROVE := preload(SET+"/wildwood.png")
const TOTEMS := preload(SET+"/wildlings.png")
const SKIES := preload("wildwood.gdshader")
const LEAF := "unspent"
const ORDER := [
	"ranger_steady_string","ranger_long_breath","ranger_keen_eye","ranger_light_step",
	"ranger_recovery_pose","ranger_close_turn","ranger_continuation_calibration","ranger_defocused_tracking",
	"ranger_wind_slice_stance","ranger_lineage_sense","ranger_last_generation_loading","ranger_three_skill_rhythm",
	"ranger_wind_walker","ranger_critical_hunter","ranger_near_far_hunting",LEAF
]
static var _icons: Dictionary[String, AtlasTexture] = {}
static var _cards: Dictionary[int, AtlasTexture] = {}


static func emblem(id: String, fallback: Texture2D=null) -> Texture2D:
	var index := ORDER.find(id)
	if index < 0:
		return fallback
	if id not in _icons:
		var icon := AtlasTexture.new()
		icon.atlas = GIFTS
		icon.region = Rect2((index%4)*64,(index/4)*64,64,64)
		icon.filter_clip = true
		_icons[id] = icon
	return _icons[id]


static func illustration(tier: int) -> Texture2D:
	if tier not in _cards:
		var plate := AtlasTexture.new()
		plate.atlas = TOTEMS
		plate.region = Rect2(0,136*(clampi(tier,1,3)-1),408,136)
		plate.filter_clip = true
		_cards[tier] = plate
	return _cards[tier]


static func forest() -> TextureRect:
	var view := TextureRect.new()
	view.name = "NorthernLights"
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.texture = GROVE
	var shader := ShaderMaterial.new()
	shader.shader = SKIES
	view.material = shader
	return view
