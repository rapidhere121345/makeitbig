extends Control
## A living plate from the same ground, light and actors as the expedition.
## Its clock affects dust and reflected light only.
const Art := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const Trial := preload("res://src/presentation/proof_regalia.gd")
const Guardian := preload("res://src/presentation/spire_guardian.gd")
const Sites := preload("res://src/presentation/art/guardian_sites.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Venue := {
	"patrol":preload(Art+"/automaton.png"),
	"altar":preload(Art+"/vigil.png"),
	"home":preload(Art+"/winter_meal.png"),
}
const SIGNS := {"patrol":"proxy","altar":"light","home":"gate"}
var _site := ""
var _time := 0.0


func _init(site: String) -> void:
	name = "FieldPlate"
	_site = site
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(370,314)
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE


static func stamp(site: String) -> Texture2D:
	if site in SIGNS:
		return Enamel.get_icon(SIGNS[site])
	var trial := site in Trial.SHEETS
	var image := AtlasTexture.new()
	image.atlas = Trial.SHEETS[site] if trial else Guardian.ATLAS[site]
	var region := Trial.region(0) if trial else Guardian.region(0)
	image.region = Rect2(region.position+Vector2(84,38),Vector2(280,280))
	image.filter_clip = true
	return image


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var frame := floori(_time*16)
	_time += delta
	if floori(_time*16)!=frame:
		queue_redraw()


func _draw() -> void:
	if size.y<=0:
		return
	var hue := Color("ffc16a")
	var extent := size
	if _site in Venue:
		# Keep the stool and the bow inside the final page on tall displays.
		# The altar can lose a little of the floor, never Mira's face.
		var image: Texture2D = Venue[_site]
		var limits := Vector2(1.2,1.3) if _site=="home" else Vector2(.75,1.32) if _site=="altar" else Vector2(.83,1.65)
		extent = Vector2(minf(size.x,size.y*limits.y),minf(size.y,size.x/limits.x)).floor()
		draw_set_transform(((size-extent)*.5).floor())
		var factor := maxf(extent.x/image.get_width(),extent.y/image.get_height())
		var span := (extent/factor).floor()
		var focus := Vector2(.5,.41 if _site=="altar" else .5)
		var from := ((image.get_size()-span)*focus).floor()
		draw_texture_rect_region(image,Rect2(Vector2.ZERO,extent),Rect2(from,span))
	else:
		hue = Sites.light(_site)
		_guardian(hue)
	for i in 17:
		var rise := fposmod(_time*.094+i*.377,1.0)
		var x := fposmod(i*117+9*sin(_time*1.2+i),extent.x)
		var mote := Vector2(x,extent.y*(.98-rise*.97)).floor()
		draw_rect(Rect2(mote,Vector2(2,2)),Color(hue,sin(PI*rise)*.81))
	_border(hue,extent)
	draw_set_transform(Vector2.ZERO)


func _guardian(hue: Color) -> void:
	var image := Sites.plate(_site)
	var factor := maxf(1.,maxf(size.x/image.get_width(),size.y/image.get_height()))
	var span := (size/factor).floor()
	var focus := Sites.center(_site)
	var start := (focus-span*.5).clamp(Vector2.ZERO,image.get_size()-span).floor()
	draw_texture_rect_region(image,Rect2(Vector2.ZERO,size),Rect2(start,span),Color(.78,.8,.89))
	var foot := Vector2(size.x*.5,size.y*.86).floor()
	var bridge := Sites.bridge(_site)
	var left := floorf((size.x-bridge.get_width()*factor)/2)
	draw_texture_rect(bridge,Rect2(Vector2(left,foot.y-floorf(42*factor)),(bridge.get_size()*factor).round()),false)
	var trial := _site in Trial.SHEETS
	var plate: Texture2D = Trial.SHEETS[_site] if trial else Guardian.ATLAS[_site]
	var src := Trial.region(0) if trial else Guardian.region(0)
	var scale_factor := minf(1.45,minf(size.x/src.size.x,size.y*.95/src.size.y))
	var tall := (src.size*scale_factor).round()
	var pos := foot-Vector2(tall.x*.5,tall.y*.92)
	if not trial or _site in ["prism","hush"]:
		pos.y += 3*sin(_time*1.8)
	var center := pos+tall*0.5
	Gleam.glow(self,center,tall.y*1.43,Color("0b1227de"))
	Gleam.glow(self,center,tall.y*1.38,Color(hue,.27+.06*sin(_time*2)))
	Ground.draw_pool(self,foot,tall.x*.35,Color("060918"),.28)
	draw_texture_rect_region(plate,Rect2(pos.round(),tall),src)


func _border(hue: Color, extent: Vector2) -> void:
	draw_rect(Rect2(Vector2.ONE,extent-Vector2(2,2)),Color("071324"),false,2)
	draw_rect(Rect2(Vector2.ONE*3.5,extent-Vector2(7,7)),Color(hue,.55),false)
	for sx in [-1,1]:
		for sy in [-1,1]:
			var p := Vector2(3 if sx==1 else extent.x-5,3 if sy==1 else extent.y-5)
			for i in 11:
				for offset in [Vector2(sx*i*2,0),Vector2(0,sy*i*2)]:
					draw_rect(Rect2(p+offset,Vector2(2,2)),Color(hue,1-i*.08))
			draw_rect(Rect2(p+Vector2(sx*5,sy*5)-Vector2.ONE,Vector2(4,4)),hue)
