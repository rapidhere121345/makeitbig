extends RefCounted
## Every image uses the same key as the active kit, including the two
## sequence comparisons and the ward drawn in combat.
const DIR := preload("art_sets.gd").NORTHSTAR_V01
const FACE := [preload(DIR+"/bindings.png"),preload(DIR+"/returns.png")]
const CELL := 48
const KEYS := [
	"steel","feather","glass","fork","ink","script","prism","release","echo",
	"fold","open","crown","height","order","surge","guard","spring","twin",
]
static var _tiles := {}


static func emblem(id: String) -> Texture2D:
	if _tiles.has(id):
		return _tiles[id]
	var n := KEYS.find(id)
	if n<0:
		return null
	var tex := AtlasTexture.new()
	tex.atlas = FACE[n/9]
	tex.region = Rect2(CELL*(n%3),CELL*(n/3%3),CELL,CELL)
	tex.filter_clip = true
	_tiles[id] = tex
	return tex


static func image(id: String, width := CELL) -> TextureRect:
	var frame := TextureRect.new()
	frame.texture = emblem(id)
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.custom_minimum_size = Vector2(width,width)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return frame
