extends ChapterRoom
## Kapitel 1: Das Buero der Retourenabteilung.
##
## Im Karton steckt eine endlose Rolle Folie. Ein Klick zieht die Bahn ueber den Tisch.
## Erst wenn alles geplatzt ist, wird abgerissen und das Stueck kommt in den Muelleimer.
## Am Ende des Kapitels kommt der Umzugsbescheid: Karton nehmen, durch Tuer B ins Lager.

const DoorScript := preload("res://scenes/chapters/door.gd")

const ROOM_SIZE := Vector3(8.0, 3.0, 8.0)
const WALL := 0.2
const DESK_DEPTH := 0.8
const DESK_RIGHT_X := 0.8        ## rechte Tischkante bleibt fest, der Tisch waechst nach links
const DESK_BASE_WIDTH := 1.6
const DESK_EXTRA_PER_SLOT := 0.7
const DOOR_X := -1.5

const COLOR_FLOOR := Color(0.36, 0.33, 0.30)
const COLOR_WALL := Color(0.78, 0.76, 0.70)
const COLOR_DESK := Color(0.55, 0.40, 0.26)

var _desk: Node3D


func _configure() -> void:
	surface_y = 0.75
	strip_z = -2.0
	package_pos = Vector3(0.5, surface_y, strip_z)


func _build_environment() -> void:
	_build_room()
	_build_window_light()
	_desk = Node3D.new()
	_desk.name = "Desk"
	add_child(_desk)
	_rebuild_desk()
	_postit(Vector3(0.0, surface_y + 0.35, -2.39), "AUSPACKEN.\nHEUTE NOCH.\n- Der Chef")

	var door := StaticBody3D.new()
	door.set_script(DoorScript)
	door.name = "DoorB"
	door.position = Vector3(DOOR_X, 0, ROOM_SIZE.z / 2.0 - WALL / 2.0 - 0.05)
	add_child(door)


func _on_more_space() -> void:
	_rebuild_desk()


func _desk_width() -> float:
	return DESK_BASE_WIDTH + DESK_EXTRA_PER_SLOT * (GameState.table_slots() - 1)


func _rebuild_desk() -> void:
	for c in _desk.get_children():
		c.queue_free()
	var w := _desk_width()
	var center_x := DESK_RIGHT_X - w / 2.0
	_box(_desk, "DeskTop", Vector3(w, 0.05, DESK_DEPTH), Vector3(center_x, surface_y - 0.025, strip_z), COLOR_DESK)
	var leg_h := surface_y - 0.05
	for x in [DESK_RIGHT_X - w + 0.05, DESK_RIGHT_X - 0.05]:
		for z in [strip_z - 0.35, strip_z + 0.35]:
			_box(_desk, "DeskLeg", Vector3(0.05, leg_h, 0.05), Vector3(x, leg_h / 2.0, z), COLOR_DESK)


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
	_label(text, pos + Vector3(0, 0, 0.01), 0.0008)
