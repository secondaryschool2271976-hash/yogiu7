extends Node2D
## Test stub that stands in for the duel scene with a scrolling pick list open (members mobile_pointer reads).
## Name ends in normal_duel.gd on purpose (PlatformInput._normal_duel_active matches by suffix).
class FakeList extends Node2D:
	var has_scroll := true
	var row := 0
	var row_min := 0
	var row_max := 20
	var center := Vector2i(400, 300)
	var size := Vector2i(600, 200)
var _duel = null
var _finished := false
var _result = null
var _list_window: FakeList = FakeList.new()
var mouse_events: Array = []

func _ready() -> void:
	add_child(_list_window)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		mouse_events.append(event)
