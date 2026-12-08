extends Node
## Startpunkt des Spiels: Spielstand laden und ins richtige Kapitel springen.


func _ready() -> void:
	GameState.load_game()
	get_tree().change_scene_to_file.call_deferred(GameState.CHAPTER_SCENES[GameState.chapter])
