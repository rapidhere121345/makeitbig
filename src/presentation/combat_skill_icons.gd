extends RefCounted
## One set of skill identities for the Loadout, Contract Board and side-view
## HUD. Each display size has its own pixel grid and matching inset.
const PACK := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const SHEETS := {
	32:preload(PACK+"/quiver_32.png"),
	58:preload(PACK+"/quiver_58.png"),
	64:preload(PACK+"/quiver_64.png"),
	96:preload(PACK+"/quiver_96.png"),
}
const SLOT_ICON_IDS := {
	"piercing_arrow": "action.piercing_arrow",
	"hunter_mark": "action.hunter_mark",
	"dash": "action.dash",
	"basic_dodge": "action.basic_dodge",
}
const ORDER := ["piercing_arrow","hunter_mark","dash","basic_dodge","volley","frost"]

static var _cache: Dictionary[String, AtlasTexture] = {}
var pending_reason := ""
var _ready := false


func is_ready() -> bool:
	return _ready


func load_icons() -> bool:
	_ready = false
	pending_reason = ""
	for n: int in SHEETS:
		var sheet: Texture2D = SHEETS[n]
		if sheet==null or sheet.get_size()!=Vector2(3*n,2*n):
			pending_reason = "Missing or invalid %d px skill artwork" % n
			return false
	_ready = true
	return true


func icon(slot_id: String, pixels := 32) -> Texture2D:
	return emblem(slot_id,pixels) if _ready else null


static func emblem(slot_id: String, pixels := 58) -> AtlasTexture:
	var i := ORDER.find(slot_id)
	if i<0 or not SHEETS.has(pixels):
		return null
	var key := "%s/%d" % [slot_id,pixels]
	if not _cache.has(key):
		var tile := AtlasTexture.new()
		tile.atlas = SHEETS[pixels]
		tile.region = Rect2(Vector2(i%3,i/3)*pixels,Vector2.ONE*pixels)
		tile.filter_clip = true
		_cache[key] = tile
	return _cache[key]
