extends MeshInstance3D

@onready var lampada: OmniLight3D = $Luz

@export var base_energy: float = 3.5
@export var variacao: float = 3.5
@export var intervalo: float = 0.2

var tempo: float = 0.0


func _ready() -> void:
	# As lâmpadas fazem parte do grupo "optimized". Quando ficam ocultas
	# pela distância, não precisam atualizar a oscilação da luz.
	visibility_changed.connect(_sync_processing)
	_sync_processing()


func _sync_processing() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	if not is_instance_valid(lampada):
		set_process(false)
		return

	tempo += delta
	var intervalo_seguro: float = maxf(intervalo, 0.01)
	if tempo < intervalo_seguro:
		return

	# Mantém o ritmo de oscilação sem executar mudanças desnecessárias.
	tempo = fmod(tempo, intervalo_seguro)
	lampada.light_energy = base_energy + randf_range(0.0, variacao)
