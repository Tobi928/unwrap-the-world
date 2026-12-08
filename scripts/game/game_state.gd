extends Node
## Zentrale Spiellogik: Plopps, Upgrades, offene Menues.
## Bleibt getrennt von Steuerung und Darstellung, damit spaeter Koop moeglich ist.

signal plopps_changed(amount: int)
signal upgrade_bought(id: String, level: int)
signal prompt_changed(text: String)
signal panel_toggled(panel: String, open: bool)   ## "shop" oder "notes"
signal carried_changed(count: int, capacity: int)
signal note_found(chapter: int, index: int)
signal chapter_notes_completed(chapter: int)
signal special_note_found(note: Dictionary)
signal box_carry_changed(carrying: bool)

const CHAPTER_SCENES := {
	1: "res://scenes/chapters/desk_room.tscn",
	2: "res://scenes/chapters/warehouse.tscn",
}
const CHAPTER_TITLES := {1: "Kapitel 1 · Der erste Tag", 2: "Kapitel 2 · Überstunden"}

const UPGRADES_FILE := "res://data/upgrades.json"
const NOTES_FILE := "res://data/notes.json"

var plopps: int = 0
var upgrade_order: Array[String] = []
var upgrades := {}   ## id -> Daten aus upgrades.json
var levels := {}     ## id -> gekaufte Stufe
var open_panel := ""   ## welches Menue gerade offen ist ("" = keins)
var ui_open: bool:
	get:
		return open_panel != ""
var shop_open: bool:
	get:
		return open_panel == "shop"

var chapter := 1
var notes := {}         ## Kapitel (int) -> Liste der Notizen aus notes.json
var notes_found := {}   ## Kapitel (int) -> Anzahl gefundener Notizen (sie kommen der Reihe nach)
var note_bonus_per_chapter := 0.25
var _plopp_fraction := 0.0

# Kapitelziel und Umzug
var chapter_goal := {}           ## Kapitel -> Plopps, die man im Kapitel verdienen muss
var chapter_end_notes := {}      ## Kapitel -> besonderer Zettel am Kapitelende
var chapter_earned := 0          ## im aktuellen Kapitel verdiente Plopps (Ausgeben zaehlt nicht)
var special_note_pending := false   ## Ziel erreicht: die naechste Bahn bekommt die besondere Blase
var special_note_placed := false
var door_unlocked := false
var carrying_box := false
var carried := 0     ## aufgerollte Folienstuecke in den Haenden

var _prompt := ""


func _ready() -> void:
	_setup_input()
	_load_upgrades()
	_load_notes()


# --- Plopps -----------------------------------------------------------------

func add_plopps(amount: int) -> void:
	plopps += amount
	plopps_changed.emit(plopps)


## Wird pro geplatzter Blase aufgerufen. base = Grundwert der Blase.
func earn(base: int = 1) -> int:
	var amount := float(base * pop_value()) * plopp_multiplier()
	if randf() < crit_chance():
		amount *= 2.0
	# Bruchteile sammeln, damit auch +25 % bei 1 Plopp pro Blase zaehlen.
	_plopp_fraction += amount
	var whole := int(floor(_plopp_fraction))
	_plopp_fraction -= whole
	if whole > 0:
		add_plopps(whole)
		chapter_earned += whole
		if not special_note_pending and not door_unlocked \
				and chapter_earned >= int(chapter_goal.get(chapter, 1 << 62)):
			special_note_pending = true
	return whole


## Dauerhafte Boni, z. B. fuer alle Notizen eines Kapitels.
func plopp_multiplier() -> float:
	var m := 1.0
	for ch in notes:
		if all_notes_found(ch):
			m += note_bonus_per_chapter
	return m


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


# --- Notizen --------------------------------------------------------------------

func _load_notes() -> void:
	var f := FileAccess.open(NOTES_FILE, FileAccess.READ)
	if f == null:
		push_error("notes.json fehlt")
		return
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	note_bonus_per_chapter = float(data.get("bonus_per_chapter", 0.25))
	for key in data.get("chapter_goal", {}):
		chapter_goal[int(key)] = int(data["chapter_goal"][key])
	for key in data.get("chapter_end", {}):
		chapter_end_notes[int(key)] = data["chapter_end"][key]
	for key in data["chapters"]:
		notes[int(key)] = data["chapters"][key]
		notes_found[int(key)] = 0


func notes_in_chapter(ch: int) -> int:
	return notes.get(ch, []).size()


func all_notes_found(ch: int) -> bool:
	return notes_in_chapter(ch) > 0 and notes_found.get(ch, 0) >= notes_in_chapter(ch)


## Gibt es im aktuellen Kapitel noch Zettel zu finden? (Sonst keine Notiz-Blasen mehr.)
func has_unfound_note() -> bool:
	return notes_found.get(chapter, 0) < notes_in_chapter(chapter)


## Eine Notiz-Blase ist geplatzt: der naechste Zettel des Kapitels ist gefunden.
func find_next_note() -> void:
	if not has_unfound_note():
		return
	var index: int = notes_found[chapter]
	notes_found[chapter] = index + 1
	note_found.emit(chapter, index)
	if all_notes_found(chapter):
		chapter_notes_completed.emit(chapter)


func note(ch: int, index: int) -> Dictionary:
	return notes[ch][index]


## Die besondere Blase am Kapitelende ist geplatzt.
func find_special_note() -> void:
	special_note_pending = false
	door_unlocked = true
	special_note_found.emit(chapter_end_notes.get(chapter, {}))


# --- Umzug ins naechste Kapitel ------------------------------------------------------

func set_carrying_box(on: bool) -> void:
	carrying_box = on
	box_carry_changed.emit(on)


func go_to_chapter(n: int) -> void:
	close_panel()
	var fade := CanvasLayer.new()
	fade.layer = 100
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.add_child(black)
	var title := Label.new()
	title.text = CHAPTER_TITLES.get(n, "Kapitel %d" % n)
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.modulate.a = 0.0
	fade.add_child(title)
	get_tree().root.add_child(fade)

	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 0.8)
	tw.tween_property(title, "modulate:a", 1.0, 0.5)
	await tw.finished
	chapter = n
	chapter_earned = 0
	special_note_pending = false
	special_note_placed = false
	door_unlocked = false
	carried = 0
	carried_changed.emit(carried, carry_capacity())
	set_carrying_box(false)
	get_tree().change_scene_to_file(CHAPTER_SCENES[n])
	await get_tree().create_timer(1.6).timeout
	var tw2 := create_tween()
	tw2.tween_property(title, "modulate:a", 0.0, 0.6)
	tw2.parallel().tween_property(black, "color:a", 0.0, 1.0)
	await tw2.finished
	fade.queue_free()


func stomp_radius_walk() -> float:
	return [0.0, 0.10, 0.13, 0.17][level("stomp_boots")]


func stomp_radius_land() -> float:
	return [0.0, 0.35, 0.5, 0.7][level("stomp_boots")]


## Ist ein Upgrade im aktuellen Kapitel verfuegbar?
func upgrade_available(id: String) -> bool:
	var u: Dictionary = upgrades[id]
	return chapter >= int(u.get("chapter_min", 1)) and chapter <= int(u.get("chapter_max", 99))


# --- Menues und Hinweise -------------------------------------------------------

func toggle_panel(panel: String) -> void:
	if open_panel == panel:
		close_panel()
		return
	if open_panel != "":
		panel_toggled.emit(open_panel, false)
	open_panel = panel
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel_toggled.emit(panel, true)


func close_panel() -> void:
	if open_panel == "":
		return
	var old := open_panel
	open_panel = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	panel_toggled.emit(old, false)


func toggle_shop() -> void:
	toggle_panel("shop")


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
