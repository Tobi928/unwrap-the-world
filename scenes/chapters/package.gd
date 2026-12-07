extends StaticBody3D
## Das Paket an "Die Erde". Erst das Klebeband aufreissen, dann klappt es auf.

signal opened
signal pull_requested

var table_full := false   ## wird vom Raum gesetzt

const SIZE := Vector3(0.4, 0.3, 0.3)
const COLOR_BOX := Color(0.72, 0.56, 0.36)
const COLOR_FLAP := Color(0.68, 0.52, 0.33)
const COLOR_TAPE := Color(0.85, 0.78, 0.6)
const TAPE_PULLS := 3

var is_open := false
var _pulls_left := TAPE_PULLS
var _tape: MeshInstance3D
var _flap_front: Node3D
var _flap_back: Node3D
var _body: MeshInstance3D


func _ready() -> void:
	_body = _mesh_box(SIZE - Vector3(0, 0.002, 0), Vector3(0, SIZE.y / 2.0, 0), COLOR_BOX)
	add_child(_body)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = SIZE
	col.shape = shape
	col.position.y = SIZE.y / 2.0
	add_child(col)

	_flap_front = _make_flap(SIZE.z / 2.0, -1.0)
	_flap_back = _make_flap(-SIZE.z / 2.0, 1.0)

	_tape = _mesh_box(Vector3(SIZE.x + 0.02, 0.006, 0.05), Vector3(0, SIZE.y + 0.004, 0), COLOR_TAPE)
	add_child(_tape)

	var label := Label3D.new()
	label.text = "AN: DIE ERDE\nZerbrechlich"
	label.position = Vector3(0, SIZE.y / 2.0, SIZE.z / 2.0 + 0.003)
	label.pixel_size = 0.0008
	label.font_size = 48
	label.modulate = Color(0.15, 0.1, 0.05)
	add_child(label)


## Eine Deckelklappe, die an der Kante (z) haengt und nach innen (sign) reicht.
func _make_flap(edge_z: float, sign: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0, SIZE.y, edge_z)
	add_child(pivot)
	var flap := _mesh_box(Vector3(SIZE.x, 0.006, SIZE.z / 2.0), Vector3(0, 0, sign * SIZE.z / 4.0), COLOR_FLAP)
	pivot.add_child(flap)
	return pivot


func _mesh_box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	box.material = m
	mi.mesh = box
	mi.position = pos
	return mi


func get_prompt() -> String:
	if is_open:
		if table_full:
			return "Tisch voll: erst alte Folie wegbringen"
		return "Klick: Folie herausziehen"
	return "Klick: Klebeband aufreißen (%d)" % _pulls_left


func on_click() -> void:
	if is_open:
		if not table_full:
			_play_rip()
			pull_requested.emit()
		return
	_pulls_left -= 1
	_play_rip()
	# Karton wackelt, Klebeband wird kuerzer.
	var tw := create_tween()
	tw.tween_property(_body, "rotation:z", deg_to_rad(4), 0.04)
	tw.tween_property(_body, "rotation:z", deg_to_rad(-3), 0.06)
	tw.tween_property(_body, "rotation:z", 0.0, 0.05)
	_tape.scale.x = float(_pulls_left) / TAPE_PULLS
	if _pulls_left <= 0:
		_open()


func _open() -> void:
	is_open = true
	_tape.visible = false
	var tw := create_tween().set_parallel()
	tw.tween_property(_flap_front, "rotation:x", deg_to_rad(115), 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_flap_back, "rotation:x", deg_to_rad(-115), 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	opened.emit()


## Wo die Folie herauskommt (Weltkoordinaten).
func mouth_position() -> Vector3:
	return to_global(Vector3(0, SIZE.y, 0))


func _play_rip() -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = PopSound.get_stream()
	p.pitch_scale = randf_range(0.35, 0.5)
	p.position = Vector3(0, SIZE.y, 0)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
