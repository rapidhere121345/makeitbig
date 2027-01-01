extends "miniature.gd"
## Five looping castings. The lip is two pixels below the boot contact shadow.
## Horizontal coordinates are periodic, including blades of grass and cracks.
const SPAN := 1792
const DEPTH := 176
const PATH := 72
const END := 79
const PALETTES := {
	"road": ["090f24","101934","172342","24345a","364e77","506d92","7090b9","90b0d8","a6c8e6","c7e2f6","e4f8ff","fff6e2"],
	"river": ["07162a","0d2238","14304a","204965","2f607d","387889","4c9395","6fb3a1","8bc49d","b4d7a1","cdf5ce","f5ffdc"],
	"village": ["100f24","21192e","312139","483044","653b45","804441","a35845","c47049","e89252","ffae5c","ffcf79","ffffb7"],
	"quarry": ["100e24","1c1432","291f40","37264f","513361","6d406e","905681","b37598","ce91a6","efb0b4","ffceb8","fff69a"],
	"gate": ["0f0f21","1f142a","2a1b32","3c2337","573040","763b45","944643","b95a3f","d36b42","ed914b","ffb957","ffe192"],
}
var kind: String
var ink: Array


func write(out: String) -> bool:
	for key in PALETTES:
		kind = key
		ink = PALETTES[key]
		rng.seed = 9017 * (1 + PALETTES.keys().find(kind))
		img = Image.create(SPAN,DEPTH,false,Image.FORMAT_RGBA8)
		if kind in ["gate","river"]:
			_arches()
		else:
			_cliff()
		_walk()
		_verge()
		_trim()
		if img.save_png(out + "passes/" + kind + ".png") != OK:
			return false
	return true


func box(x: int, y: int, w: int, h: int, color: String) -> void:
	if w <= 0 or h <= 0:
		return
	x = posmod(x,SPAN)
	img.fill_rect(Rect2i(x,y,mini(w,SPAN-x),h),tone(color))
	if x+w > SPAN:
		img.fill_rect(Rect2i(0,y,x+w-SPAN,h),tone(color))


func _block(x: int, y: int, w: int, h: int, level: int, light: int) -> void:
	# Plane, broken top corner, cut face, hairline cracks, shadow and mineral veins.
	var l := n(1,4)
	var r := n(1,3)
	var notch := n(0,3)
	var deep := maxi(0,level-2)
	box(x,y+2,w,h-4,ink[deep])
	box(x+l,y,w-l-r,h,ink[deep])
	box(x+1,y+2,w-3,h-4,ink[level])
	box(x+l,y+1,w-l-r,h-4,ink[level])
	box(x+l,y,w-l-r,1,ink[light])
	box(x+1,y+2,l,1,ink[light])
	box(x+1,y+3,1,n(1,4),ink[level+1])
	box(x+w-r-2,y+1+n(0,2),r,h-5,ink[deep+1])
	for i in w/5:
		var a := x+n(2,w-6)
		var b := y+n(2,h-4)
		box(a,b,n(2,6),n(1,2),ink[maxi(0,level-n(0,1))])
		if i%3==1:
			box(a,b-1,n(1,4),1,ink[level+1])
	if notch == 0:
		var a := x + n(4,w-5)
		var b := a+n(-3,2)
		path([a,y,b,y+h/3,b+2,y+h/3,b-2,y+h-2],ink[deep])
		stroke(a+1,y,b+1,y+h/3,ink[level+1])


func _cliff() -> void:
	for i in 8:
		box(0,76+i*13,SPAN,13,ink[maxi(0,2-i)])
	for row in range(6,-1,-1):
		var x := 0
		var offset := n(-120,120)
		while x < SPAN:
			var w := n(19,62)
			if SPAN-x < w+16:
				w = SPAN-x
			var face := maxi(1,n(3,5)-row)
			var y := 77+row*13+n(-2,2)
			_block(x+offset,y,w-1,16,face,face+1)
			if row>0:
				box(x+offset+3,y,w-4,n(2,5),ink[maxi(0,face-1)])
			x+=w
	# Hanging, faceted outcrops, with layers of shale breaking away below.
	for i in 73:
		var x := n(0,SPAN-1)
		var y := n(87,120)
		for k in n(2,5):
			var a := x+n(-14,14)
			var w := n(7,25)
			var b := y+n(9,26)
			var dark := maxi(0,3-(y-78)/10)
			shape([a,y, a+w,y-2, a+w-1,b-6, a+3,b, a,b-3],ink[dark])
			shape([a+1,y+1,a+w-4,y-2,a+w/2,b-8,a+3,b-4],ink[dark+1])
			stroke(a+1,y+1,a+w-5,y-2,ink[dark+2],2)
			box(a+2,y+1,4,2,ink[dark+3])
			y+=n(3,8)
	if kind=="quarry":
		for i in 12:
			var x := i*147+n(42,110)
			var y := n(112,151)
			oval(x,y-8,22,12,ink[0])
			shape([x-24,y-3,x-6,y-33,x+19,y-18,x+26,y+2],ink[1])
			for j in 4:
				var l := x+n(-15,10)
				stroke(l,y-22,l+n(2,9),y-34,ink[1],2)
			for spike in n(3,7):
				var a := x+n(-17,17)
				var h := n(5,24)
				shape([a-6,y,a+4,y,a+3,y-h+4,a,y-h,a-5,y-h+6],"492991")
				stroke(a,y-h,a-4,y-h+6,"bc78ff")
				stroke(a-4,y-h+6,a-5,y-2,"7447d3",2)
				stroke(a,y-h+5,a-1,y-6,"9154da")
				box(a-2,y-h+2,2,2,"d6a3ff")
			for j in 7:
				var a := x+n(-31,25)
				_block(a,y-n(0,5),n(12,18),n(7,11),2,4)
				box(a+2,y-1,6,1,"7657aa")
			glow(x,y-6,39,26,"9929ff",0.47)
	if kind=="village":
		for i in 24:
			var x := n(0,SPAN-1)
			path([x,84,x-3,103,x+8,116,x+9,122],ink[1],2)
			path([x+2,84,x+1,95,x+3,101,x+16,109],ink[5])
			path([x+11,106,x+18,101,x+23,99],ink[3])


func _arches() -> void:
	var gate := kind=="gate"
	for i in range(0,SPAN,224):
		var keystone := i+112
		# A flattened rib behind the voussoirs catches reflected light.
		for x in range(-112,112):
			var f := x/94.0
			var rise := sqrt(maxf(0.0,1.0-f*f))
			var y := 158-roundi(61*rise)
			var arch := x in range(-94,95)
			box(keystone+x,76,1,y-76 if arch else 106,ink[2])
			if arch:
				box(keystone+x,y,1,6,ink[1])
				box(keystone+x,y+6,1,1,ink[4])
		for row in 3:
			var w := 32 if not row%2 else 28
			for j in 224/w:
				var x := i+j*w
				var y := 83+row*9
				if abs(x+w/2-keystone)<52 and row>0:
					continue
				_block(x,y,w,10,n(2,4),4)
		for j in 21:
			var a := PI*j/21.0
			var b := PI*(j+1)/21.0
			var c := keystone+roundi(94.0*cos(a))
			var d := 158-roundi(60*sin(a))
			var e := keystone+roundi(104.0*cos(a))
			var f := 158-roundi(72*sin(a))
			var u := keystone+roundi(104.0*cos(b))
			var v := 158-roundi(72*sin(b))
			var r := keystone+roundi(94.0*cos(b))
			var s := 158-roundi(60*sin(b))
			shape([c,d,e,f,u,v,r,s],ink[n(3,5)])
			path([c,d,e,f,u,v],ink[1])
			stroke(c,d,r,s,ink[6 if gate else 5])
			stroke(c,d+1,r,s+1,ink[2])
			stroke(c-1,d-1,e-1,f,ink[4])
		for row in 6:
			_block(i-13,105+row*12,26,12,n(2,4),4)
			box(i-10,106+row*12,3,10,ink[5])
		for y in [92,101,149]:
			_block(i-17,y,34,8,4,6)
		var center := 114
		if gate:
			shape([i-9,103,i+10,103,i+5,133,i,138,i-5,133],"722534")
			path([i-8,103,i-5,133,i,137,i+5,133,i+9,103],ink[8])
			path([i,108,i-4,116,i,122,i+4,116,i,108],ink[9])
			stroke(i,106,i,127,ink[8])
		else:
			for j in 16:
				var x := i+n(-17,13)
				var y := center+n(-25,18)
				oval(x,y,n(1,4),n(1,4),"23474b")
				oval(x+1,y-1,n(1,3),1,"438169")


func _walk() -> void:
	# A dark mortar gap shows between adjacent pieces of dressed stone.
	box(0,PATH-6,SPAN,20,ink[1])
	for row in 2:
		var left := 0
		var offset := n(-34,35)
		while left<SPAN:
			var w := n(15,39)
			if SPAN-left<w+14:
				w = SPAN-left
			var x := left+offset
			var y := PATH-7+row*7
			var lit := n(4,6)
			_block(x,y,w-1,9,lit,lit+1)
			box(x+1,y+1,w-4,2,ink[lit+1])
			if n(0,4) == 2:
				box(x+2,y+1,n(4,w-4),1,ink[lit+2])
			if row:
				box(x+4,END+1,w-7,1,ink[1])
				box(x+2,END+2,w-5,1,ink[4])
			left += w
	if kind=="road":
		_snowpack()
	if kind=="quarry":
		for x in range(0,SPAN,16):
			box(x,64,7,16,ink[2])
			box(x+1,64,5,16,ink[4])
			box(x+1,65,2,7,ink[6])
			box(x+1,69,3,2,ink[1])
			box(x+2,69,2,1,ink[8])
		for y in [65,76]:
			box(0,y,SPAN,4,ink[1])
			box(0,y,SPAN,2,ink[5])
			box(0,y,SPAN,1,ink[8])
			for x in range(0,SPAN,64):
				box(x,y,n(5,12),1,ink[10])
				box(x+n(15,23),y,1,3,ink[2])
	if kind=="gate":
		for x in range(0,SPAN,16):
			box(x,80,13,1,ink[7])
			box(x+4,82,5,1,ink[5])
			box(x+6,81,1,3,ink[10])
			box(x+2,65,11,1,ink[6])



func _verge() -> void:
	for i in (46 if kind=="road" else 72):
		var x := n(0,SPAN-1)
		var y := PATH-6+n(-1,2)
		if kind=="gate":
			box(x,y-3,3,2,ink[8])
			box(x+3,y-4,2,2,ink[5])
			continue
		var h := n(3,13)
		var snow := kind=="road"
		if kind=="quarry" or (i%4==0 and kind!="river"):
			for j in 4:
				var u := x+n(-11,11)
				var v := y-n(0,3)
				var r := n(3,9)
				oval(u,v,r,r/2,ink[2])
				oval(u-1,v-1,r-1,r/3,ink[4])
				box(u-2,v-r/3-1,4,1,ink[9] if snow else ink[6])
			continue
		for j in 14:
			var u := x+n(-h,h)
			var v := y-n(h/3,h)
			var a := x+n(-3,3)
			var metal := 2 if n(0,3) else 4
			stroke(a,y,u,v,ink[metal],2)
			stroke(a,y,u,v,ink[metal+2])
			if j%3==1:
				box(u,v,3,1,ink[10 if snow else 7])
			if snow and i%3==0:
				box(u,v,2,2,"9b4052")
				box(u,v,1,1,"fa9072")
			if kind=="village":
				box(u,v,4,2,["94373c","ba5c35","63273f","f88a3e"][j%4])
		if snow:
			oval(x,y+2,11,2,ink[9])
			oval(x-2,y+1,8,1,ink[10])
		else:
			box(x-8,y,17,1,ink[5])


func _trim() -> void:
	# Clusters, never a regular picket fence of single marks.
	for i in (0 if kind=="road" else 26):
		var x := n(0,SPAN-1)
		var length := n(6,14)
		var crop := n(9,22)
		for j in length:
			x+=n(2,5)
			var y := END+n(-1,2)
			var h := n(5,crop)
			if kind=="river":
				stroke(x,y,x-2,y+h,ink[2])
				for k in h:
					if n(0,3)>0:
						box(x+n(-3,0),y+k,n(1,3),2,ink[n(3,6)])
				oval(x,y,4,2,ink[5])
				box(x-2,y-1,4,1,ink[7])
			elif kind=="village":
				box(x,y,2,1,ink[n(6,9)])
	# Quieten the lower edge below the hero's lane.
	for y in range(100,DEPTH):
		var weight := floorf(16.0*smoothstep(108,175,y))*0.05
		for x in SPAN:
			var tint := img.get_pixel(x,y)
			if tint.a>0.5:
				img.set_pixel(x,y,tint.lerp(tone(ink[0]),weight))


# The path follows three separate contours. Wind piles up snow behind
# the boot line. The traffic rut stays flat. Meltwater refreezes at the lip.
func _snowpack() -> void:
	var top := PackedFloat32Array()
	var underside := PackedInt32Array()
	top.resize(SPAN)
	underside.resize(SPAN)
	var left := -12
	while left<SPAN:
		var reach := n(22,101)
		var crest := left+n(reach/4,reach*4/5)
		var deep := n(1,10)
		for x in range(left-12,left+reach+15):
			var t := smoothstep(left-12,crest,x)*(1.0-smoothstep(crest,left+reach+15,x))
			top[posmod(x,SPAN)] += t*deep*(1.0+0.11*sin((x-left)*0.7))
		left += reach+n(-4,36)
	for x in SPAN:
		var p := TAU*x/SPAN
		var bank := 64-roundi(top[x]+0.67*sin(p*27)+0.9*sin(p*12)+0.6*cos(p*114))
		var edge := 80+roundi(1.4*sin(p*10)+cos(p*29)+0.7*cos(p*52)+0.6*sin(p*154))
		var frozen := 77+roundi(1.1*cos(p*22)+0.7*sin(p*75))
		var rut := 70+roundi(0.7*sin(p*22)+0.6*cos(p*54))
		underside[x] = edge
		box(x,bank,1,edge-bank,ink[9])
		# Sepia along the ridge nearest the sun, lilac in the lee.
		box(x,bank,1,1,ink[11])
		box(x,bank+1,1,1+roundi((64-bank)*0.37),ink[10])
		box(x,rut-3-roundi((65-bank)*0.26),1,6,"abc4e7")
		box(x,rut,1,4,"91b2d9")
		box(x,frozen-3,1,3,ink[8])
		box(x,frozen,1,edge-frozen,ink[10])
		box(x,edge,1,2,ink[6])
		box(x,edge+2,1,n(1,3),ink[4])
	for i in 950:
		var x := n(0,SPAN-1)
		var y := n(64,77)
		if i%4==0:
			var l := n(2,10)
			box(x,y,l,1,ink[7 if y<74 else 8])
			box(x+l/3,y-1,l/2,1,ink[9])
		else:
			box(x,y,n(1,7),1,ink[8 if i%5 else 10])
	# Staggered flagstones showing through the places the carts have scuffed.
	for patch in 28:
		var x := n(0,SPAN-1)
		var y := n(70,74)
		for j in n(1,5):
			var side := n(-1,1)
			var width := n(4,15)
			box(x+2,y+side,width,2,"7394bf")
			box(x,y+side,width,1,"88a6cb")
			box(x+4,y+side+2,width/3,1,ink[9])
			x += width+n(1,6)
	for i in 26:
		var a := n(0,SPAN-1)
		var cap := n(6,24)
		for j in n(2,9):
			a = (a+n(2,6))%SPAN
			_ice(a,underside[a],n(3,cap))


func _ice(x: int, y: int, height: int) -> void:
	var w := n(2,4)
	box(x-1,y+1,w+4,3,ink[4])
	box(x-1,y,w+2,1,ink[8])
	box(x-2,y-1,w+3,1,ink[10])
	for i in height:
		var width := maxi(1,roundi(w*sqrt(1.0-float(i)/height)))
		box(x,y+i,width+1,1,ink[5])
		box(x+1,y+i,width,1,ink[6])
		box(x+1,y+i,1,1,ink[7 if i<=height/3 else 8])
	if height>=14:
		box(x+2,y+2,1,5,ink[10])
		box(x,y+8,1,3,ink[7])
		box(x+1,y+height,1,2,ink[10])
