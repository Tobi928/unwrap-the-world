extends CharacterBody3D
## Ego-Spieler: laufen, springen, umschauen.
## Linksklick wirkt auf das, was im Fadenkreuz liegt (Blasen, Karton), E benutzt Dinge (Werkbank).

@export var walk_speed: float = 4.5
@export var jump_velocity: float = 4.2
@export var mouse_sensitivity: float = 0.0025
@export var reach: float = 3.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _hovered: Object = null
var _hold_timer := 0.0
var hammer_ready_in := 0.0


var _rolls: Node3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_rolls()
	GameState.carried_changed.connect(_on_carried_changed)


## Aufgerollte Folie unten rechts im Bild, eine Rolle pro getragenem Stueck.
func _build_rolls() -> void:
	_rolls = Node3D.new()
	_rolls.position = Vector3(0.32, -0.3, -0.6)
	_rolls.rotation_degrees = Vector3(0, 25, 0)
	camera.add_child(_rolls)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.035
	cyl.bottom_radius = 0.035
	cyl.height = 0.2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.95, 1.0, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.3
	cyl.material = m
	for k in 4:
		var roll := MeshInstance3D.new()
		roll.mesh = cyl
		roll.rotation_degrees = Vector3(0, 0, 90)
		roll.position = Vector3(0, k * 0.075, 0)
		roll.visible = false
		_rolls.add_child(roll)


func _on_carried_changed(count: int, _capacity: int) -> void:
	for k in _rolls.get_child_count():
		_rolls.get_child(k).visible = k < count


func _unhandled_input(event: InputEvent) -> void:
	if GameState.shop_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("release_mouse"):
			GameState.toggle_shop()
		return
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
			_click()
			_hold_timer = 0.0
	elif event.is_action_pressed("gadget"):
		_swing_hammer()
	elif event.is_action_pressed("interact"):
		var hit := _aim()
		if hit and hit.collider.has_method("interact"):
			hit.collider.interact()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump") and not GameState.shop_open:
		velocity.y = jump_velocity

	var input := Vector2.ZERO
	if not GameState.shop_open:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	velocity.x = dir.x * walk_speed
	velocity.z = dir.z * walk_speed
	move_and_slide()

	_update_hover()
	_update_hold(delta)
	hammer_ready_in = maxf(0.0, hammer_ready_in - delta)


## Gadget "Plopp-Hammer": alles im Umkreis des Fadenkreuzes platzt.
func _swing_hammer() -> void:
	if GameState.level("pop_hammer") == 0 or hammer_ready_in > 0.0:
		return
	var hit := _aim()
	if not hit or not hit.collider.has_method("pop_in_radius"):
		return
	hammer_ready_in = GameState.hammer_cooldown()
	hit.collider.pop_in_radius(hit.position, GameState.hammer_radius())
	var tw := create_tween()
	tw.tween_property(camera, "position:y", -0.04, 0.05)
	tw.tween_property(camera, "position:y", 0.0, 0.12)


## Strahl aus der Kamera-Mitte: was liegt gerade im Fadenkreuz, und wo genau?
func _aim() -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


func _click() -> void:
	var hit := _aim()
	if not hit:
		return
	if hit.collider.has_method("pop_at"):
		hit.collider.pop_at(hit.position, -camera.global_basis.z)
	elif hit.collider.has_method("on_click"):
		hit.collider.on_click()


## Upgrade "Dauerdruecken": gedrueckt halten platzt automatisch.
func _update_hold(delta: float) -> void:
	var rate := GameState.hold_rate()
	if rate <= 0.0 or GameState.shop_open or not Input.is_action_pressed("pop") \
			or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	_hold_timer += delta
	if _hold_timer >= 1.0 / rate:
		_hold_timer = 0.0
		var hit := _aim()
		if hit and hit.collider.has_method("pop_at"):
			hit.collider.pop_at(hit.position, -camera.global_basis.z)


## Blase im Fadenkreuz leuchtet auf, und unten erscheint ein Hinweis.
func _update_hover() -> void:
	var hit := _aim()
	var target: Object = hit.collider if hit else null
	if target != _hovered and is_instance_valid(_hovered) and _hovered.has_method("clear_hover"):
		_hovered.clear_hover()
	_hovered = target
	if target and target.has_method("hover_at"):
		target.hover_at(hit.position, -camera.global_basis.z)
	var prompt := ""
	if target and target.has_method("get_prompt") and not GameState.shop_open:
		prompt = target.get_prompt()
	GameState.set_prompt(prompt)
