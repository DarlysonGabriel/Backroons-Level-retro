
extends StaticBody3D

@export var item_id: String = "bateria"
@export var item_name: String = "Bateria"
@export var audio: AudioStreamPlayer2D

@export_group("Detecção de silêncio")
@export var silence_threshold_db: float = -45.0
@export_range(0.1, 2.0, 0.05) var silence_duration: float = 0.4
@export_range(0.01, 0.2, 0.01) var check_interval: float = 0.05
@export_range(1.0, 120.0, 1.0) var max_wait_seconds: float = 30.0

var collected: bool = false


func interact() -> void:
	if collected:
		return

	collected = true
	collision_layer = 0
	collision_mask = 0

	if is_instance_valid(audio) and audio.stream != null:
		audio.play()
		await _wait_until_audio_is_silent()

	print("PEGOU: ", item_name)
	$"..".queue_free()
	queue_free()


func _wait_until_audio_is_silent() -> void:
	var bus_index := AudioServer.get_bus_index(audio.bus)

	if bus_index == -1:
		push_warning("Barramento de áudio não encontrado.")
		await audio.finished
		return

	var analyzer_index := -1

	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		if AudioServer.get_bus_effect(bus_index, i) is AudioEffectSpectrumAnalyzer:
			analyzer_index = i
			break

	if analyzer_index == -1:
		push_warning("Adicione AudioEffectSpectrumAnalyzer ao barramento do áudio.")
		await audio.finished
		return

	var analyzer := AudioServer.get_bus_effect_instance(
		bus_index, analyzer_index
	) as AudioEffectSpectrumAnalyzerInstance

	if analyzer == null:
		await audio.finished
		return

	var heard_audio := false
	var silence_timer := 0.0
	var elapsed := 0.0

	while elapsed < max_wait_seconds:
		await get_tree().create_timer(check_interval).timeout
		elapsed += check_interval

		if not is_instance_valid(audio):
			return

		var magnitude := analyzer.get_magnitude_for_frequency_range(
			20.0, 20000.0
		)

		var level_db := linear_to_db(maxf(magnitude.x, magnitude.y))

		if level_db > silence_threshold_db:
			heard_audio = true
			silence_timer = 0.0
		elif heard_audio:
			silence_timer += check_interval

			if silence_timer >= silence_duration:
				return

		if not audio.playing and not heard_audio:
			return
