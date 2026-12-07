extends CanvasLayer
## Anzeige oben rechts: aktuelle Plopps, kurzer "Hupf" bei jedem Plopp.

@onready var label: Label = $Plopps
@onready var prompt: Label = $Prompt


func _ready() -> void:
	GameState.plopps_changed.connect(_on_plopps_changed)
	_on_plopps_changed(GameState.plopps)
	GameState.prompt_changed.connect(func(t): prompt.text = t)
	prompt.text = ""


func _on_plopps_changed(amount: int) -> void:
	label.text = "%d Plopps" % amount
	label.pivot_offset = label.size / 2.0
	var tw := create_tween()
	tw.tween_property(label, "scale", Vector2(1.15, 1.15), 0.04)
	tw.tween_property(label, "scale", Vector2.ONE, 0.1)
