extends Node
## The score reads the fight once per beat. Presentation time and private
## noise never feed back into attacks, gear rolls or save data.
const RATE := 22050
const ROOTS := [0, -2, 3, -5, 0, 5, 3, -2]
const PICKS := [
	[12,-1,19,-1,-1,15,14,-1], [17,-1,-1,10,14,-1,19,-1],
	[15,-1,22,19,-1,-1,12,-1], [10,-1,14,-1,7,-1,-1,-1],
	[12,-1,7,14,-1,15,-1,19], [17,-1,-1,12,20,-1,19,-1],
	[22,-1,19,-1,15,10,-1,12], [14,-1,17,-1,-1,7,-1,-1]
]
var _voices: Array[AudioStreamPlayer] = []
var _samples := {}
var _beat := 0
var _wait := 0.0
var _mode := 0
var _forge := 0.0
var _embers := 0.0
var _step := 0.0
var _position := INF
var _scored := {}
var _level := {}
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 626
	for i in 12:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	for instrument in ["drum","bow","wire","chime","boots","hammer","coal"]:
		_samples[instrument] = sample(instrument)

func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()
		voice.stream = null
	_voices.clear()
	_samples.clear()

# 0 quiet, 1 crossing, 2 combat, 3 branching group, 4 guardian, 5 Spire.
func advance(delta: float, intensity: int, music: float, effects: float, town_x := INF, warmth := 0) -> void:
	if intensity != _mode and (intensity==0 or _mode==0):
		_wait = 0.0
		_beat = 0
	_mode = intensity
	if is_finite(town_x):
		_street(delta,town_x,warmth)
	_position = town_x
	if intensity > 0:
		_wait -= delta
		if _wait <= 0:
			_wait = maxf(0.01,_wait + (0.244 if intensity>=4 else 0.295))
			_play_beat(intensity)
			_beat = (_beat+1)%128
	for v in _voices:
		if v.playing:
			var score: bool = _scored[v]
			var gain := music if score else effects
			if (score and intensity==0) or (not score and not is_finite(town_x)):
				gain = 0.0
			v.volume_db = linear_to_db(maxf(0.00001,gain*float(_level[v])))

func _street(delta: float, x: float, warmth: int) -> void:
	if is_finite(_position):
		_step += minf(32.0,absf(_position-x))
		if _step>=89:
			_step -= 89
			_note("boots",_rng.randi_range(-3,2),0.19,false)
	_forge -= delta
	_embers -= delta
	if _forge <= 0:
		_forge = _rng.randf_range(1.6,3.5)
		_note("hammer",_rng.randi_range(-1,1),0.17*clampf(1-absf(x-1200)/560.0,0,1),false)
	if _embers <= 0:
		_embers = _rng.randf_range(0.18,0.83)
		var fire := maxf(0.0,1-minf(absf(x-145),absf(x-1200))/420)
		_note("coal",_rng.randi_range(-5,5),0.035*warmth+0.18*fire,false)

func _play_beat(intensity: int) -> void:
	var bar := (_beat/8)%8
	var beat := _beat%8
	var root_note: int = ROOTS[bar]
	if beat == 0:
		_note("bow",root_note,0.52)
		_note("bow",root_note+7,0.27)
		if bar%2 == 0:
			_note("bow",root_note+12,0.16)
	if beat == 4 and intensity >= 2:
		_note("bow",root_note+7,0.31)
	var pitch: int = PICKS[bar][beat]
	if pitch >= 0 and (intensity > 1 or beat in [0,5]):
		_note("wire",pitch,0.52 if beat == 0 else 0.35)
	if intensity >= 2 and beat in [0,3,6]:
		_note("drum",-3 if beat == 0 else 1,0.46 if beat == 0 else 0.20)
	if intensity >= 3 and beat in [2,7]:
		_note("chime",root_note + (7 if beat==2 else 12),0.23)
	if intensity >= 4 and beat in [1,4,5,7]:
		_note("drum",7,0.43 if beat==4 else 0.16)
	if intensity == 5 and beat in [0,3,6]:
		_note("chime",ROOTS[(bar+5)%8]+(_beat/64)*12,0.26)

func _note(instrument: String, pitch: int, gain: float, score := true) -> void:
	if gain <= 0.005:
		return
	for voice in _voices:
		if not voice.playing:
			voice.stream = _samples[instrument]
			voice.pitch_scale = pow(2.0,pitch/12.0)
			voice.volume_db = -100
			_level[voice] = gain
			_scored[voice] = score
			voice.play()
			return

static func sample(id: String) -> AudioStreamWAV:
	var duration: float = {"drum":0.55,"bow":3.45,"wire":1.65,"chime":2.1,"boots":0.15,"hammer":0.73,"coal":0.11}[id]
	var count := roundi(duration*RATE)
	var noise := RandomNumberGenerator.new()
	noise.seed = 883
	var low := 0.0
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	for i in count:
		var t := float(i)/RATE
		var u := TAU*t
		var n := noise.randf_range(-1,1)
		low += (n-low)*0.23
		var f := u*146.832
		var v := 0.0
		match id:
			"bow":
				var arc := f+0.045*sin(u*4.3)
				v = (sin(arc/2)*0.32+sin(arc*1.004)*0.21+sin(arc*1.5)*0.14+sin(arc*2.005)*0.11+sin(2.5*arc)*0.06+sin(arc*3)*0.03)*pow(sin(PI*t/duration),0.72)
			"wire":
				v = (sin(f)+0.66*sin(2.003*f)*exp(-2*t)+0.24*sin(3.01*f)+0.13*sin(4.006*f)+low*exp(-85*t))*exp(-3.2*t)*0.36
			"drum":
				v = (sin(63*u+8*(1-exp(-32*t)))+low*exp(-27*t))*exp(-10*t)*0.78
			"chime":
				v = (sin(f*4)+sin(f*8.018)*0.25+sin(f*10.71)*0.11)*exp(-2.9*t)*0.38
			"boots":
				v = (low*0.54+sin(89*u)*0.20)*exp(-21*t)
			"hammer":
				v = (0.48*sin(883*u)+0.33*sin(1378*u)+0.21*sin(2019*u)+low)*exp(-8*t)
			"coal":
				v = (low+n*0.16)*exp(-50*t)
		v *= smoothstep(0.0,0.003,t)*(1.0-smoothstep(duration*0.82,duration,t))
		bytes.encode_s16(i*2,roundi(clampf(v,-0.98,0.98)*32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
