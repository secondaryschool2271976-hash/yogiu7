extends Node2D
## Stand-in for a game screen in the touch cell: the only thing core/mobile_pointer.gd asks a
## screen for is `_modal` (_modal_handles), so the cell can drive the real deck-code dialog
## without a card pack. Nothing else here is a behaviour.

var _modal: Node = null
