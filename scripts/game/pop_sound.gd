class_name PopSound
extends RefCounted
## Erzeugt das Plopp-Geraeusch im Code, damit wir anfangs keine Sounddatei brauchen.
## Spaeter ersetzen wir es durch echte Aufnahmen von Luftpolsterfolie.

const MIX_RATE := 44100
const LENGTH := 0.09

static var _cached: AudioStreamWAV


static func get_stream() -> AudioStreamWAV:
	if _cached == null:
		_cached = _generate()
	return _cached


static func _generate() -> AudioStreamWAV:
	var count := int(MIX_RATE * LENGTH)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var low := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		# Scharfer Knack: Rauschen, das sehr schnell abklingt.
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerp(low, noise, 0.35)
		var crack := low * exp(-t * 90.0)
		# Dumpfer "Plopp": kurzer Ton, der nach unten rutscht.
		var freq := 420.0 - 2200.0 * t
		var thump := sin(TAU * freq * t) * exp(-t * 45.0) * 0.7
		var s := clampf((crack + thump) * 0.8, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
