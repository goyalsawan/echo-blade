extends Node

const SAMPLE_RATE: float = 22050.0


func play_slash() -> void:
	_play_tone(520.0, 220.0, 0.09, 0.2)


func play_enemy_die() -> void:
	_play_tone(280.0, 90.0, 0.14, 0.25)


func play_player_hit() -> void:
	_play_tone(160.0, 60.0, 0.22, 0.35)


func play_loop_reset() -> void:
	_play_tone(330.0, 660.0, 0.25, 0.25)


func _play_tone(start_freq: float, end_freq: float, duration: float, volume: float) -> void:
	var player := AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = duration + 0.05
	player.stream = gen
	player.volume_db = linear_to_db(volume)
	add_child(player)
	player.play()

	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback != null:
		var total_frames := int(SAMPLE_RATE * duration)
		var phase: float = 0.0
		for i in total_frames:
			var t := float(i) / float(total_frames)
			var freq := lerpf(start_freq, end_freq, t)
			var env := 1.0 - t
			var sample := sin(phase * TAU) * env
			phase += freq / SAMPLE_RATE
			playback.push_frame(Vector2(sample, sample))

	get_tree().create_timer(duration + 0.08).timeout.connect(player.queue_free)
