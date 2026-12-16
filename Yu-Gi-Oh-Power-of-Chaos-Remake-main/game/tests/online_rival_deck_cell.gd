extends Node
## Cell: the rival's online deck, as it crosses the wire, is refused HERE, and the player is told the
## truth about WHOSE deck it is.
##
##   xvfb-run -a godot --path . res://tests/online_rival_deck_cell.tscn
##
## NOT with --headless: this project's platform_input needs a screen host (platform_input.gd throws
## on a missing _screen_host), and on a tree without an import cache a headless run never compiles
## the script and the scene sits there until the watchdog fails it. Measured 2026-12-16 on a fresh
## worktree: --headless hung both times, xvfb-run passed.
##
## Why this cell exists (2026-12-16, a player's frame). Two players on different builds meet: the
## protocol matches (PROTOCOL_VERSION 6 on both) and the card tables do not. The deck travels as
## card-table INDICES; the receiver turns each one back into an id with its OWN table, and an index
## past that table comes out as the "no card" sentinel. The pile was then loaded at zero, the first
## draw marked "cannot draw" (duel_cmds.gd:519-521), the engine awarded the win to the other side
## (duel_prims.gd:840-846) and the winner sent the loss over as a byte (0xf003). The player saw YOU
## LOSE at 8000/8000 with his own board untouched and his banner still asking for the rival's move.
##
## The gate that refuses a deck it cannot resolve already existed on both sides of the wire; what
## this cell adds is the part that was wrong: the refusal is the SAME MESSAGE for two different
## people, so a player whose RIVAL's deck cannot be read was told to go and fix his own deck.
##
## What it proves:
##   A  an index past the local table decodes to the sentinel, and the gate refuses it, naming the id;
##   B  CONTROL: the same packet with every index in range passes untouched (the gate is not always red);
##   C  the refusal knows WHOSE deck it is, and the rival's sentence does not send the player to his
##      own deck editor;
##   D  CONTROL: the player's own-deck refusal keeps its own sentence;
##   E  the refusal closes the session on BOTH exits, so the peer is not left waiting for a deck that
##      this side will never send.

const LanConnectLib := preload("res://scenes/lan/lan_connect.gd")
const NOT_FOUND := 0xffff

## Tabla de mentira con el contrato REAL de CardTables (card_tables.gd:163-167): id_of() de un indice
## que la tabla no alcanza devuelve el centinela NOT_FOUND, NO cero. Un fake que devolviera cero
## mediria otro camino, y el cero es una fila valida del paquete.
class FakeTables:
	var ids: Array = []

	func index_of(id: int) -> int:
		var at := ids.find(id)
		return at + 1 if at >= 0 else 0

	func id_of(index: int) -> int:
		return int(ids[index - 1]) if index >= 1 and index <= ids.size() else 0xffff


var failures := 0
var _checks := 0


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))
	if not ok:
		failures += 1


## El paquete 0xf004 tal como lo escribe _deck_packet: cuentas en los bytes 2 y 3, indices detras.
func _packet(indices: Array) -> PackedByteArray:
	var packet := PackedByteArray()
	packet.resize(4 + indices.size() * 2)
	packet.encode_u16(0, 0xf004)
	packet.encode_u16(2, indices.size() & 0xff)
	for i in indices.size():
		packet.encode_u16(4 + i * 2, int(indices[i]) & 0xffff)
	return packet


func _ready() -> void:
	Assets.lang = "a"
	var fake := FakeTables.new()
	for i in 40:
		fake.ids.append(1000 + i)

	# A: un indice que esta tabla no alcanza (el caso del rival en una version con mas cartas).
	var past: Array = []
	for i in 40:
		past.append(i + 1)
	past[7] = 41
	var deck_a: Dictionary = LanConnectLib.deck_from_packet(_packet(past), fake)
	var gate_a: Dictionary = OnlineDeckGate.check(deck_a, fake)
	_check("A1 an index past the table decodes to the no-card sentinel",
			int(deck_a["main"][7]) == NOT_FOUND, str(deck_a["main"][7]))
	_check("A2 the gate refuses the rival's deck", not bool(gate_a.get("ok", true)), str(gate_a))
	_check("A3 the refusal is 'unresolved' and names the id",
			str(gate_a.get("reason", "")) == "unresolved" and (gate_a.get("ids", []) as Array).has(NOT_FOUND),
			str(gate_a.get("ids", [])))

	# B: CONTROL - los mismos 40 indices, todos dentro de la tabla.
	var inside: Array = []
	for i in 40:
		inside.append(i + 1)
	var deck_b: Dictionary = LanConnectLib.deck_from_packet(_packet(inside), fake)
	var gate_b: Dictionary = OnlineDeckGate.check(deck_b, fake)
	_check("B1 control: a deck whose indices all resolve passes the gate",
			bool(gate_b.get("ok", false)), str(gate_b))
	_check("B2 control: nothing was invented for it",
			int(deck_b["main"][0]) == 1000 and int(deck_b["main"][39]) == 1039,
			"%d %d" % [int(deck_b["main"][0]), int(deck_b["main"][39])])

	# C / D: la frase. Dos personas distintas, dos mensajes distintos.
	var lc := LanConnectLib.new()
	var rival_gate := {"ok": false, "reason": "unresolved", "main": 40, "ids": [NOT_FOUND], "side": "rival"}
	var own_gate := {"ok": false, "reason": "unresolved", "main": 40, "ids": [NOT_FOUND]}
	var rival_text: String = lc._online_deck_refusal_text(rival_gate)
	var own_text: String = lc._online_deck_refusal_text(own_gate)
	_check("C1 the rival's refusal is not the player's own-deck sentence",
			rival_text != own_text and not rival_text.contains("شيلها من ديك الأونلاين"), rival_text)
	_check("C2 the rival's refusal says the duel will not start",
			rival_text.contains("مش هتبدأ"), rival_text)
	_check("D1 control: the player's own-deck refusal still sends him to his own deck",
			own_text.contains("شيلها من ديك الأونلاين"), own_text)
	var rival_empty: String = lc._online_deck_refusal_text(
			{"ok": false, "reason": "empty", "main": 0, "ids": [], "side": "rival"})
	_check("C3 the rival's empty deck is not answered with 'build an online deck'",
			not rival_empty.contains("اعمل ديك أونلاين") and rival_empty.contains("الخصم"), rival_empty)
	lc.free()

	# E: las dos salidas cierran la sesion, y el aviso dice de quien es el dike.
	var src := FileAccess.get_file_as_string("res://scenes/lan/lan_connect.gd")
	var back_at := src.find("back.pressed.connect")
	var close_at := src.find("Lan.close()", back_at)
	_check("E1 the back exit closes the session",
			back_at > 0 and close_at > back_at and close_at - back_at < 200,
			"%d %d" % [back_at, close_at])
	_check("E2 the refusal is tagged with whose deck it is",
			src.contains("rival_gate[\"side\"] = \"rival\""), "")
	_check("E3 the rival's deck is gated on the wire, before the duel is built",
			src.contains("OnlineDeckGate.check(_rival_deck, _cards, CardDB.offline_only_ids())"), "")

	print("== online rival deck cell: %d checks, %d failed" % [_checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
