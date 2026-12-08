extends CanvasLayer
## Die Sammelmappe: alle gefundenen Zettel, nach Kapiteln.

var _root: Control
var _list: VBoxContainer
var _summary: Label


func _ready() -> void:
	layer = 10
	_build()
	_root.visible = false
	GameState.panel_toggled.connect(_on_toggled)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.24, 0.36, 0.97)
	style.border_color = Color(0.55, 0.65, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Sammelmappe"
	title.add_theme_font_size_override("font_size", 36)
	vbox.add_child(title)
	_summary = Label.new()
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_summary)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 14)
	scroll.add_child(_list)

	var close := Button.new()
	close.text = "Schließen (E)"
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(GameState.close_panel)
	vbox.add_child(close)


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	var ch := GameState.chapter
	var found: int = GameState.notes_found.get(ch, 0)
	var total := GameState.notes_in_chapter(ch)
	var bonus := int(GameState.note_bonus_per_chapter * 100)
	if GameState.all_notes_found(ch):
		_summary.text = "Kapitel %d: alle %d Zettel gefunden. Bonus aktiv: +%d %% Plopps." % [ch, total, bonus]
	else:
		_summary.text = "Kapitel %d: %d von %d Zetteln gefunden. Findest du alle, gibt es dauerhaft +%d %% Plopps." % [ch, found, total, bonus]

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	_list.add_child(grid)
	for i in total:
		if i < found:
			grid.add_child(NoteCard.make(GameState.note(ch, i), 360))
		else:
			var unknown := Label.new()
			unknown.text = "???"
			unknown.custom_minimum_size = Vector2(360, 80)
			unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			unknown.modulate = Color(1, 1, 1, 0.35)
			unknown.add_theme_font_size_override("font_size", 28)
			grid.add_child(unknown)


func _on_toggled(panel: String, open: bool) -> void:
	if panel != "notes":
		return
	_root.visible = open
	if open:
		_refresh()
