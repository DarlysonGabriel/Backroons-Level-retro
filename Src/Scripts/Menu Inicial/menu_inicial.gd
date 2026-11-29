extends Control


@onready var animation_player: AnimationPlayer = $AnimationPlayer

@export var NexCene : PackedScene

func _ready() -> void:
	animation_player.play("iniciar")
	await animation_player.animation_finished

func _on_sair_pressed() -> void:
	animation_player.play("fade")
	await animation_player.animation_finished
	get_tree().quit(0)


func _on_play_pressed() -> void:
	animation_player.play("fade")
	await  animation_player.animation_finished
	get_tree().change_scene_to_packed(NexCene)
