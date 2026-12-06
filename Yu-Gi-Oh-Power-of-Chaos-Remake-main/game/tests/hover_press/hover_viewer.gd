extends "res://scenes/duel/replay_viewer.gd"
## Test stand-in for the duel board: the REAL replay_viewer code (hit boxes, _hover_card, _input)
## without the original game data, which this sandbox does not have.

func _init() -> void:
	super("yugi", "replay")

func _ready() -> void:
	pass
