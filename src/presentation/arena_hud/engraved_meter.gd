extends Control
## Etched glass segments. The bright edge always shows the current value.
## The pale strip behind damage recedes on its own presentation clock.
const DIRECTORY := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const PLUME := preload(DIRECTORY+"/plume.png")
const NIGHT := Color("050913")
const SLATE := Color("162136")
const BRASS := Color("a26335")
const LIGHT := Color("f6c984")
const LEMON := Color("fff1bf")
const JADE := Color("55e9bb")
const SCARLET := Color("ff655a")
const AWAKENED := Color("f35094")
const CRYSTAL := Color("dc73ff")
const PROOF := Color("65efe6")
const VIOLET := Color("bc9cff")
var _tone := JADE
var _hero := true
var _fraction := -1.0
var _trace := 0.0
var _hold := 0.0
var _limit := -1.0
var _marker := 0.0
var _proofs := -1


func mount(bar: ProgressBar, hero: bool) -> void:
	_hero = hero
	name = "Vial"
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bar.step = 0.0001
	bar.add_theme_stylebox_override("background",StyleBoxEmpty.new())
	bar.add_theme_stylebox_override("fill",StyleBoxEmpty.new())
	bar.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func present(bar: ProgressBar, clock := false, marker := 0.0, immortal := false, proof := false, awakened := false) -> void:
	var ratio := clampf(bar.value/maxf(bar.max_value,0.0001),0.0,1.0)
	var tone := PROOF if proof else (VIOLET if clock else SCARLET)
	if awakened and marker>0.0 and not clock and not proof:
		tone = AWAKENED
	if _hero:
		tone = LIGHT if clock else (Color("7ddaef") if immortal else (SCARLET if ratio<=0.30 else JADE))
	var visible_meter := bar.visible
	if ratio==_fraction and tone==_tone and _marker==marker and visible_meter and _limit==bar.max_value:
		return
	if not visible_meter or clock or _fraction<0 or bar.max_value!=_limit or ratio>_fraction:
		_trace = ratio
		_hold = 0.0
	elif ratio<_fraction:
		# One hold per volley. Consecutive impacts must never freeze the
		# trail at the health the target had several seconds ago.
		if _trace<=_fraction:
			_hold = 0.12
		_trace = maxf(_trace,_fraction)
		if ratio<=0.0:
			_hold = 0.0
	_limit = bar.max_value if visible_meter else -1.0
	_fraction = ratio
	_marker = marker
	_tone = tone
	set_process(_trace>_fraction)
	queue_redraw()


func finish_trial(flags: int) -> void:
	if _proofs==flags:
		return
	_proofs = flags
	queue_redraw()


func _process(delta: float) -> void:
	if _hold>0.0:
		_hold -= delta
		return
	_trace = move_toward(_trace,_fraction,delta*(4.5 if _fraction==0.0 else 1.8))
	if _trace<=_fraction:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var w := roundi(size.x)
	var h := roundi(size.y)
	if w<=0 or h<=0:
		return
	var fill := clampi(roundi(w*_fraction),1 if _fraction>0 else 0,w)
	var lost := roundi(_trace*w)-fill
	var half := floori(h*0.5)
	draw_rect(Rect2(-4,-4,w+8,h+9),Color("020612bb"))
	draw_rect(Rect2(-3,-3,w+6,h+6),NIGHT)
	draw_rect(Rect2(-2,-2,w+4,h+4),BRASS)
	draw_rect(Rect2(-2,-2,w+3,1),LIGHT)
	draw_rect(Rect2(-1,-1,w+2,h+2),NIGHT)
	draw_rect(Rect2(0,0,w,h),SLATE)
	if _proofs>=0:
		# A partial trial can leave a gap in any position. Keep it in
		# the same place as the missing stone directly underneath.
		for i in 4:
			var span := w / 4
			var start := i * span
			var ink := LIGHT if i==0 else PROOF
			if _proofs & (1<<i):
				draw_rect(Rect2(start,0,span,h),ink.darkened(.41))
				draw_rect(Rect2(start,1,span,half-1),ink)
				draw_rect(Rect2(start,1,span,1),ink.lightened(.75))
			if i>0:
				draw_rect(Rect2(start-1,0,3,h),NIGHT)
				stone(self,Vector2(start,half),5,LIGHT)
		_frame(w,half)
		return
	if _tone==VIOLET or _tone==PROOF:
		_hourglass(Vector2(w-66,-29))
	if lost>0:
		draw_rect(Rect2(fill,0,lost,h),Color("ffdf99"))
	if fill:
		draw_rect(Rect2(0,0,fill,h),_tone.darkened(0.45))
		draw_rect(Rect2(0,1,fill,h-3),_tone.darkened(0.20))
		draw_rect(Rect2(0,1,fill,half-1),_tone)
		draw_rect(Rect2(0,1,fill,1),_tone.lightened(0.56))
		draw_rect(Rect2(0,h-2,fill,1),_tone.darkened(0.27))
		if fill<w:
			draw_rect(Rect2(fill-1,0,1,h),_tone.lightened(0.8))
	# Three eight-second proof intervals. Health has five bands and
	# the Spire divides its remaining time into quarters.
	var cuts := 3 if _tone==PROOF else (4 if _tone==VIOLET else 5)
	if _marker>0.0:
		cuts = 1
	for i in range(1,cuts):
		var x := roundi(w*i/float(cuts))
		draw_rect(Rect2(x,0,1,h),Color("120f208f"))
		draw_rect(Rect2(x-1,0,3,2),Color("100e1bad"))
		draw_rect(Rect2(x-1,h-2,3,2),Color("100e1bad"))
	if _tone==VIOLET:
		for i in range(1,16):
			if i%4!=0:
				var tick := roundi(w*i/16.0)
				draw_rect(Rect2(tick,h-3,2,3),NIGHT)
				draw_rect(Rect2(tick+2,h-3,1,3),LEMON)
	if _marker>0.0 and _marker<1.0 and _fraction>0.0:
		var x := roundi(w*_marker)
		if _tone == AWAKENED:
			# Once broken, the stone leaves two separated facets.
			draw_rect(Rect2(x-1,0,3,h),NIGHT)
			draw_rect(Rect2(x,0,1,h),AWAKENED.darkened(0.34))
			stone(self,Vector2(x,h+1),5,CRYSTAL)
			stone(self,Vector2(x,-2),5,CRYSTAL)
		else:
			# One crystal marks the actual phase change. Match the core
			# in the Colossus's chest and keep both health ends visible.
			stone(self,Vector2(x,half),11,CRYSTAL)
			for side in [-1,1]:
				draw_rect(Rect2(x+side*13-2,half-1,5,3),NIGHT)
				draw_rect(Rect2(x+side*13-2,half,5,1),LIGHT)
			draw_rect(Rect2(x-1,half-5,2,11),LEMON)
	_frame(w,half)


# An hourglass beside the countdown separates timed objectives from HP.
# Move the sand with remaining time, including a last-quarter warning.
func _hourglass(origin: Vector2) -> void:
	var sand := LIGHT if _fraction>.25 else SCARLET
	var top := roundi(3*_fraction)
	for y in 11:
		var distance := absi(y-5)
		var center := origin+Vector2(0,y*2)
		if distance==5:
			draw_rect(Rect2(center-Vector2(10,1),Vector2(20,4)),NIGHT)
			draw_rect(Rect2(center-Vector2(9,0),Vector2(18,2)),LIGHT)
			continue
		var width := 2*maxi(1,distance-1)
		draw_rect(Rect2(center-Vector2(width+3,0),Vector2(2*width+6,2)),NIGHT)
		for side in [-1,1]:
			draw_rect(Rect2(center+Vector2(side*width-1,0),Vector2(2,2)),_tone.lightened(.55))
		if (y<5 and y>=5-top) or (y>5 and y>=7+top):
			draw_rect(Rect2(center-Vector2(width-1,0),Vector2(2*width-2,2)),sand)
		elif y>=5 and top>0:
			draw_rect(Rect2(center,Vector2(1,2)),LEMON)


func _frame(w: int, half: int) -> void:
	if not _hero:
		draw_texture_rect(PLUME,Rect2(-45,half-20,-52,40),false)
		draw_texture(PLUME,Vector2(w-7,half-20))
	for x in [-3,w+2]:
		stone(self,Vector2(x,half),7,_tone)


static func stone(c: CanvasItem,p: Vector2,r: int,gem: Color) -> void:
	for j in range(-r,r+1):
		var u := r-absi(j)
		c.draw_rect(Rect2(p.x-u,p.y+j,u*2+1,1),NIGHT)
		if u>=1:
			c.draw_rect(Rect2(p.x-u+1,p.y+j,u*2-1,1),LIGHT if j<0 else BRASS)
		if u>=2:
			c.draw_rect(Rect2(p.x-u+2,p.y+j,u*2-3,1),NIGHT)
		if u>=3:
			c.draw_rect(Rect2(p.x-u+3,p.y+j,u*2-5,1),gem if j<0 else gem.darkened(0.48))
	c.draw_rect(Rect2(p.x-1,p.y-1,2,2),LEMON)
