extends RefCounted
## An ochre tabby for the step by Mira's door. Native pixels, feet at 32,38.
## Each pose shares an amber key light, cool sky light and a jade collar.
const CELL := Vector2i(64,40)
const INK := {
	"#":"130f21", "x":"301932", "q":"57213b", "s":"823039", "t":"a24232",
	"c":"c05a30", "g":"dc7630", "o":"f29a3a", "y":"ffbf55", "l":"ffde8a",
	"w":"ffefd1", "v":"fffcf1", "n":"e6aa7f", "u":"c57b61", "b":"905473",
	"h":"8783a4", "a":"acbedd", "r":"ffd0a0", "p":"f69087", "m":"9c4e55",
	"B":"0b3548", "T":"14778a", "J":"42cfb8", "I":"9affca",
}
# Seen in three-quarter profile. The whiskers break the silhouette.
const HEAD := [
	"..##...........##",
	"..#h#.........#l#",
	"..#yno#......#oy#",
	"..#spn######yopg#",
	".#ctmqhgoyylompg#",
	".#goqsgtcgoyytco#",
	".#ctgostotgyoyyoy#",
	".#gggoycycyoyylyo#",
	"#tstcgoloyoyoyggg#",
	".#cgoo###yywyy###",
	"#ucno#IJ#glwlo#I#",
	".#stg#T##gnwnc#B#",
	"#unrwoonrrmpmwwwn#",
	".#unsnwwwwn#nwwux",
	"..#uccnwrnwvwun#",
	"...#xunrwwwwnux",
	".....#nnrwwnx#",
	"......#xuuux#",
]
const BODY := [
	"....#####..................####",
	"...#hagooyy######......####ygogx",
	"..#ygcyogtyoyyyyoyyyyyyytocgoyy#",
	".#hocgysgcsogctygoygsygctotcggox#",
	".#ogtotgsctogsotogoysggctggcggooy#",
	"#agctgcgcgtggsocogyotggtocggoogyyn#",
	"#ygcgggoggcgctgcgggctggcoggtgoyyrw#",
	"#ogogctgyggcgccgogottgcoogtcgnrrrw#",
	"#cgctcotcgggogcctgggogogctoggwwwwn#",
	"#tggggoctccgggoggogotggccconwrwwnn#",
	"#ccggoctccggctcgogggggcgccnrwwwnu#",
	"#tcgctcgtcctgcguruuunnnnucgrrnnub#",
	".#ccooogcccuurrrrrrnnnuxtcgournbx",
	".#tggogccgcnnuuuubbxxx..xgnwnux#",
	"..#scoogcx######.........#owwx#",
	"...#scct#.................#nux",
	"....#tsx...................##",
]
const SEATED := [
	"...............#######",
	".............##agggggy#",
	"...........##ayoootooogx",
	"..........#hogoctoggoyyn#",
	".........#agtcctgogooyyrn#",
	"........#hgcogogcggoyyrww#",
	".......#htcctgogtgongrnww#",
	"......#hctogcgggctgnwwwwn#",
	".....#acyggtcotgtggwwrwwn#",
	"....#hgtgcttgoctcgrnwwwwn#",
	"...#agotcgotggcggrwrwwwnux",
	"..#agctggcggcgogccnrrwnnu#",
	"..#ggtcgoggggoggrnnrwrnub#",
	".#hgcoogoogcgocgunrwvnubx",
	".#ocgotcggggctcguunwwnux",
	"#agcctggogogtccgxunwnux",
	"#ogtcgoggygctgggcxrnux#",
	"#gcoogggcgogsccctcxbu#",
	"#tggogcstgocttgcctcxx",
	"#ctcgotgggocscgcntc#",
	"#sggcctgoccstcounnnx",
	".#cggggctstx#tcrwwnx",
	".#utccgstxx#..xnunux",
	"..#xxsstxx....#####",
	"....#####",
]
const WALK_X := [-6,-4,-2,0,2,4,6,7,5,1,-3,-6]
const WALK_Y := [0,0,0,0,0,0,0,1,3,4,3,2]
var _image: Image


func _dot(x: int,y: int,k: String) -> void:
	if k!=".":
		_image.set_pixel(x,y,Color(INK[k]))


func _motif(x: int,y: int,rows: Array) -> void:
	for j in rows.size():
		var row := String(rows[j])
		for i in row.length():
			_dot(x+i,y+j,row[i])


func _head(x: int,y: int,blink: bool,perk: int) -> void:
	for j in HEAD.size():
		var row := String(HEAD[j])
		for i in row.length():
			var ink := row[i]
			var drift := perk if j<3 and i<6 else 0
			_dot(x+i+drift,y+j,ink)
	if blink:
		_motif(x+5,y+9,["oyooy...lyly","gtggy...oyog","s###c...g##s"])
	for i in 4:
		_dot(x+i-2,y+13,"u" if i<2 else "r")
		_dot(x+i,y+15-int(i>1),"n")
		_dot(x+15+i,y+13+int(i>1),"n")
	_motif(x+2,y+14,[".xx","..#xx..","..#BTJIIJJTBB#","...xBBTTTJoo#",".....x##quyyx","........#lvyx","........#ooc#",".........###"])


func _paw(x: int,y: int,near: bool) -> void:
	_motif(x-2,y-3,[".##x#","#rwnnx","#wvwlo#","#######"] if near else [".xx#","#bnux","#nnuh#","######"])


func _leg(root: Vector2i,step: int,hind: bool,near: bool) -> void:
	# Every stance travels the same 12 px backwards in 6 loaded frames.
	# The stifle points forward, the elbow back. On recovery the hock
	# comes underneath before the lifted paw extends for its next step.
	var push := 0 if step<0 else -int(WALK_X[step])
	var lift := 0 if step<0 else int(WALK_Y[step])
	var toe := Vector2i(root.x+push+(-2 if hind else 2)+(0 if near else 2),37-lift)
	var joint := Vector2i(root.x+roundi(push*0.2)+(3 if hind else -2),28-lift/2)
	var heel := Vector2i(toe.x+(-2 if hind else -1),32-lift)
	var shade := ["#ttggncx","#tgoonx","#cyrnx","#nnnx"] if near else ["#qsctuq#","#qttmu#","#qmsu#","#qmu#"]
	for y in range(root.y,toe.y-1):
		var a := root if y<joint.y else (joint if y<heel.y else heel)
		var b := joint if y<joint.y else (heel if y<heel.y else toe)
		var x := roundi(remap(y,a.y,b.y,a.x,b.x))
		var strip: String = shade[0 if y<joint.y else (1 if y<heel.y else (2 if y<toe.y-3 else 3))]
		if y==heel.y-1: strip = "#tcsux" if near else "#xqsm#"
		_motif(x-strip.length()/2,y,[strip])
	_paw(toe.x,toe.y,near)


func _tail(hip: Vector2,cycle: float,rest: float) -> void:
	# A lifted, hooked tail on the walk. It folds down beside the paws
	# when the cat sits. The tip still flicks while the paws are still.
	var wave := sin(TAU*cycle)
	var sway := cos(TAU*cycle)
	var a := Vector2(2+sway*1.8,15+wave*3).lerp(Vector2(4,39),rest)
	var b := Vector2(4,0-wave*3).lerp(Vector2(10,33+wave*4),rest)
	var tip := Vector2(12+wave*2,7+sway*3).lerp(Vector2(4,29+wave*4),rest)
	var path := PackedVector2Array()
	for i in 54:
		path.push_back(hip.bezier_interpolate(a,b,tip,i/53.0).round())
	for outer in [true,false]:
		for i in path.size():
			var p := Vector2i(path[i])
			var r := 3 if outer else 2
			var coat := 0 if i<45 else 2
			if i<44 and (i/7)%2==0: coat = 1
			var h: Array = [["c","o","y"],["s","t","c"],["b","n","w"]][coat]
			for y in range(-r,r+1):
				for x in range(-r,r+1):
					if x*x+y*y>r*r+1: continue
					_dot(p.x+x,p.y+y,"#" if outer else h[2 if y<0 else (0 if x<0 else 1)])


func _pose(i: int,row: int) -> void:
	var cycle := i/12.0
	if row==3:
		_settle((i+1)/13.0)
		return
	var seated := row==2
	var walking := row==0
	var bob := 1 if i in [2,3,8,9] else 0
	var breath := 1 if i>=6 else 0
	if seated:
		_tail(Vector2(25,28),cycle,1.0)
		_leg(Vector2i(40,23),-1,false,false)
		_motif(17,12+breath,SEATED)
		_leg(Vector2i(35,23),-1,false,true)
		_paw(26,37,true)
		_head(29,2+breath,i==4,-1 if i==9 else 0)
		return
	var y := bob if walking else breath
	var hip := Vector2i(23,23+y)
	var shoulder := Vector2i(42,21+y)
	_tail(Vector2(18,19+y),cycle,0.0)
	_leg(hip,(i+6)%12 if walking else -1,true,false)
	_leg(shoulder,(i+3)%12 if walking else -1,false,false)
	_leg(hip,i if walking else -1,true,true)
	_leg(shoulder,(i+9)%12 if walking else -1,false,true)
	_motif(14,14+y,BODY)
	_head(40,5+y,not walking and i==8,-1 if i==6 else 0)


# Settle back onto the haunches. The rear paws tuck beneath and the
# front toes ease toward the stool as the tail drops to the stones.
func _settle(t: float) -> void:
	var shift := roundi(t*7)
	var low := roundi(t*7)
	var heel := Vector2i(23+roundi(t*4),22+low)
	var chest := Vector2i(42-shift,21+roundi(t*2))
	_tail(Vector2(18,19).lerp(Vector2(25,28),t),0,t)
	_leg(chest+Vector2i(roundi(t*4),0),-1,false,false)
	if t < 0.55:
		_leg(heel,-1,true,false)
		_leg(heel,-1,true,true)
		for j in BODY.size():
			var y := 14+j+roundi(t*4)
			_motif(14-roundi((1-j/9.0)*shift),y,[BODY[j]])
	else:
		_motif(17,12+roundi((1-t)*5),SEATED)
		_paw(26,37,true)
	_leg(chest,-1,false,true)
	_head(40-roundi(11*t),5-roundi(3*t),false,0)


func write(output: String) -> bool:
	var sheet := Image.create(CELL.x*12,CELL.y*4,false,Image.FORMAT_RGBA8)
	for row in 4:
		for i in 12:
			_image = Image.create(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
			_pose(i,row)
			sheet.blit_rect(_image,Rect2i(Vector2i.ZERO,CELL),CELL*Vector2i(i,row))
	return sheet.save_png(output+"shop_cat.png")==OK
