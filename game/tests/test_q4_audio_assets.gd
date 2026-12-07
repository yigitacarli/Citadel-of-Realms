extends Node

const AUDIO_DIR := "res://assets/audio/"
const MUSIC := "music_boss.wav"
const ASSETS: Array[String] = [
	"shield_clang.wav", "catapult_launch.wav", "combo_chime.wav",
	"wave_horn.wav", "boss_roar.wav", "card_reroll.wav", MUSIC,
]


func _ready() -> void:
	var failed: int = 0
	for filename in ASSETS:
		if not _check_asset(filename):
			failed += 1
	print("Q4 audio assets: %d passed, %d failed" % [ASSETS.size() - failed, failed])
	get_tree().quit(0 if failed == 0 else 1)


func _check_asset(filename: String) -> bool:
	var stream := ResourceLoader.load(AUDIO_DIR + filename, "AudioStreamWAV") as AudioStreamWAV
	if stream == null or stream.data.is_empty():
		push_error("%s did not load as a populated WAV stream" % filename)
		return false
	if stream.mix_rate != 44100 or stream.format != AudioStreamWAV.FORMAT_16_BITS:
		push_error("%s is not a 44.1 kHz, 16-bit PCM stream" % filename)
		return false

	var duration: float = stream.get_length()
	if filename == MUSIC:
		var frames: int = roundi(duration * stream.mix_rate)
		if not stream.stereo or duration < 20.0 or duration > 35.0:
			push_error("Boss music must be a 20–35 second stereo stream")
			return false
		if stream.loop_mode != AudioStreamWAV.LOOP_FORWARD or stream.loop_begin != 0 or stream.loop_end != frames - 1:
			push_error("Boss music must loop forward from frame 0 to the guard frame, got %d–%d of %d frames" % [stream.loop_begin, stream.loop_end, frames])
			return false
		var pcm: PackedByteArray = stream.data
		var guard: int = stream.loop_end * 4
		if pcm.decode_s16(guard) != pcm.decode_s16(0) or pcm.decode_s16(guard + 2) != pcm.decode_s16(2):
			push_error("Boss music guard frame must match the first stereo frame")
			return false
	elif duration <= 0.0 or duration > 2.0 or stream.loop_mode != AudioStreamWAV.LOOP_DISABLED:
		push_error("%s must be a short one-shot stream" % filename)
		return false
	return true
