extends StaticBody3D
## Die Tuer zum Lager. Erst verschlossen, nach dem Umzugsbescheid offen.

const SIZE := Vector3(1.0, 2.1, 0.08)

var _sign: MeshInstance3D
var _sign_mat := StandardMaterial3D.new()


func _ready() -> void:
	var door := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = SIZE
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.5, 0.55)
	box.material = m
	door.mesh = box
	door.position.y = SIZE.y / 2.0
	add_child(door)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = SIZE
	col.shape = shape
	col.position.y = SIZE.y / 2.0
	add_child(col)

	_sign = MeshInstance3D.new()
	var lamp := BoxMesh.new()
	lamp.size = Vector3(0.12, 0.06, 0.02)
	_sign_mat.emission_enabled = true
	lamp.material = _sign_mat
	_sign.mesh = lamp
	_sign.position = Vector3(0, SIZE.y + 0.12, -0.05)
	add_child(_sign)

	var label := Label3D.new()
	label.text = "LAGER\nTür B · Zutritt nur für Personal"
	label.position = Vector3(0, 1.6, -SIZE.z / 2.0 - 0.005)
	label.rotation_degrees.y = 180
	label.pixel_size = 0.0012
	label.font_size = 48
	label.modulate = Color(0.95, 0.95, 0.95)
	label.outline_size = 8
	add_child(label)
	_update_lamp()


func _process(_delta: float) -> void:
	_update_lamp()


func _update_lamp() -> void:
	var c := Color(0.2, 1.0, 0.3) if GameState.door_unlocked else Color(1.0, 0.2, 0.15)
	_sign_mat.albedo_color = c
	_sign_mat.emission = c


func get_prompt() -> String:
	if not GameState.door_unlocked:
		return "Abgeschlossen"
	if not GameState.carrying_box:
		return "Nimm erst den Karton mit (E am Karton)"
	return "E: Mit dem Karton ins Lager"


func interact() -> void:
	if GameState.door_unlocked and GameState.carrying_box:
		GameState.go_to_chapter(2)


func on_click() -> void:
	interact()
