
extends Node3D

@export_category("Interface")
@export var player: NodePath

@export_category("Áudios")
@export var dialog_voices: Array[AudioStream] = []

var _dialog_screen: DIalogScreen


var _dialog_data: Dictionary = {
	0: {
		"title": "ASINC",
		"dialog": "Unidade 04, responda."
	},

	1: {
		"title": "Funcionário",
		"dialog": "Estou ouvindo. Qual é a situação?"
	},

	2: {
		"title": "ASINC",
		"dialog": "Detectamos uma anomalia no setor. Investigue."
	}
}


func _ready() -> void:
	_connect_dialog()
	start_dialog()


func _connect_dialog() -> void:
	var player_node = get_node_or_null(player)

	if player_node == null:
		push_error("Player não encontrado.")
		return

	_dialog_screen = player_node.find_child(
		"DialogScreen",
		true,
		false
	) as DIalogScreen

	if _dialog_screen == null:
		push_error("DialogScreen não encontrado dentro do Player.")
		return

	_dialog_screen.dialog_voices = dialog_voices


func start_dialog() -> void:
	if _dialog_screen == null:
		push_error("A interface de diálogo não está conectada.")
		return

	_dialog_screen.data = _dialog_data
	_dialog_screen.start_dialog()
