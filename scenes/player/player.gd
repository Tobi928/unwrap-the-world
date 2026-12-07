extends CharacterBody3D
## Ego-Spieler: laufen, springen, umschauen. Linksklick laesst die Blase im Fadenkreuz platzen.

@export var walk_speed: float = 4.5
@export var jump_velocity: float = 4.2
@export var mouse_sensitivity: float = 0.0025
@export var reach: float = 3.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _hovered: Object = null


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("pop"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_try_pop()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	velocity.x = dir.x * walk_speed
	velocity.z = dir.z * walk_speed
	move_and_slide()
	_update_hover()


## Strahl aus der Kamera-Mitte: was liegt gerade im Fadenkreuz, und wo genau?
func _aim() -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


func _try_pop() -> void:
	var hit := _aim()
	if hit and hit.collider.has_method("pop_at"):
		hit.collider.pop_at(hit.position, -camera.global_basis.z)


## Die Blase im Fadenkreuz leuchtet leicht auf.
func _update_hover() -> void:
	var hit := _aim()
	var target: Object = hit.collider if hit else null
	if target != _hovered and is_instance_valid(_hovered) and _hovered.has_method("clear_hover"):
		_hovered.clear_hover()
	_hovered = target
	if target and target.has_method("hover_at"):
		target.hover_at(hit.position, -camera.global_basis.z)
