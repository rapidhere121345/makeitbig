extends Control
## Only one short line below the life bar. Shrine power has priority until
## its last pack ends. The arrow tally continues to accrue underneath.
const Callouts := preload("res://src/presentation/side_combat/callouts.gd")
const Count := preload("res://src/presentation/count_text.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const JADE := Color("87f9e1")
const HONEY := Color("ffd683")
const INK := Color("0a1120")
var _waves := -1
var _peak := -1
var _label: Label


func mount(label: Label) -> void:
	name = "RoadBoon"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = label.position
	size = Vector2(24,25)
	_label = label
	label.get_parent().add_child(self)
	hide()


func present(snapshot: Dictionary) -> String:
	var waves := int(snapshot.get("might_waves",0))
	var peak := int(snapshot.get("peak_arrows",0))
	var show_mark := waves>0 or peak>1
	if _waves!=waves or _peak!=peak:
		_waves = waves
		_peak = peak
		_label.add_theme_color_override("font_color",HONEY if waves>0 else JADE)
		_label.position.x = position.x + (26 if show_mark else 0)
		_label.size.x = 227 if show_mark else 253
		visible = show_mark
		queue_redraw()
	if waves==1:
		return Locale.text("Damage +40%  ·  1 fight")
	if waves>1:
		return Locale.text("Damage +40%%  ·  %d fights") % waves
	if peak>1:
		return Locale.text("Peak  ·  %s arrows") % Count.compact(peak)
	return String(snapshot.get("resource_state",""))


func _draw() -> void:
	if _waves<=0:
		for step in 3:
			draw_rect(Rect2(2+step*2,3+step*5,18-step*2,9),INK)
		Callouts.draw_shafts(self,Vector2(0,13),1.0)
		return
	# A single cut ember. The amount of remaining power is in the text.
	for band in 5:
		var half := 2+2*band
		for sign_y in [-1,1]:
			var y: int = 12+sign_y*2*(4-band)
			draw_rect(Rect2(10-half,y-2,2*half+4,6),INK)
	for band in 5:
		var half := 2+2*band
		for sign_y in [-1,1]:
			var y: int = 12+sign_y*2*(4-band)
			draw_rect(Rect2(12-half,y,2*half,2),Color("c16432") if sign_y>0 else HONEY)
			if band>0:
				draw_rect(Rect2(14-half,y,2*half-4,2),Color("872a1a") if sign_y>0 else Color("f08c24"))
	draw_rect(Rect2(11,8,2,10),Color("fff2b2"))
	draw_rect(Rect2(9,11,6,3),Color("fff9df"))
