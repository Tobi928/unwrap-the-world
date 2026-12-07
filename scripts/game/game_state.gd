extends Node
## Zentrale Spiellogik: Plopps, Upgrades, offene Menues.
## Bleibt getrennt von Steuerung und Darstellung, damit spaeter Koop moeglich ist.

signal plopps_changed(amount: int)
signal upgrade_bought(id: String, level: int)
signal prompt_changed(text: String)
signal shop_toggled(open: bool)
signal carried_changed(count: int, capacity: int)
signal note_found

const UPGRADES_FILE := "res://data/upgrades.json"

var plopps: int = 0
var upgrade_order: Array[String] = []
var upgrades := {}   ## id -> Daten aus upgrades.json
var levels := {}     ## id -> gekaufte Stufe
var shop_open := false
var carried := 0     ## aufgerollte Folienstuecke in den Haenden

var _prompt := ""


func _ready() -> void:
	_setup_input()
	_load_upgrades()


# --- Plopps -----------------------------------------------------------------

func add_plopps(amount: int) -> void:
	plopps += amount
	plopps_changed.emit(plopps)


## Wird pro geplatzter Blase aufgerufen. base = Grundwert der Blase.
func earn(base: int = 1) -> int:
	var amount := base * pop_value()
	if randf() < crit_chance():
		amount *= 2
	add_plopps(amount)
	return amount


# --- Upgrades ----------------------------------------------------------------

func _load_upgrades() -> void:
	var f := FileAccess.open(UPGRADES_FILE, FileAccess.READ)
	if f == null:
		push_error("upgrades.json fehlt")
		return
	var list: Array = JSON.parse_string(f.get_as_text())
	for u in list:
		var id := String(u["id"])
		upgrades[id] = u
		levels[id] = 0
		upgrade_order.append(id)


func level(id: String) -> int:
	return levels.get(id, 0)


func max_level(id: String) -> int:
	return int(upgrades[id]["max_level"])


func is_maxed(id: String) -> bool:
	return level(id) >= max_level(id)


func cost(id: String) -> int:
	var u: Dictionary = upgrades[id]
	return int(round(float(u["base_cost"]) * pow(float(u["cost_mult"]), level(id))))


func can_buy(id: String) -> bool:
	return not is_maxed(id) and plopps >= cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	add_plopps(-cost(id))
	levels[id] = level(id) + 1
	upgrade_bought.emit(id, levels[id])
	return true


# Was die Upgrades bewirken. Hier lassen sich alle Zahlen an einer Stelle anpassen.

func pop_value() -> int:
	return 1 + level("thumb_power")


func crit_chance() -> float:
	return 0.08 * level("lucky_pop")


func neighbor_chance() -> float:
	return 0.15 * level("drag_along")


func hold_rate() -> float:
	return [0.0, 3.0, 5.0, 8.0][level("hold_pop")]


func hammer_radius() -> float:
	return [0.0, 0.06, 0.08, 0.11][level("pop_hammer")]


func hammer_cooldown() -> float:
	return [0.0, 4.0, 3.0, 2.0][level("pop_hammer")]


func carry_capacity() -> int:
	return 1 + level("strong_arms")


func table_slots() -> int:
	return 1 + level("bigger_table")


# --- Tragen -------------------------------------------------------------------

func can_carry() -> bool:
	return carried < carry_capacity()


func pick_up() -> void:
	carried += 1
	carried_changed.emit(carried, carry_capacity())


func drop_all() -> int:
	var n := carried
	carried = 0
	carried_changed.emit(carried, carry_capacity())
	return n


# --- Menues und Hinweise -------------------------------------------------------

func toggle_shop() -> void:
	shop_open = not shop_open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if shop_open else Input.MOUSE_MODE_CAPTURED
	shop_toggled.emit(shop_open)


func set_prompt(text: String) -> void:
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)


# --- Tastenbelegung ------------------------------------------------------------

func _setup_input() -> void:
	_add_key("move_forward", [KEY_W, KEY_UP])
	_add_key("move_back", [KEY_S, KEY_DOWN])
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("jump", [KEY_SPACE])
	_add_key("interact", [KEY_E])
	_add_key("release_mouse", [KEY_ESCAPE])
	if not InputMap.has_action("gadget"):
		InputMap.add_action("gadget")
		var rclick := InputEventMouseButton.new()
		rclick.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("gadget", rclick)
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
