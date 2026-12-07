extends Node
## Zentrale Spiellogik: Plopps, Upgrades, Speichern.
## Bleibt getrennt von Steuerung und Darstellung, damit spaeter Koop moeglich ist.

signal plopps_changed(amount: int)

var plopps: int = 0


func _ready() -> void:
	_setup_input()


func add_plopps(amount: int) -> void:
	plopps += amount
	plopps_changed.emit(plopps)


## Tastenbelegung im Code, damit sie leicht zu aendern ist.
func _setup_input() -> void:
	_add_key("move_forward", [KEY_W, KEY_UP])
	_add_key("move_back", [KEY_S, KEY_DOWN])
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("jump", [KEY_SPACE])
	_add_key("release_mouse", [KEY_ESCAPE])
	if not InputMap.has_action("pop"):
		InputMap.add_action("pop")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("pop", click)


func _add_key(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
