extends ColorRect

@onready var Anim: AnimationPlayer = $AnimationPlayer

@export var NexCene : PackedScene

func _ready() -> void:
	Anim.play("iniciar")
	await Anim.animation_finished
	

func _on_video_stream_player_finished() -> void:
	Anim.play("fade")
	await Anim.animation_finished
	get_tree().change_scene_to_packed(NexCene)

func _on_button_pressed() -> void:
	Anim.play("fade")
	await Anim.animation_finished
	get_tree().change_scene_to_packed(NexCene)
