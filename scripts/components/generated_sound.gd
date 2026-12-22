class_name GeneratedSound
extends AudioStreamPlayer
## Ambient sound. Plays sound_file if that file exists (drop a real recording into assets/sounds/);
## otherwise makes a simple placeholder in code: WAVES (slow rolling surf), RAIN (soft hiss) or
## SIREN (rising and falling alarm tone). Call start() / stop_sound(), or set autostart.

enum Kind { WAVES, RAIN, SIREN }

@export var kind: Kind = Kind.WAVES
## Optional real sound. Leave the file missing to use the generated placeholder.
@export_file("*.ogg", "*.wav", "*.mp3") var sound_file: String = ""
@export var autostart: bool = true
@export_range(0.0, 1.0) var loudness: float = 0.3
## WAVES: seconds per swell. SIREN: seconds per rise and fall.
@export var period: float = 5.0
@export var siren_low_hz: float = 520.0
@export var siren_high_hz: float = 880.0
@export var mix_rate: float = 22050.0

var _playback: AudioStreamGeneratorPlayback
var _time: float = 0.0
var _brown: float = 0.0
var _last_white: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	if autostart:
		start()


func start() -> void:
	if sound_file != "" and ResourceLoader.exists(sound_file):
		stream = load(sound_file) as AudioStream
		play()
		return
	var generator: AudioStreamGenerator = AudioStreamGenerator.new()
	generator.mix_rate = mix_rate
	generator.buffer_length = 0.3
	stream = generator
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback


func stop_sound() -> void:
	stop()
	_playback = null


func _process(_delta: float) -> void:
	if _playback == null or not playing:
		return
	var frames: int = _playback.get_frames_available()
	for i: int in frames:
		var sample: float = _next_sample() * loudness
		_playback.push_frame(Vector2(sample, sample))


func _next_sample() -> float:
	_time += 1.0 / mix_rate
	var white: float = randf_range(-1.0, 1.0)
	match kind:
		Kind.WAVES:
			_brown = clampf(_brown * 0.996 + white * 0.04, -1.0, 1.0)
			var swell: float = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(_time * TAU / period), 2.0)
			return _brown * swell
		Kind.RAIN:
			var hiss: float = white - _last_white
			_last_white = white
			return hiss * 0.25
		_:
			var blend: float = 0.5 + 0.5 * sin(_time * TAU / period)
			_phase = fmod(_phase + lerpf(siren_low_hz, siren_high_hz, blend) / mix_rate, 1.0)
			return sin(_phase * TAU) * 0.5
