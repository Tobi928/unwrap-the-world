extends StaticBody3D
## Die Werkbank: hier werden Plopps gegen Upgrades getauscht.

const SIZE := Vector3(0.6, 0.9, 1.4)


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = SIZE
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.34, 0.26)
	box.material = m
	mi.mesh = box
	mi.position.y = SIZE.y / 2.0
	add_child(mi)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = SIZE
	col.shape = shape
	col.position.y = SIZE.y / 2.0
	add_child(col)

	var label := Label3D.new()
	label.text = "WERKBANK"
	label.position = Vector3(0, SIZE.y + 0.35, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.pixel_size = 0.002
	label.outline_size = 12
	add_child(label)


func get_prompt() -> String:
	return "E oder Klick: Werkbank öffnen"


func interact() -> void:
	GameState.toggle_panel("shop")


func on_click() -> void:
	GameState.toggle_panel("shop")
