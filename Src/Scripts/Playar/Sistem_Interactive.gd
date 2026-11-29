extends ShapeCast3D

@export var interaction_distance: float = 3.0

func _ready() -> void:
	target_position = Vector3(0.0, 0.0, -interaction_distance)
	enabled = true
	collide_with_areas = true
	collide_with_bodies = true


func _physics_process(_delta: float) -> void:
	if not Input.is_action_just_pressed("interact"):
		return

	force_shapecast_update()

	if not is_colliding():
		return

	for i in range(get_collision_count()):
		var object: Object = get_collider(i)

		while object is Node:
			if object.has_method("interact"):
				object.interact()
				return

			object = object.get_parent()
