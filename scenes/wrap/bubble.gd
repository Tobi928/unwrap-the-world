extends StaticBody3D
## Eine einzelne Blase. pop() wird vom Spieler aufgerufen.

signal popped(bubble: Node3D)

@export var value: int = 1
@export var radius: float = 0.045

const COLOR_FULL := Color(0.80, 0.93, 1.0, 0.55)
const COLOR_HOVER := Color(0.95, 1.0, 1.0, 0.75)
const COLOR_FLAT := Color(0.70, 0.78, 0.85, 0.35)

var is_popped := false

var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _hovered := false


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = COLOR_FULL
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.roughness = 0.08
	_mat.metallic_specular = 0.9
	_mat.rim_enabled = true
	_mat.rim = 0.6

	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	sphere.material = _mat

	_mesh = MeshInstance3D.new()
	_mesh.mesh = sphere
	_mesh.scale = Vector3(1, 0.55, 1)
	add_child(_mesh)

	var shape := CollisionShape3D.new()
	var col := SphereShape3D.new()
	col.radius = radius
	shape.shape = col
	add_child(shape)


func set_hovered(on: bool) -> void:
	if is_popped or on == _hovered:
		return
	_hovered = on
	_mat.albedo_color = COLOR_HOVER if on else COLOR_FULL


func pop() -> void:
	if is_popped:
		return
	is_popped = true
	_hovered = false
	GameState.add_plopps(value)
	_play_sound()
	_spawn_particles()

	# Quetschen: kurz breiter werden, dann flach zusammenfallen.
	_mat.albedo_color = COLOR_FLAT
	var tw := create_tween()
	tw.tween_property(_mesh, "scale", Vector3(1.25, 0.3, 1.25), 0.04)
	tw.tween_property(_mesh, "scale", Vector3(1.05, 0.08, 1.05), 0.08)
	popped.emit(self)


## Fuer das Nachfuellen: Blase wieder aufblasen.
func refill(delay: float = 0.0) -> void:
	is_popped = false
	_mat.albedo_color = COLOR_FULL
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(_mesh, "scale", Vector3(1.1, 0.62, 1.1), 0.12)
	tw.tween_property(_mesh, "scale", Vector3(1, 0.55, 1), 0.06)


func _play_sound() -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = PopSound.get_stream()
	p.pitch_scale = randf_range(0.8, 1.25)
	p.volume_db = randf_range(-3.0, 0.0)
	p.unit_size = 2.0
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _spawn_particles() -> void:
	var parts := CPUParticles3D.new()
	parts.one_shot = true
	parts.explosiveness = 1.0
	parts.amount = 10
	parts.lifetime = 0.35
	parts.direction = Vector3.UP
	parts.spread = 70.0
	parts.initial_velocity_min = 0.4
	parts.initial_velocity_max = 0.9
	parts.gravity = Vector3(0, -3.0, 0)
	parts.scale_amount_min = 0.5
	parts.scale_amount_max = 1.0
	var dot := SphereMesh.new()
	dot.radius = 0.006
	dot.height = 0.012
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.9)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot.material = m
	parts.mesh = dot
	add_child(parts)
	parts.emitting = true
	get_tree().create_timer(1.0).timeout.connect(parts.queue_free)
