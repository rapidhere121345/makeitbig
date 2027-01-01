extends RefCounted
## Both the floor and the character sheet show the exact rolled base item.
const SHEET := preload("res://art/production/p1/side_cast_v01/gear.png")
const ITEMS := [
	"ashwood_longbow", "swift_recurve_bow", "lineage_quiver", "farwatch_quiver",
	"turnfeather_gloves", "piercer_gloves", "hawk_eye_ring", "vitality_ring",
]
const LIGHTS := ["fcb655","70dacf","f58d61","a6c8ff","75e7d2","ff985e","54f3c5","ff637d"]
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const TONES := [Color("8fffe7"),Color("ffda84"),Color("d8d3ff")]
const TYPES := preload("res://src/localization/gear_names.gd").STATS
const INK := Color("09111f")
const PALE := Color("fff4d1")
const Ground := preload("res://src/presentation/grounding_effects.gd")
static var _icons: Dictionary = {}

static func icon(canonical_id: String) -> AtlasTexture:
	var id := canonical_id.trim_prefix("equipment.")
	if _icons.has(id):
		return _icons[id]
	var slot := ITEMS.find(id)
	if slot == -1:
		return null
	var result := AtlasTexture.new()
	result.atlas = SHEET
	result.region = Rect2(slot % 4 * 64, floori(slot / 4.0) * 64, 64, 64)
	result.filter_clip = true
	_icons[id] = result
	return result

static func quality(count: int) -> Color:
	return Color("ffd061") if count>=3 else Color("7de4ff") if count==2 else Color("f1eada")


# Seat the bottom pixel on the near edge of the road, even at a shrine.
# A drop stays anchored through both its bounce and the pickup animation.
static func draw_drop(c: CanvasItem, drop: Dictionary, feet: Vector2, tick: int, near := false) -> void:
	if feet.x < -80 or feet.x > 1360:
		return
	var id := String(drop.item.base_item_id)
	var sprite := icon(id)
	if sprite == null:
		return
	var count := (drop.item.get("affixes",[]) as Array).size()
	var index := ITEMS.find(id)
	var glow := quality(count) if count>=2 else Color(LIGHTS[index])
	var age := tick-int(drop.spawned_tick)
	var u := clampf(age/14.0,0,1)
	var t := clampf((age-14)/7.0,0,1)
	var lift := roundf(118.0*u*(1.0-u)+22.0*t*(1.0-t))
	var extent := 58.0 if index<2 else 48.0 if index<6 else 42.0
	var seat := feet+Vector2(0,5)
	var center := (seat-Vector2(0,extent/2+lift-3)).round()
	var rect := Rect2(center-Vector2.ONE*extent/2,Vector2.ONE*extent)
	var pulse := 0.5+0.5*cos(age*0.13)
	var light := 0.48+0.15*pulse+(0.22 if near else 0.0)
	Ground.draw_contact(c,seat,Vector2(72,16),0.87)
	Gleam.draw(c,Gleam.LAMP,seat,89,24,Color(glow,light))
	Gleam.glow(c,center,97,Color(INK,0.88))
	if count>=2 or near:
		Gleam.draw(c,Gleam.LAMP,seat-Vector2(0,41),51,166,Color(glow,light))
	for i in 5:
		var f := posmod(age+i*7,35)/35.0
		var mote := seat+Vector2(sin(i*11.1+f*1.6)*27,-5-66*f)
		Gleam.star(c,mote,10,Color(glow.lightened(0.35),sin(f*PI)))
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		c.draw_texture_rect(sprite,Rect2(rect.position+offset*2,rect.size),false,INK)
	c.draw_texture_rect(sprite,rect,false,Color.WHITE)
	var glint := maxf(0,sin((age+index*7)*TAU/49.0))
	Gleam.star(c,center+Vector2(12,-extent*0.30),22*pow(glint,4),PALE)
	if count>=2:
		_gems(c,center-Vector2(0,extent/2+9),count,1.0)


static func _gems(c: CanvasItem, p: Vector2, number: int, alpha: float) -> void:
	for i in number:
		var pos := p+Vector2((2*i-number+1)*6,0)
		Gleam.draw(c,Gleam.SHARD,pos,33,13,Color(INK,alpha))
		Gleam.draw(c,Gleam.SHARD,pos,22,9,Color(quality(number),alpha))
		c.draw_rect(Rect2(pos-Vector2(1,2),Vector2(2,2)),Color(Color.WHITE,alpha))


static func collect(c: CanvasItem, base_id: String, start: Vector2, chest: Vector2, t: float) -> void:
	var sprite := icon(base_id)
	if sprite == null:
		return
	var u := smoothstep(0.0,0.8,t)
	var center := start.lerp(chest,u)-Vector2(0,57*sin(PI*u))
	var extent := roundf(52-38*u)
	var glow := Color(LIGHTS[ITEMS.find(base_id)])
	Gleam.glow(c,center,93,Color(glow,0.65*(1-t)))
	if t<0.8:
		var rect := Rect2((center-Vector2.ONE*extent*0.5).round(),Vector2.ONE*extent)
		c.draw_texture_rect(sprite,rect,false,Color(Color.WHITE,1.0-u*u))
	for i in 7:
		var k := clampf((t-0.48)*2,0,1)
		var p := center+Vector2.from_angle(i*TAU/7)*(10+28*k)
		Gleam.star(c,p,15,Color(glow.lightened(0.5),sin(PI*t)))


static func stat(modifier: Dictionary, expanded := false) -> String:
	var parameter := String(modifier.get("parameter",""))
	if parameter not in TYPES:
		return ""
	var label := String(TranslationServer.translate(TYPES[parameter]))
	var amount := roundi(100.0*modifier.value)
	if modifier.operation=="add" and parameter in ["p","critical_chance"]:
		var unit := "+%s percentage points" if expanded else "+%s points"
		return label+"  "+(String(TranslationServer.translate(unit)) % amount)
	if modifier.operation=="reduce_percent":
		amount = -amount
	return "%s  %+d%%" % [label,amount]


# The six-skill bar's left wing begins at x = 362. Keep the full
# prefix and suffix inside the 260 px left after the icon and gutter.
static func pickup_size(font: Font, title: String) -> int:
	for size in [21, 20, 19]:
		if font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x <= 260:
			return size
	return 18


static func pickup_lines(fx: Dictionary, font: Font) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for mod: Dictionary in fx.get("modifiers",[fx.get("modifier",{})]):
		var text := stat(mod,true)
		if text.is_empty():
			continue
		if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>236:
			text = stat(mod)
		lines.append({"text":text,"icon":Icons.icon(mod.parameter)})
	return lines


# Each receipt fits the three modifiers possible on a field drop. Two full
# receipts occupy y=516..707, below the walkable surface and left of the belt.
static func pickups(c: CanvasItem, effects: Array, tick: int) -> void:
	var row := 0
	var bottom := 682
	for i in range(effects.size()-1,-1,-1):
		var fx: Dictionary = effects[i]
		if fx.kind!="pickup":
			continue
		var age := tick-int(fx.start)
		var life := int(fx.get("life",67))
		if age<=5 or age>=life:
			continue
		var font := Shell.data_font()
		var lines := pickup_lines(fx,font)
		var extra := maxi(0,lines.size()-1)*20
		var alpha := smoothstep(5,12,age)*(1.0-smoothstep(life-16,life,age))
		var p := Vector2(roundf(21-17*(1-alpha)),bottom-extra)
		var tone := quality(fx.affixes)
		var at := p+Vector2(29,extra/2)
		var title := String(TranslationServer.translate(fx.title))
		var size := pickup_size(font,title)
		var w := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		for line in lines:
			w = maxf(w,24+font.get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)
		Gleam.draw(c,Gleam.LAMP,p+Vector2(116,extra/2),510,118+extra,Color(INK,0.87*alpha))
		c.draw_line(p+Vector2(29,-28),p+Vector2(65+w,-28),Color(tone,0.48*alpha),1)
		Gleam.glow(c,at,79,Color(tone,0.45*alpha))
		var sprite := icon(fx.base_id)
		if sprite!=null:
			c.draw_texture_rect(sprite,Rect2(at-Vector2(23,25),Vector2(46,46)),false,Color(Color.WHITE,alpha))
		_gems(c,at+Vector2(0,24),fx.affixes,alpha)
		_word(c,font,p+Vector2(60,-3),title,size,Color(tone,alpha))
		for j in lines.size():
			var line := lines[j]
			var origin := p+Vector2(60,20+20*j)
			if line.icon:
				c.draw_texture_rect(line.icon,Rect2(origin-Vector2(0,17),Vector2(20,20)),false,Color(Color.WHITE,alpha))
			var color: Color = TONES[j%TONES.size()] if lines.size()>1 else PALE
			_word(c,font,origin+Vector2(24,0),line.text,18,Color(color,alpha))
		row+=1
		if row==2:
			break
		bottom -= 58+extra


# A cache in hand is still at risk. Use the bag seal only after the
# framework has confirmed the items in the inventory.
static func secured(c: CanvasItem, count: int, age: int) -> void:
	if count<=0:
		return
	var alpha := smoothstep(0,7,age)*(1.0-smoothstep(50,65,age))
	var p := Vector2(roundf(48-12*(1-alpha)),130)
	var mint := Color("89ffdf",alpha)
	var message := String(TranslationServer.translate("Gear secured  ·  %d"))%count
	var font := Shell.data_font()
	var w := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	Gleam.draw(c,Gleam.LAMP,p+Vector2(w/2+19,0),w+213,70,Color(INK,0.92*alpha))
	Gleam.glow(c,p,62,Color(mint,0.33*alpha))
	c.draw_texture_rect(Enamel.get_icon("loadout"),Rect2(p-Vector2(20,20),Vector2(40,40)),false,Color(Color.WHITE,alpha))
	for step in 7:
		var point := p+Vector2(4+step*2,15-absi(step-2)*2)
		c.draw_rect(Rect2(point-Vector2(2,2),Vector2(7,7)),Color(INK,alpha))
	for step in 7:
		var point := p+Vector2(4+step*2,15-absi(step-2)*2)
		c.draw_rect(Rect2(point,Vector2(3,3)),mint)
	_word(c,font,p+Vector2(27,7),message,20,mint)


static func _word(c: CanvasItem, font: Font, p: Vector2, value: String, size: int, hue: Color) -> void:
	c.draw_string_outline(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(INK,hue.a))
	c.draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,hue)
