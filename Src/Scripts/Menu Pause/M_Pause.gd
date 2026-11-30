extends CanvasLayer

@export var anim: AnimationPlayer

var is_paused: bool = false
var is_transitioning: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	get_tree().paused = false
	if get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if is_transitioning:
		return
	if is_paused:
		resume_game()
	else:
		pause_game()
	get_viewport().set_input_as_handled()

func pause_game() -> void:
	if is_paused or is_transitioning:
		return
	is_transitioning = true
	is_paused = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await play_animation("in")
	get_tree().paused = true
	is_transitioning = false

func resume_game() -> void:
	if not is_paused or is_transitioning:
		return
	is_transitioning = true
	get_tree().paused = false
	$CanvasLayer.close_settings()
	await play_animation("out")
	is_paused = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	is_transitioning = false

func play_animation(animation_name: String) -> void:
	if is_instance_valid(anim) and anim.has_animation(animation_name):
		anim.play(animation_name)
		await anim.animation_finished

func _on_button_pressed() -> void:
	resume_game()

func _on_sair_jogo_pressed() -> void:
	if is_transitioning:
		return
	is_transitioning = true
	get_tree().paused = false
	is_paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$CanvasLayer.close_settings()
	await play_animation("fade")
	get_tree().quit()
