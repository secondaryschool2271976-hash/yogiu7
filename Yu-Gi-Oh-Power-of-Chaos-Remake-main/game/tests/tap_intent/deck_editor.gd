extends Node2D
## Test stub that stands in for the deck editor screen: only the members mobile_pointer reads.
## Its file name ends in deck_editor.gd on purpose (mobile_pointer picks the deck path by that suffix).
const BAG := 2
const TRUNK_ROWS := 8
var _modal = null
var _swap := false
var _detail_scroll = null
var _trunk_scroll := 0
var _view: Array = []
var taps: Array = []
var mouse_events: Array = []

func _init() -> void:
	for i in 40: _view.append(i)

func _zone_at(p: Vector2) -> int:
	return BAG if p.x >= 690.0 else 0

func _button_at(_p: Vector2) -> String:
	return ""

## Bag rows: 8 visible, 40 px tall, x 700..780, top at y 60.
func _hit_at(p: Vector2) -> Dictionary:
	if p.x >= 700.0 and p.x < 780.0 and p.y >= 60.0 and p.y < 380.0:
		var row := int((p.y - 60.0) / 40.0)
		return {"key": -1 - row - _trunk_scroll, "zone": BAG, "index": row}
	return {}

func handle_mobile_card_tap(local: Vector2) -> void:
	var h := _hit_at(local)
	taps.append({"at": local, "key": h.get("key", 0)})

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		mouse_events.append(event)
