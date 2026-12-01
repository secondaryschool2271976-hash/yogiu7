extends Node
## Detection test for the command pipeline: a lost, reordered or repeated command must be reported,
## and a clean stream must never report anything.
const Port := preload("res://duel/core/duel_port_f.gd")

var checks := 0
var failed := 0

func _expect(label: String, got: String, want_fault: bool) -> void:
	checks += 1
	var is_fault := got != ""
	if is_fault == want_fault:
		print("  OK   %s -> %s" % [label, "fault: " + got if is_fault else "clean"])
	else:
		failed += 1
		print("  FAIL %s -> %s, wanted %s" % [label, "fault: " + got if is_fault else "clean", "fault" if want_fault else "clean"])

func _ready() -> void:
	print("PIPELINE SEQ: detection of lost, reordered and repeated commands")
	for i in range(1, 13):
		_expect("command %d in order" % i, Port.net_seq_fault(i, i), false)
	_expect("command 6 with 5 lost", Port.net_seq_fault(6, 7), true)
	_expect("command 7 arriving as 8", Port.net_seq_fault(8, 9), true)
	_expect("command 4 repeated after 5", Port.net_seq_fault(6, 4), true)
	_expect("command 5 repeated", Port.net_seq_fault(6, 5), true)
	checks += 1
	if Port.net_seq_fault(1, 1) == "" and Port.net_seq_fault(1, 2) != "":
		print("  OK   CONTROL: boundary at the expected sequence number")
	else:
		failed += 1
		print("  FAIL CONTROL: boundary is wrong")
	print("PIPELINE SEQ: checks=%d failed=%d" % [checks, failed])
	print("PIPELINE SEQ ", "PASS" if failed == 0 else "FAIL")
	get_tree().quit(0 if failed == 0 else 1)
