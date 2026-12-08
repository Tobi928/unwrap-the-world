extends CanvasLayer
## Anzeige oben rechts: aktuelle Plopps, kurzer "Hupf" bei jedem Plopp.

@onready var label: Label = $Plopps
@onready var prompt: Label = $Prompt
@onready var carry: Label = $Carry
@onready var hammer: Label = $Hammer
@onready var toast: Label = $Toast


func _ready() -> void:
	GameState.plopps_changed.connect(_on_plopps_changed)
	_on_plopps_changed(GameState.plopps)
	GameState.prompt_changed.connect(func(t): prompt.text = t)
	prompt.text = ""
	GameState.carried_changed.connect(_on_carried_changed)
	carry.text = ""
	GameState.note_found.connect(_on_note_found)
	GameState.chapter_notes_completed.connect(_on_chapter_notes_completed)
	GameState.special_note_found.connect(_on_special_note_found)
	toast.text = ""


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and GameState.level("pop_hammer") > 0:
		var t: float = player.hammer_ready_in
		hammer.text = "Hammer bereit (rechte Maustaste)" if t <= 0.0 else "Hammer: %.1f s" % t
	else:
		hammer.text = ""


func _on_note_found(_chapter: int, _index: int) -> void:
	pass   # Der Zettel selbst erscheint ueber note_popup.gd.


func _on_chapter_notes_completed(_chapter: int) -> void:
	show_toast("Alle Zettel gefunden! Ab jetzt +%d %% Plopps." % int(GameState.note_bonus_per_chapter * 100))


func _on_special_note_found(_note: Dictionary) -> void:
	show_toast("Tür B zum Lager ist offen! Nimm den Karton mit (E).")


func show_toast(text: String) -> void:
	toast.text = text
	toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)


func _on_carried_changed(count: int, capacity: int) -> void:
	carry.text = "Folie in den Händen: %d/%d" % [count, capacity] if count > 0 else ""


func _on_plopps_changed(amount: int) -> void:
	label.text = "%d Plopps" % amount
	label.pivot_offset = label.size / 2.0
	var tw := create_tween()
	tw.tween_property(label, "scale", Vector2(1.15, 1.15), 0.04)
	tw.tween_property(label, "scale", Vector2.ONE, 0.1)
