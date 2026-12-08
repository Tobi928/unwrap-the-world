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
var _carried_box: Node3D
var _stomp_timer := 0.0
var _was_on_floor := true
var _fall_speed := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	collision_mask = 1   # Folie liegt auf Ebene 2: man laeuft darueber, statt daran haengen zu bleiben
	_build_rolls()
	_build_carried_box()
	GameState.carried_changed.connect(_on_carried_changed)
	GameState.box_carry_changed.connect(func(on: bool): _carried_box.visible = on)


## Der Karton vor der Brust, wenn man ihn ins Lager traegt.
func _build_carried_box() -> void:
	_carried_box = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.45, 0.2, 0.4)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.56, 0.36)
	m.roughness = 0.9
	b.material = m
	_carried_box.mesh = b
	_carried_box.position = Vector3(0, -0.42, -0.55)
	_carried_box.rotation_degrees = Vector3(10, 0, 0)
	_carried_box.visible = GameState.carrying_box
	camera.add_child(_carried_box)
	var label := Label3D.new()
	label.text = "AN: DIE ERDE"
	label.pixel_size = 0.0007
	label.font_size = 40
	label.modulate = Color(0.15, 0.1, 0.05)
	label.position = Vector3(0, 0.0, 0.201)
	_carried_box.add_child(label)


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
	if GameState.ui_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("release_mouse"):
			GameState.close_panel()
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
	elif Input.is_action_just_pressed("jump") and not GameState.ui_open:
		velocity.y = jump_velocity

	var input := Vector2.ZERO
	if not GameState.ui_open:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	velocity.x = dir.x * walk_speed
	velocity.z = dir.z * walk_speed
	var fall := velocity.y
	move_and_slide()
	_update_stomp(delta, input != Vector2.ZERO, fall)

	_update_hover()
	_update_hold(delta)
	hammer_ready_in = maxf(0.0, hammer_ready_in - delta)


## Gadget "Stampfstiefel": beim Laufen ueber Folie platzt es unter den Fuessen, Landen platzt viel.
func _update_stomp(delta: float, moving: bool, fall_speed: float) -> void:
	var on_floor := is_on_floor()
	var landed := on_floor and not _was_on_floor and fall_speed < -2.0
	_was_on_floor = on_floor
	if GameState.level("stomp_boots") == 0:
		return
	if landed:
		_stomp_at(GameState.stomp_radius_land())
		var tw := create_tween()
		tw.tween_property(camera, "position:y", -0.06, 0.06)
		tw.tween_property(camera, "position:y", 0.0, 0.18)
		return
	if not (on_floor and moving):
		_stomp_timer = 0.0
		return
	_stomp_timer += delta
	if _stomp_timer >= 0.08:
		_stomp_timer = 0.0
		_stomp_at(GameState.stomp_radius_walk())


func _stomp_at(radius: float) -> void:
	var from := global_position + Vector3.UP * 0.3
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.6, 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("pop_in_radius"):
		hit.collider.pop_in_radius(hit.position, radius)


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
	if rate <= 0.0 or GameState.ui_open or not Input.is_action_pressed("pop") \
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
	if target and target.has_method("get_prompt") and not GameState.ui_open:
		prompt = target.get_prompt()
	GameState.set_prompt(prompt)
