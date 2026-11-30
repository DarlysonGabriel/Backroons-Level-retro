extends Control
class_name DIalogScreen

@export_category("Configuração do diálogo")
@export var typing_speed: float = 0.035

@export_category("Áudios das falas")
@export var dialog_voices: Array[AudioStream] = []

@onready var name_label: Label = $Background/HBox/VBox/Name
@onready var dialog_label: RichTextLabel = $Background/HBox/VBox/Dialog
@onready var voice_player: AudioStreamPlayer = $SFX

var data: Dictionary = {}

var _id: int = 0
var _current_dialog: Dictionary = {}
var _typing: bool = false
var _typing_timer: float = 0.0
var _visible_characters: int = 0

func _ready() -> void:
	visible = false
	dialog_label.visible_characters = 0


func _process(delta: float) -> void:
	if not _typing:
		return

	_typing_timer += delta

	if _typing_timer >= typing_speed:
		_typing_timer = 0.0
		_visible_characters += 1

		dialog_label.visible_characters = _visible_characters

		if _visible_characters >= dialog_label.get_total_character_count():
			_typing = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pular_dialogo") and not event.is_echo():
		if _typing:
			_finish_typing()
		else:
			_next_dialog()

		get_viewport().set_input_as_handled()


func start_dialog() -> void:
	_id = 0
	visible = true
	_show_dialog()


func _show_dialog() -> void:
	if not data.has(_id):
		_typing = false
		voice_player.stop()
		visible = false
		return

	_current_dialog = data[_id]

	name_label.text = str(_current_dialog.get("title", ""))
	dialog_label.text = str(_current_dialog.get("dialog", ""))

	dialog_label.visible_characters = 0

	_visible_characters = 0
	_typing_timer = 0.0
	_typing = true

	_play_voice()


func _play_voice() -> void:
	voice_player.stop()
	voice_player.stream = null

	var voice: AudioStream = _current_dialog.get("voice") as AudioStream

	# Primeiro: áudio definido diretamente no Dictionary.
	# Segundo: áudio definido pelo Inspector.
	if voice == null and _id < dialog_voices.size():
		voice = dialog_voices[_id]

	if voice != null:
		voice_player.stream = voice
		voice_player.play()


func _finish_typing() -> void:
	_typing = false
	dialog_label.visible_characters = -1


func _next_dialog() -> void:
	_id += 1
	_show_dialog()
