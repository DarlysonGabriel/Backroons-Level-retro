extends StaticBody3D

@export_file("*.tscn") var next_scene: String

@export var playar : CharacterBody3D

func interact() -> void:
	var _pause : CanvasLayer = playar.get_node_or_null("Pivohorizontal/Camera3D/menu_pause")
	var _anim : AnimationPlayer = playar.get_node_or_null("Pivohorizontal/Camera3D/UI/HUD_2D/AnimationPlayer")
	
	if next_scene.is_empty():
		print("Nenhuma fase configurada no elevador.")
		return

	_pause.visible = true
	_anim.play("fade")
	await _anim.animation_finished
	get_tree().change_scene_to_file(next_scene)
