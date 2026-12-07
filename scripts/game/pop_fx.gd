class_name PopFX
extends RefCounted
## Sound und Partikel fuer eine platzende Blase.

static var _dot_mesh: SphereMesh


static func play(parent: Node3D, world_pos: Vector3) -> void:
	_sound(parent, world_pos)
	_particles(parent, world_pos)


static func _sound(parent: Node3D, world_pos: Vector3) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = PopSound.get_stream()
	p.pitch_scale = randf_range(0.8, 1.25)
	p.volume_db = randf_range(-3.0, 0.0)
	p.unit_size = 2.0
	p.position = parent.to_local(world_pos)
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


static func _particles(parent: Node3D, world_pos: Vector3) -> void:
	if _dot_mesh == null:
		_dot_mesh = SphereMesh.new()
		_dot_mesh.radius = 0.004
		_dot_mesh.height = 0.008
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 1, 1, 0.9)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dot_mesh.material = m
	var parts := CPUParticles3D.new()
	parts.one_shot = true
	parts.explosiveness = 1.0
	parts.amount = 8
	parts.lifetime = 0.35
	parts.direction = Vector3.UP
	parts.spread = 70.0
	parts.initial_velocity_min = 0.3
	parts.initial_velocity_max = 0.8
	parts.gravity = Vector3(0, -3.0, 0)
	parts.mesh = _dot_mesh
	# Position VOR dem Einfuegen setzen: sonst starten die Partikel kurz am Ursprung des Bogens.
	parts.position = parent.to_local(world_pos)
	parts.local_coords = true
	parent.add_child(parts)
	parts.emitting = true
	parent.get_tree().create_timer(1.0).timeout.connect(parts.queue_free)
