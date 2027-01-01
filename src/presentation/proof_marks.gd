extends Control
## Gold crown for the guardian and three stones for the timed intervals.
## Identical order on the selection page and in the battle strip.
const Meter := preload("res://src/presentation/arena_hud/engraved_meter.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const FLASH_TICKS := 23
const INK := Color("070e1a")
const LIT := Color("57f5ca")
const GOLD := Color("ffd78c")
const CLOSED := Color("253349")
const MISS := Color("f6755c")
const CROWN := [
	"......a......",
	".....ala.....",
	"a.....o.....a",
	"la...ala...al",
	"bla.alla.allb",
	".bllaaallalb.",
	".baaaabaaaab.",
	".babbgagbbab.",
	"..bbagagabb..",
	"..ooooooooo..",
	"..laalaalab..",
	"..bbbbbbbbb.."
]
var _active := 0
var _missing := false
var _flags := 0
var _tick := -1
var _gained := {}


func _init() -> void:
	custom_minimum_size = Vector2(118,28)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func seals(site: String, proofs: Array) -> int:
	var flags := 0
	for bit in 4:
		if site+str(bit) in proofs:
			flags |= 1<<bit
	return flags


static func count_marks(flags: int) -> int:
	var count := 0
	for bit in 4:
		if flags & (1<<bit):
			count += 1
	return count


func present(saved: int, active := 0, missed := false, tick := -1) -> void:
	# Previous attempts are already set. Only a new mark in this run lights up.
	var lit := not _gained.is_empty()
	if tick<_tick:
		_gained.clear()
	elif tick>=0 and _tick>=0 and _flags!=saved:
		for bit in 4:
			if saved & ~_flags & (1<<bit):
				_gained[bit] = tick
	if _flags==saved and _active==active and _missing==missed and (not lit or tick==_tick):
		_tick = tick
		return
	_tick = tick
	for key in _gained.keys():
		if tick-_gained[key]>=FLASH_TICKS:
			_gained.erase(key)
	_flags = saved
	_active = active
	_missing = missed
	queue_redraw()


func _draw() -> void:
	var y := roundf(size.y*.5)
	var earned := (_flags & 1)!=0
	var palette := {"o":INK,"a":Color("da954a"),"l":Color("ffebac"),"b":Color("924325"),"g":LIT}
	if not earned:
		palette = {"o":INK,"a":Color("596879"),"l":Color("bdd1e5"),"b":Color("2b3b50"),"g":INK}
	var at := Vector2(2,y-12)
	for row in CROWN.size():
		for col in CROWN[row].length():
			var mark: String = CROWN[row][col]
			if mark!=".":
				draw_rect(Rect2(at+Vector2(2*col-1,2*row-1),Vector2(4,4)),INK)
	for row in CROWN.size():
		for col in CROWN[row].length():
			var mark: String = CROWN[row][col]
			if mark!=".":
				draw_rect(Rect2(at+Vector2(2*col,2*row),Vector2(2,2)),palette[mark])
	draw_rect(Rect2(34,y-8,1,16),Color("d8a763a4"))
	for i in range(1,4):
		var lit := bool(_flags & (1<<i))
		var current := _active==i
		var point := Vector2(51+26*(i-1),y)
		var color := LIT if lit else ((MISS if _missing else GOLD) if current else CLOSED)
		if current:
			var arrow := Color("fff4cc") if not _missing else MISS
			draw_rect(Rect2(point.x-2,y+11,5,2),arrow)
		Meter.stone(self,point,10 if current else 9,color)
		if not lit and not current:
			draw_rect(Rect2(point.x-1,point.y-1,3,3),INK)
		elif _missing and current and not lit:
			for x in range(-3,4):
				for sign_y in [-1,1]:
					draw_rect(Rect2(point+Vector2(x,sign_y*x),Vector2(2,2)),INK)
	for index in _gained:
		var origin := Vector2(15 if index==0 else 51+26*(index-1),y)
		var hue := GOLD if index==0 else LIT
		var t := float(_tick-_gained[index])/FLASH_TICKS
		var fade := 1.0-smoothstep(0.1,1.0,t)
		Gleam.glow(self,origin,53+28*t,Color(hue,fade*.67))
		Gleam.star(self,origin,24*fade,Color(Color.WHITE,fade))
		for i in 5:
			var ray := Vector2.from_angle(-PI+i*PI*.25)
			var point := origin+ray*Vector2(17,13)*(0.42+1.3*t)
			Gleam.star(self,point,6+4*(i%2),Color(hue,fade))
