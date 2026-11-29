extends Label3D

var tempo: float = 0.0

func _process(delta: float) -> void:
	tempo += delta

	if tempo >= 0.5:
		text = "FPS: %d" % Engine.get_frames_per_second()
		tempo = 0.0
