extends CanvasLayer
## Zeigt einen frisch gefundenen Zettel rechts am Bildschirm, ein paar Sekunden lang.

const SHOW_TIME := 7.0

var _holder: Control
var _current: Control


func _ready() -> void:
	layer = 5
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	GameState.note_found.connect(_on_note_found)


func _on_note_found(chapter: int, index: int) -> void:
	if _current:
		_current.queue_free()
	var wrap := VBoxContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Zettel gefunden (%d/%d)" % [index + 1, GameState.notes_in_chapter(chapter)]
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 6)
	wrap.add_child(title)
	var card := NoteCard.make(GameState.note(chapter, index))
	card.rotation_degrees = randf_range(-3.0, 3.0)
	wrap.add_child(card)
	_holder.add_child(wrap)
	_current = wrap

	var vp := get_viewport().get_visible_rect().size
	wrap.position = Vector2(vp.x + 20, vp.y * 0.3)
	var target := Vector2(vp.x - 400, vp.y * 0.3)
	var tw := create_tween()
	tw.tween_property(wrap, "position", target, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(SHOW_TIME)
	tw.tween_property(wrap, "modulate:a", 0.0, 0.5)
	tw.tween_callback(wrap.queue_free)
