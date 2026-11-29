extends Camera3D
# CONFIGURAÇÕES

@export_category("Movimento")

@export var move_strength: float = 0.20
@export var side_strength: float = 0.15
@export var depth_strength: float = 0.08
@export var move_speed: float = 0.25


@export_category("Rotação")
@export var rotation_strength: float = 0.015
@export var rotation_speed: float = 0.20


@export_category("Suavidade")
@export var smoothness: float = 2.0

var time: float = 0.0

var base_position: Vector3
var base_rotation: Vector3

func _ready() -> void:
	base_position = position
	base_rotation = rotation

	process_mode = Node.PROCESS_MODE_ALWAYS

	# Evita que todas as ondas comecem exatamente juntas
	time = randf_range(0.0, 100.0)

# PROCESS

func _process(delta: float) -> void:
	time += delta * move_speed
	
# MOVIMENTO
	var vertical: float = (
		sin(time * 0.45)
		* move_strength
	)
	var horizontal: float = (
		sin(time * 0.32)
		* side_strength
	)
	var depth: float = (
		cos(time * 0.25)
		* depth_strength
	)
	var target_position: Vector3 = Vector3(
		base_position.x + horizontal,
		base_position.y + vertical,
		base_position.z + depth
	)
	position = position.lerp(
		target_position,
		delta * smoothness
	)
	var target_rotation: Vector3 = Vector3(
		base_rotation.x
			+ sin(time * 0.37)
			* rotation_strength,
		base_rotation.y
			+ cos(time * 0.28)
			* rotation_strength,
		base_rotation.z
			+ sin(time * 0.22)
			* rotation_strength
	)
	rotation = rotation.lerp(
		target_rotation,
		delta * smoothness
	)
