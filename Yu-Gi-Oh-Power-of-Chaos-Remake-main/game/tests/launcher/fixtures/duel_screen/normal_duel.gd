extends Node
## A stand-in for a duel screen. Its only job is the file name: Game.is_in_match() decides what a
## screen is by the file name of its script, and the mid-duel arm of the decline gate needs that
## answer to be true. It also says the lobby is open, so the only thing that can stop a decline from
## counting in that arm is the match itself.
## Used by tests/launcher/challenge_decline_gate_cell.gd.

func is_online_lobby_open() -> bool:
	return true
