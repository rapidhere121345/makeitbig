extends RefCounted
## The three pieces shown on the reward table, also used at the anvil.
const SOURCE := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/currency.png")
const ORDER := ["inscribe","rewrite","refine"]
static var _clips := {}


static func icon(operation: String) -> AtlasTexture:
	if _clips.has(operation):
		return _clips[operation]
	var index := ORDER.find(operation)
	if index<0:
		return null
	var icon_region := AtlasTexture.new()
	icon_region.atlas = SOURCE
	icon_region.region = Rect2(64*index,0,64,64)
	icon_region.filter_clip = true
	_clips[operation] = icon_region
	return icon_region
