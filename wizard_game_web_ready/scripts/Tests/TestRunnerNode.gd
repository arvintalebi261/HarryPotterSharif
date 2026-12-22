extends Node

func _ready() -> void:
	GameLogicTests.run_all_tests()
	get_tree().quit(0)
