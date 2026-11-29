extends AudioStreamPlayer2D

@export var musicas: Array[AudioStream] = []
@export var continuar_ao_terminar: bool = true

var playlist: Array[AudioStream] = []
var indice_atual: int = -1


func _ready() -> void:
	atualizar_playlist()

	if continuar_ao_terminar and not finished.is_connected(tocar_musica_aleatoria):
		finished.connect(tocar_musica_aleatoria)

	tocar_musica_aleatoria()


func atualizar_playlist() -> void:
	playlist.clear()
	indice_atual = -1

	for musica: AudioStream in musicas:
		if musica != null:
			playlist.append(musica)


func tocar_musica_aleatoria() -> void:
	var total: int = playlist.size()

	if total == 0:
		push_warning("Nenhuma música válida em: " + name)
		return

	var indice: int = 0

	if total > 1:
		if indice_atual < 0:
			indice = randi_range(0, total - 1)
		else:
			indice = randi_range(0, total - 2)

			if indice >= indice_atual:
				indice += 1

	indice_atual = indice
	stream = playlist[indice]
	play()
