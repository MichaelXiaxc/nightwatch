extends Node

const THEME = preload("res://art/dusk.mp3")
const SAMPLE_RATE := 22050
const CUES := {
	"strike":[0.15,310.0,130.0,0.11,0.42,0],
	"xp":[0.17,710.0,1130.0,0.12,0.02,0],
	"hurt":[0.29,167.0,60.0,0.18,0.32,0],
	"rush":[0.23,119.0,151.0,0.15,0.43,0],
	"roll":[0.18,187.0,93.0,0.08,0.52,0],
	"blast":[0.39,79.0,33.0,0.20,0.47,0],
	"trade":[0.14,380.0,594.0,0.13,0.23,0],
	"camp":[0.48,259.0,355.0,0.15,0.04,1],
	"level":[0.73,390.0,782.0,0.16,0.02,1],
	"night":[0.83,112.0,83.0,0.16,0.11,1]
}

var streams: Dictionary = {}
var last_played: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var muted := false
var score: AudioStreamPlayer


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		muted = true
		return
	score = AudioStreamPlayer.new()
	score.stream = THEME
	score.volume_db = -8.0
	add_child(score)
	score.play()
	for entry: String in CUES:
		streams[entry] = synth(CUES[entry])
	for i in range(7):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)


func _exit_tree() -> void:
	if is_instance_valid(score):
		score.stop()
	for voice in voices:
		if is_instance_valid(voice):
			voice.stop()


func play_cue(cue: String) -> void:
	if muted or not streams.has(cue):
		return
	var now := Time.get_ticks_msec()
	if now - int(last_played.get(cue, -1000)) < (90 if cue == "xp" else 75):
		return
	last_played[cue] = now
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stream = streams[cue]
	voice.play()


func synth(parameters: Array) -> AudioStreamWAV:
	var duration: float = parameters[0]
	var bytes := PackedByteArray()
	var length := ceili(duration * SAMPLE_RATE)
	bytes.resize(length * 2)
	var angle := 0.0
	var noise_seed := 829
	for i in length:
		var t := i / float(SAMPLE_RATE)
		var progress := t / duration
		var freq := lerpf(parameters[1], parameters[2], progress)
		if parameters[5] == 1:
			var step := floorf(progress * 4.0) * 0.25
			freq = lerpf(parameters[1], parameters[2], step)
		angle += TAU * freq / SAMPLE_RATE
		noise_seed = (noise_seed * 75 + 74) % 65521
		var noise := noise_seed / 32760.5 - 1.0
		var envelope := minf(1.0, t * 130.0) * pow(1.0 - progress, 2.7)
		var note := sin(angle) * 0.73 + sin(angle * 2.0) * 0.19 + sin(angle * 3.01) * 0.08
		var sample := (note + noise * float(parameters[4])) * envelope * float(parameters[3])
		bytes.encode_s16(i * 2, roundi(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = bytes
	return stream
