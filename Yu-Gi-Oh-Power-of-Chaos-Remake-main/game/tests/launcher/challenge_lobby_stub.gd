extends Node
## A stand-in for a launcher screen, so the decline gate can be exercised without a duel, a hub or the
## game data. Only the one thing Online.in_online_lobby() asks a screen for is answered here.
## Used by tests/launcher/challenge_decline_gate_cell.gd.

var lobby_open := false


func is_online_lobby_open() -> bool:
	return lobby_open
