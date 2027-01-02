extends Node

# Procedural apartment ambience: a quiet electrical/room tone with distant air movement.
# Generated at runtime so the prototype does not depend on placeholder audio files.
const MIX_RATE := 22050.0
var playback: AudioStreamGeneratorPlayback
var sample_clock := 0.0
var noise_state := 0.0

func _ready() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = 0.35
	var player := AudioStreamPlayer.new()
	player.name = "ApartmentRoomTone"
	player.stream = stream
	player.volume_db = -25.0
	player.bus = "Master"
	add_child(player)
	player.play()
	playback = player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(delta: float) -> void:
	if playback == null:
		return
	var frames := playback.get_frames_available()
	for _i in range(frames):
		sample_clock += 1.0 / MIX_RATE
		# Very restrained low electrical hum and soft, slowly changing air noise.
		var hum := sin(TAU * 58.0 * sample_clock) * 0.010
		hum += sin(TAU * 91.0 * sample_clock + 0.4) * 0.004
		noise_state = lerpf(noise_state, randf_range(-1.0, 1.0), 0.0018)
		var air := noise_state * (0.006 + 0.002 * sin(sample_clock * 0.21))
		var mono := hum + air
		playback.push_frame(Vector2(mono, mono * 0.94))
