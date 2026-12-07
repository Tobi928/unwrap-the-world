extends Node3D
## Kapitel 1: Das Buero der Retourenabteilung.
## Der Raum besteht vorerst aus einfachen Kloetzen (Platzhalter fuer spaetere Modelle).

const WrapSheetScript := preload("res://scenes/wrap/wrap_sheet.gd")
const PackageScript := preload("res://scenes/chapters/package.gd")
const WorkbenchScript := preload("res://scenes/chapters/workbench.gd")
const ShopScript := preload("res://scenes/ui/shop.gd")

const DESK_TOP_Y := 0.75

const ROOM_SIZE := Vector3(8.0, 3.0, 8.0)
const WALL := 0.2

const COLOR_FLOOR := Color(0.36, 0.33, 0.30)
const COLOR_WALL := Color(0.78, 0.76, 0.70)
const COLOR_DESK := Color(0.55, 0.40, 0.26)

var package: StaticBody3D


func _ready() -> void:
	_build_room()
	_build_desk()
	_build_window_light()
	_build_workbench()
	var shop := CanvasLayer.new()
	shop.set_script(ShopScript)
	add_child(shop)
	GameState.upgrade_bought.connect(_on_upgrade_bought)


func _build_workbench() -> void:
	var bench := StaticBody3D.new()
	bench.set_script(WorkbenchScript)
	bench.name = "Workbench"
	bench.position = Vector3(-3.5, 0, -0.5)
	add_child(bench)


## Karton offen: der erste Bogen quillt heraus und legt sich auf den Tisch.
func _on_package_opened() -> void:
	_spawn_sheet("WrapSheet", Vector2(0.6, 0.45), Vector3(-0.3, DESK_TOP_Y, -1.95))


func _on_upgrade_bought(id: String, _level: int) -> void:
	if id == "more_wrap":
		_spawn_sheet("FloorSheet", Vector2(1.7, 1.7), Vector3(2.3, 0.0, -0.3), 1.2)


func _spawn_sheet(node_name: String, size: Vector2, pos: Vector3, duration := 0.7) -> void:
	var sheet := StaticBody3D.new()
	sheet.set_script(WrapSheetScript)
	sheet.name = node_name
	sheet.size = size
	sheet.position = pos
	add_child(sheet)
	sheet.emerge_from(package.mouth_position(), duration)


## Schraeges Licht wie durch ein Fenster: sorgt fuer Glanzpunkte auf den Blasen.
func _build_window_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "WindowLight"
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.7
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	add_child(sun)


func _build_room() -> void:
	var w := ROOM_SIZE.x
	var h := ROOM_SIZE.y
	var d := ROOM_SIZE.z
	_box("Floor", Vector3(w, WALL, d), Vector3(0, -WALL / 2, 0), COLOR_FLOOR)
	_box("Ceiling", Vector3(w, WALL, d), Vector3(0, h + WALL / 2, 0), COLOR_WALL)
	_box("WallNorth", Vector3(w, h, WALL), Vector3(0, h / 2, -d / 2), COLOR_WALL)
	_box("WallSouth", Vector3(w, h, WALL), Vector3(0, h / 2, d / 2), COLOR_WALL)
	_box("WallWest", Vector3(WALL, h, d), Vector3(-w / 2, h / 2, 0), COLOR_WALL)
	_box("WallEast", Vector3(WALL, h, d), Vector3(w / 2, h / 2, 0), COLOR_WALL)


func _build_desk() -> void:
	var top_y := 0.75
	_box("DeskTop", Vector3(1.6, 0.05, 0.8), Vector3(0, top_y - 0.025, -2.0), COLOR_DESK)
	for x in [-0.75, 0.75]:
		for z in [-2.35, -1.65]:
			_box("DeskLeg", Vector3(0.05, top_y - 0.05, 0.05), Vector3(x, (top_y - 0.05) / 2, z), COLOR_DESK)

	# Das Paket an "Die Erde". Erst wenn es offen ist, kommt Folie heraus.
	package = StaticBody3D.new()
	package.set_script(PackageScript)
	package.name = "Package"
	package.position = Vector3(0.5, top_y, -2.15)
	add_child(package)
	package.opened.connect(_on_package_opened)

	_postit(Vector3(0.0, top_y + 0.35, -2.39), "AUSPACKEN.\nHEUTE NOCH.\n- Der Chef")


func _postit(pos: Vector3, text: String) -> void:
	_box("PostIt", Vector3(0.25, 0.25, 0.01), pos, Color(1.0, 0.92, 0.35), false)
	_label("PostIt", text, pos + Vector3(0, 0, 0.01), 0.0, Color(0.1, 0.1, 0.1))


func _box(node_name: String, size: Vector3, pos: Vector3, color: Color, collide: bool = true) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.name = node_name
	box.size = size
	box.position = pos
	box.use_collision = collide
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material = mat
	add_child(box, true)
	return box


func _label(node_name: String, text: String, pos: Vector3, rot_y: float, color: Color) -> void:
	var label := Label3D.new()
	label.name = node_name + "Label"
	label.text = text
	label.position = pos
	label.rotation.y = rot_y
	label.pixel_size = 0.0008
	label.font_size = 48
	label.modulate = color
	label.outline_size = 0
	add_child(label, true)
