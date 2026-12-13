extends SceneTree
## Source gate for the online type 8/9 auto-end (normal_duel.gd `_online_step_auto_end`).
##
## WHAT IT IS: a text read of one function. It says the function calls the engine's own discard /
## ritual routines and reads the window's owner, and that it no longer answers those two window types
## with a synthetic set_frame_input press. It is a tripwire for the next edit to that function, not
## evidence that a duel behaves differently - the behavioural measurement is the pair cell
## tests/duel_harness/type89_autoend_pair.gd, which opens a real type 8 window in a running online
## duel and asserts the routine ran to completion.
##
##   godot --headless --path game --script res://tests/online_type89_autoend_gate.gd
##   exit 0 = every case held, 1 = at least one failed (each case prints CHECK ok/... by name).

const SRC := "res://scenes/duel/normal_duel.gd"
const FN := "func _online_step_auto_end("
const BRANCH := "if dtype in [8, 9]:"

var failures := 0
var cases := 0


func _init() -> void:
	var text := FileAccess.get_file_as_string(SRC)
	var body := _function_body(text)
	if body == "":
		cases = 1
		failures = 1
		print("CHECK ok=false name=function_present detail=%s not found" % FN)
		print("== gate 1 case, 1 failed")
		quit(1)
	else:
		_run_cases(body)
		print("== gate %d cases, %d failed" % [cases, failures])
		quit(1 if failures > 0 else 0)


func _run_cases(body: String) -> void:
	var branch := _branch(body)
	_check("type89_branch_present", branch != "", "the two window types share one branch")
	_check("calls_f578be0_for_type8", branch.contains("_duel.f578be0()"), "type 8 must go through the engine routine")
	_check("calls_f56b290_for_type9", branch.contains("_duel.f56b290()"), "type 9 must go through the engine routine")
	_check("reads_owner_from_a161b0", branch.contains("0xa161b0"), "the window's owner must be read, not assumed player 0")
	_check("no_press_in_type89_branch", not branch.contains("set_frame_input(press"), "a press writes input memory nothing reads while the window holds the engine")


func _check(name: String, ok: bool, detail: String) -> void:
	cases += 1
	if not ok:
		failures += 1
	print("CHECK ok=%s name=%s detail=%s" % [str(ok), name, detail])


## The type 8/9 branch: from its `if` to the `var msg :=` line that follows it.
func _branch(body: String) -> String:
	var i := body.find(BRANCH)
	if i < 0:
		return ""
	var rest := body.substr(i)
	var j := rest.find("\n\t\tvar msg :=")
	if j < 0:
		return rest
	return rest.substr(0, j)


## The body of the function, from its `func` line to the next top-level `func`.
func _function_body(text: String) -> String:
	var i := text.find(FN)
	if i < 0:
		return ""
	var rest := text.substr(i + FN.length())
	var j := rest.find("\nfunc ")
	if j < 0:
		return rest
	return rest.substr(0, j)
