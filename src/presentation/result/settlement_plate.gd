extends TextureRect
## Revisit the last ground on a defeat. Only a known finishing enemy is
## drawn, so a burning road can never accidentally credit a nearby mage.

const Art := preload("res://src/presentation/art/art_sets.gd")
const Dispatch := preload("res://src/presentation/contract/dispatch_art.gd")
const Crests := preload("res://src/presentation/art/road_crests.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const ResultText := preload("res://src/presentation/result/result_text.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const LastHit := preload("res://src/presentation/result/last_hit.gd")
const Status := preload("res://src/presentation/player_facing_status.gd")
const CORES := preload(Art.NORTHSTAR_V01+"/reliquary.png")
const LEDGER := preload(Art.NORTHSTAR_V01+"/chronicle/ledger.png")
const TABLE := preload(Art.NORTHSTAR_V01+"/chronicle/supper.png")

var _opponent := ""
var _landscape := ""
var _defeat := false
var _name := Label.new()


func _init() -> void:
	name = "Aftermath"
	texture_filter = TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_name.name = "LastOpponent"
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.mouse_filter = MOUSE_FILTER_IGNORE
	_name.add_theme_color_override("font_color",Color("fff0d9"))
	_name.add_theme_font_size_override("font_size",22)
	_name.add_theme_constant_override("outline_size",5)
	_name.add_theme_color_override("font_outline_color",Color("080e20"))
	add_child(_name)
	_name.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_name.offset_bottom = -16
	var frame := Frame.new(Frame.Kind.FRAME)
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_fit)


func present(result: Dictionary) -> void:
	var rewards: Dictionary = result.get("rewards",{}) if result.get("rewards") is Dictionary else {}
	_opponent = ""
	_name.hide()
	_defeat = result.get("outcome") in ["defeat","error","abandoned"]
	if _defeat:
		var last: Array = result.room_results if result.get("room_results") is Array else []
		var room: Dictionary = last.back() if not last.is_empty() and last.back() is Dictionary else {}
		_landscape = String(room.get("layout",""))
		var source := String(result.get("failure_reason",""))
		var cause := LastHit.opponent(source,LastHit.record(result))
		if cause != Status.UNKNOWN_FAILURE_SOURCE:
			_name.text = cause
			_name.show()
			var kind := source.get_slice("/",2) if source.begins_with("enemy/") else source
			if kind in Status.ENEMY_FAILURE_SOURCE_LABELS:
				_opponent = kind
			elif source=="threshold_colossus" or source.begins_with("boss/"):
				_opponent = "threshold_colossus"
		texture = null if _landscape in Dispatch.LANDMARKS else LEDGER
	elif result.get("outcome") == "final_victory":
		texture = TABLE
	elif ResultText.is_first_proxy_unlock(result,rewards):
		texture = CORES
	elif not ResultText.proxy_component_entries(result).is_empty():
		texture = LEDGER
	else:
		texture = Shell.reward_art()
	self_modulate = Color.WHITE if _defeat else Color("dfdbe3")
	_name.anchor_right = 0.505 if _opponent=="threshold_colossus" else 0.63
	_name.offset_left = 51 if _opponent in Crests.PLACES else 21
	_fit()


func _fit() -> void:
	visible = size.y>=72
	if _defeat and visible and _landscape in Dispatch.LANDMARKS:
		Dispatch.frame(self,Dispatch.horizon(_landscape),Dispatch.LANDMARKS.get(_landscape,Vector2(430,116)))
	queue_redraw()


func _draw() -> void:
	if not _defeat or not visible:
		return
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]),
		PackedColorArray([Color("121a3944"),Color("23142a3c"),Color("09102970"),Color("091222ed")]))
	if _opponent.is_empty():
		return
	Crests.draw(self,_opponent,Vector2(33,size.y-29))
	var giant := _opponent=="threshold_colossus"
	var h := minf(285 if giant else 202,roundf(size.y*(1.07 if giant else 0.88)))
	h = minf(h, floorf(size.x * (0.44 if giant else 0.42)))
	var feet := Vector2(roundf(size.x*(0.78 if giant else 0.745)),size.y+roundf(h*0.11))
	Actors.draw(self,_opponent,feet,h,-1,"idle",0.24)
