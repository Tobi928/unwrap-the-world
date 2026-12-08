extends StaticBody3D
## Der Muelleimer: hier landet die zerplatzte Folie.

@export var label_text := "MÜLL"

const RADIUS := 0.25
const HEIGHT := 0.6

var _body: MeshInstance3D


func _ready() -> void:
	_body = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = RADIUS
	cyl.bottom_radius = RADIUS * 0.85
	cyl.height = HEIGHT
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.35, 0.3)
	m.roughness = 0.6
	cyl.material = m
	_body.mesh = cyl
	_body.position.y = HEIGHT / 2.0
	add_child(_body)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	col.shape = shape
	col.position.y = HEIGHT / 2.0
	add_child(col)

	var label := Label3D.new()
	label.text = label_text
	label.position = Vector3(0, HEIGHT + 0.25, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.002
	label.outline_size = 10
	add_child(label)


func get_prompt() -> String:
	if GameState.carried > 0:
		return "E oder Klick: Folie wegwerfen"
	return "Mülleimer"


func interact() -> void:
	if GameState.carried == 0:
		return
	var n := GameState.drop_all()
	for k in n:
		get_tree().create_timer(k * 0.12).timeout.connect(_thud)
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3(1.1, 0.9, 1.1), 0.06)
	tw.tween_property(_body, "scale", Vector3.ONE, 0.12)


func on_click() -> void:
	interact()


func _thud() -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = PopSound.get_stream()
	p.pitch_scale = randf_range(0.25, 0.35)
	p.position = Vector3(0, HEIGHT, 0)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
