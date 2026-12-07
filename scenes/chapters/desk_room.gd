extends Node3D
## Kapitel 1: Das Buero der Retourenabteilung.
##
## Im Karton steckt eine riesige Rolle Folie. Per Klick kommt ein Stueck heraus,
## aber nur, wenn auf dem Tisch Platz ist. Zerplatzte Stuecke rollt man auf und
## bringt sie zum Muelleimer. Der Raum besteht vorerst aus einfachen Kloetzen.

const WrapSheetScript := preload("res://scenes/wrap/wrap_sheet.gd")
const PackageScript := preload("res://scenes/chapters/package.gd")
const WorkbenchScript := preload("res://scenes/chapters/workbench.gd")
const TrashCanScript := preload("res://scenes/chapters/trash_can.gd")
const ShopScript := preload("res://scenes/ui/shop.gd")

const ROOM_SIZE := Vector3(8.0, 3.0, 8.0)
const WALL := 0.2

const DESK_TOP_Y := 0.75
const DESK_Z := -2.0
const DESK_DEPTH := 0.8
const DESK_RIGHT_X := 0.8        ## rechte Tischkante bleibt fest, der Tisch waechst nach links
const DESK_BASE_WIDTH := 1.6
const DESK_EXTRA_PER_SLOT := 0.7

const SEGMENT_SIZE := Vector2(0.6, 0.45)
const SLOT_FIRST_X := -0.15
const SLOT_STEP := 0.68
const SLOT_Z := -1.95

const COLOR_FLOOR := Color(0.36, 0.33, 0.30)
const COLOR_WALL := Color(0.78, 0.76, 0.70)
const COLOR_DESK := Color(0.55, 0.40, 0.26)

var package: StaticBody3D
var _desk: Node3D
var _slots: Array = []   ## pro Platz auf dem Tisch: Folienstueck oder null


func _ready() -> void:
	_build_room()
	_build_window_light()

	_desk = Node3D.new()
	_desk.name = "Desk"
	add_child(_desk)
	_rebuild_desk()

	package = StaticBody3D.new()
	package.set_script(PackageScript)
	package.name = "Package"
	package.position = Vector3(0.5, DESK_TOP_Y, -2.15)
	add_child(package)
	package.opened.connect(_pull_segment)
	package.pull_requested.connect(_pull_segment)

	_postit(Vector3(0.0, DESK_TOP_Y + 0.35, -2.39), "AUSPACKEN.\nHEUTE NOCH.\n- Der Chef")

	var bench := StaticBody3D.new()
	bench.set_script(WorkbenchScript)
	bench.name = "Workbench"
	bench.position = Vector3(-3.5, 0, 0.3)
	add_child(bench)

	var trash := StaticBody3D.new()
	trash.set_script(TrashCanScript)
	trash.name = "TrashCan"
	trash.position = Vector3(3.3, 0, 2.6)
	add_child(trash)

	var shop := CanvasLayer.new()
	shop.set_script(ShopScript)
	add_child(shop)

	GameState.upgrade_bought.connect(_on_upgrade_bought)
	_update_slots()


# --- Tisch und Folienstuecke ------------------------------------------------------

func _desk_width() -> float:
	return DESK_BASE_WIDTH + DESK_EXTRA_PER_SLOT * (GameState.table_slots() - 1)


func _rebuild_desk() -> void:
	for c in _desk.get_children():
		c.queue_free()
	var w := _desk_width()
	var center_x := DESK_RIGHT_X - w / 2.0
	_box(_desk, "DeskTop", Vector3(w, 0.05, DESK_DEPTH), Vector3(center_x, DESK_TOP_Y - 0.025, DESK_Z), COLOR_DESK)
	var leg_h := DESK_TOP_Y - 0.05
	for x in [DESK_RIGHT_X - w + 0.05, DESK_RIGHT_X - 0.05]:
		for z in [DESK_Z - 0.35, DESK_Z + 0.35]:
			_box(_desk, "DeskLeg", Vector3(0.05, leg_h, 0.05), Vector3(x, leg_h / 2.0, z), COLOR_DESK)


func _update_slots() -> void:
	while _slots.size() < GameState.table_slots():
		_slots.append(null)
	package.table_full = not _slots.has(null)


func _pull_segment() -> void:
	var slot := _slots.find(null)
	if slot == -1:
		return
	var sheet := StaticBody3D.new()
	sheet.set_script(WrapSheetScript)
	sheet.name = "Segment%d" % slot
	sheet.size = SEGMENT_SIZE
	sheet.position = Vector3(SLOT_FIRST_X - slot * SLOT_STEP, DESK_TOP_Y, SLOT_Z)
	add_child(sheet)
	sheet.emerge_from(package.mouth_position(), 0.6)
	sheet.picked_up.connect(_on_segment_picked_up)
	_slots[slot] = sheet
	_update_slots()


func _on_segment_picked_up(sheet: Node3D) -> void:
	var slot := _slots.find(sheet)
	if slot != -1:
		_slots[slot] = null
	_update_slots()


func _on_upgrade_bought(id: String, _level: int) -> void:
	if id == "bigger_table":
		_rebuild_desk()
		_update_slots()


# --- Raum --------------------------------------------------------------------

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
	_box(self, "Floor", Vector3(w, WALL, d), Vector3(0, -WALL / 2, 0), COLOR_FLOOR)
	_box(self, "Ceiling", Vector3(w, WALL, d), Vector3(0, h + WALL / 2, 0), COLOR_WALL)
	_box(self, "WallNorth", Vector3(w, h, WALL), Vector3(0, h / 2, -d / 2), COLOR_WALL)
	_box(self, "WallSouth", Vector3(w, h, WALL), Vector3(0, h / 2, d / 2), COLOR_WALL)
	_box(self, "WallWest", Vector3(WALL, h, d), Vector3(-w / 2, h / 2, 0), COLOR_WALL)
	_box(self, "WallEast", Vector3(WALL, h, d), Vector3(w / 2, h / 2, 0), COLOR_WALL)


func _postit(pos: Vector3, text: String) -> void:
	_box(self, "PostIt", Vector3(0.25, 0.25, 0.01), pos, Color(1.0, 0.92, 0.35), false)
	var label := Label3D.new()
	label.text = text
	label.position = pos + Vector3(0, 0, 0.01)
	label.pixel_size = 0.0008
	label.font_size = 48
	label.modulate = Color(0.1, 0.1, 0.1)
	add_child(label)


func _box(parent: Node, node_name: String, size: Vector3, pos: Vector3, color: Color, collide: bool = true) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.name = node_name
	box.size = size
	box.position = pos
	box.use_collision = collide
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	parent.add_child(box, true)
	return box
