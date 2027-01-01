extends RefCounted
## Shared between first-clear rewards, later finds and the Proxy Bay.
const PACK := preload("art_sets.gd").NORTHSTAR_V01
const SHEET := preload(PACK+"/cores.png")
const CHASSIS := preload(PACK+"/automaton.png")
const ORDER := ["near_enemy_horizon","direct_gait","single_key_execution","short_trace_memory",
	"marking_prism","distance_keeping_gait"]
static var _icons: Dictionary[String, AtlasTexture] = {}


static func emblem(id: String) -> Texture2D:
	var i := ORDER.find(id)
	if i < 0:
		return null
	if not _icons.has(id):
		var cell := AtlasTexture.new()
		cell.atlas = SHEET
		cell.region = Rect2((i%3)*64,(i/3)*64,64,64)
		cell.filter_clip = true
		_icons[id] = cell
	return _icons[id]
