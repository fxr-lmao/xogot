extends Node
# Short synthesised cues stored in memory. No audio asset downloads.
const RATE := 22050
var voices := {}
var enabled := true:
	set(value):
		enabled = value
		if not value:
			for voice in voices.values():
				voice.stop()

func _ready() -> void:
	_voice("purchase",[523.25,659.26,783.99,1046.50],0.063,-12)
	_voice("income",[987.77,1318.51],0.037,-24)
	_voice("denied",[246.94,196.0],0.062,-16)
	_voice("star",[783.99,1174.66],0.072,-13)
	_voice("flight",[392.0,523.25,659.26,783.99,1046.50,1318.51,1567.98],0.104,-12)
	_voice("ore",[830.61,1244.51,1661.22],0.059,-16)
	_voice("challenge",[196.0,293.66,392.0,523.25],0.094,-15)
	_voice("warning",[329.63,392.0,493.88],0.089,-14)
	_voice("hurt",[220.0,146.83,98.0],0.065,-13)
	_motion("launch",true)
	_motion("land",false)
	_impact()

func _voice(key: String, notes: Array, seconds: float, volume: float) -> void:
	var wave := AudioStreamWAV.new()
	wave.mix_rate = RATE
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	var count := int(RATE*(notes.size()+1.0)*seconds)
	bytes.resize(count*2)
	for n in range(count):
		var t := n/float(RATE)
		var amp := 0.0
		for k in range(notes.size()):
			var u := t-k*seconds
			if u<0 or u>2.0*seconds:
				continue
			var angle: float = TAU*notes[k]*u
			amp += (sin(angle)+0.17*sin(angle*2.0))*minf(1,u*330)*pow(1-u/(2.0*seconds),2)
		bytes.encode_s16(n*2,int(amp*18600))
	wave.data = bytes
	var player := AudioStreamPlayer.new()
	player.volume_db = volume
	player.stream = wave
	add_child(player)
	voices[key] = player

func cue(key: String) -> void:
	if enabled:
		voices[key].play()

func _impact() -> void:
	# A short noise transient followed by the inharmonic ring of the head.
	var random := RandomNumberGenerator.new()
	random.seed = 83
	var wave := AudioStreamWAV.new()
	wave.mix_rate = RATE
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	var count := int(RATE*0.29)
	bytes.resize(count*2)
	for n in range(count):
		var t := n/float(RATE)
		var amp := random.randf_range(-0.72,0.72)*exp(-t*48.0)
		amp += sin(TAU*138*t)*exp(-t*34.0)*0.6
		amp += (sin(TAU*1677*t)+0.6*sin(TAU*2780*t))*exp(-t*22.0)*0.24
		bytes.encode_s16(n*2,int(amp*17400))
	wave.data = bytes
	var player := AudioStreamPlayer.new()
	player.volume_db = -10
	player.stream = wave
	add_child(player)
	voices["pick"] = player


func _motion(key: String, lift: bool) -> void:
	var wave := AudioStreamWAV.new()
	wave.mix_rate = RATE
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var noise := RandomNumberGenerator.new()
	noise.seed = 945
	var filtered := 0.0
	var data := PackedByteArray()
	var duration := 0.23 if lift else 0.128
	var samples := int(RATE*duration)
	data.resize(samples*2)
	for n in range(samples):
		var t := n/float(RATE)
		var u := t/duration
		filtered = lerpf(filtered,noise.randf_range(-1.0,1.0),0.19)
		var hiss := filtered*sin(PI*u)
		var tone := sin(TAU*(176*t+661*t*t))*0.25
		var sample := (hiss+tone)*sin(PI*u) if lift else (filtered+sin(TAU*(146*t-392*t*t))*0.67)*exp(-u*6.2)
		data.encode_s16(2*n,int(clampf(sample,-1,1)*21000))
	wave.data = data
	var voice := AudioStreamPlayer.new()
	voice.stream = wave
	voice.volume_db = -16 if lift else -14
	add_child(voice)
	voices[key] = voice
