extends StaticBody3D
## Das Paket an "Die Erde". Erst das Klebeband aufreissen, dann klappt es auf.

signal opened
signal pull_requested

var table_full := false   ## true, solange noch Folie auf dem Tisch liegt (setzt der Raum)

@export var size := Vector3(0.45, 0.13, 0.55)   ## flacher Karton, darin die Rolle
@export var start_open := false                  ## im Lager kommt der Karton schon offen an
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
	_body = _mesh_box(size - Vector3(0, 0.002, 0), Vector3(0, size.y / 2.0, 0), COLOR_BOX)
	add_child(_body)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position.y = size.y / 2.0
	add_child(col)

	_flap_front = _make_flap(size.z / 2.0, -1.0)
	_flap_back = _make_flap(-size.z / 2.0, 1.0)

	_tape = _mesh_box(Vector3(size.x + 0.02, 0.006, 0.05), Vector3(0, size.y + 0.004, 0), COLOR_TAPE)
	add_child(_tape)

	var label := Label3D.new()
	label.text = "AN: DIE ERDE\nZerbrechlich"
	label.position = Vector3(0, size.y / 2.0, size.z / 2.0 + 0.003)
	label.pixel_size = 0.0006 * size.x / 0.45
	label.font_size = 40
	label.modulate = Color(0.15, 0.1, 0.05)
	add_child(label)

	if start_open:
		call_deferred("_open_instant")


func _open_instant() -> void:
	is_open = true
	GameState.box_opened = true
	_tape.visible = false
	_add_roll()
	_flap_front.rotation.x = deg_to_rad(115)
	_flap_back.rotation.x = deg_to_rad(-115)
	opened.emit()


## Eine Deckelklappe, die an der Kante (z) haengt und nach innen (sign) reicht.
func _make_flap(edge_z: float, sign: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0, size.y, edge_z)
	add_child(pivot)
	var flap := _mesh_box(Vector3(size.x, 0.006, size.z / 2.0), Vector3(0, 0, sign * size.z / 4.0), COLOR_FLAP)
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
	if GameState.door_unlocked and GameState.chapter == 1 and is_open:
		if table_full:
			return "Erst alles platzen lassen und abreißen, dann E: Karton mitnehmen"
		return "E: Karton hochheben und ins Lager bringen"
	if is_open:
		if table_full:
			return "Erst alles platzen lassen und abreißen"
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
	GameState.box_opened = true
	_tape.visible = false
	_add_roll()
	var tw := create_tween().set_parallel()
	tw.tween_property(_flap_front, "rotation:x", deg_to_rad(115), 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_flap_back, "rotation:x", deg_to_rad(-115), 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	opened.emit()


## Umzug: den Karton hochheben (nur wenn die Tuer zum Lager offen ist und der Tisch leer).
func interact() -> void:
	if not (GameState.door_unlocked and GameState.chapter == 1 and is_open) or table_full:
		return
	GameState.set_carrying_box(true)
	visible = false
	collision_layer = 0
	for c in get_parent().get_children():
		if c.name == "Drape":
			c.visible = false


## Die Rolle Folie schaut oben aus dem offenen Karton.
func _add_roll() -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.09 * size.x / 0.45
	cyl.bottom_radius = 0.09 * size.x / 0.45
	cyl.height = size.z - 0.06
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.95, 1.0, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.3
	cyl.material = m
	var roll := MeshInstance3D.new()
	roll.name = "Roll"
	roll.mesh = cyl
	roll.rotation_degrees = Vector3(90, 0, 0)
	roll.position = Vector3(0.02, size.y * 0.7, 0)
	add_child(roll)


## Linke Oberkante: hier haengt die Folie ueber den Rand (Weltkoordinaten).
func rim_position() -> Vector3:
	return to_global(Vector3(-size.x / 2.0, size.y, 0))


## Linke Unterkante: hier beginnt die Bahn auf dem Tisch.
func foot_position() -> Vector3:
	return to_global(Vector3(-size.x / 2.0, 0, 0))


func _play_rip() -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = PopSound.get_stream()
	p.pitch_scale = randf_range(0.35, 0.5)
	p.position = Vector3(0, size.y, 0)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
