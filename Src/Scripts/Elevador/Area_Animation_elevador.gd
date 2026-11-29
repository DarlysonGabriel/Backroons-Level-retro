extends Area3D

@onready var elevador: AnimationPlayer = $"..".get_node_or_null("AnimationPlayer")
@onready var playar: Node3D = $"../../player"
@export var elevador_ativado: bool
@export var estado_de_animação: bool
@export var audio: AudioStreamPlayer2D


func _on_body_entered(_body: Node3D) -> void:
	if _body == playar and elevador_ativado:
		estado_de_animação = true
		_set_state_animation_elevador()


func _on_body_exited(_body: Node3D) -> void:
	if _body == playar and elevador_ativado:
		estado_de_animação = false
		_set_state_animation_elevador()


func _set_state_animation_elevador() -> void:
	if not is_instance_valid(elevador):
		push_warning("Elevador: AnimationPlayer não encontrado.")
		return

	if estado_de_animação:
		elevador.play("IN")
	else:
		elevador.play("OUT")

	if is_instance_valid(audio):
		audio.play()
	else:
		push_warning("Elevador: associe o AudioStreamPlayer2D no Inspector.")
