extends SceneTree
## Recipe-level check for the 14 Elemental HERO cards (no duel state needed).
##   godot --headless --path . --script res://tests/hero14_recipes_test.gd

var fails := 0

func _init() -> void:
	_run.call_deferred()

func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		fails += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))

class Stub:
	var ids := {}
	var props := {}
	func id_of(ix: int) -> int:
		return int(ids.get(ix, 0))
	func prop(ix: int) -> int:
		return int(props.get(ix, 0))

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var stub := Stub.new()
	var ix_of := {}
	for c: Dictionary in db.extra_cards:
		var ix: int = int(c.get("index", 0))
		var iid: int = int(c.get("internal_id", 0))
		stub.ids[ix] = iid
		stub.props[ix] = int(c.get("prop", 0))
		ix_of[iid] = ix
	for c: Dictionary in db.cards:
		var iid2: int = int(c.get("internal_id", 0))
		if ix_of.has(iid2):
			continue
		var ix2: int = int(c.get("index", 0))
		if ix2 <= 0:
			continue
		stub.ids[ix2] = iid2
		stub.props[ix2] = int(c.get("prop", 0))
		ix_of[iid2] = ix2
	var EE := ExtraCardEffects
	var want := {3260: [9001, 9043], 3262: [2561, 9045], 3263: [9001, 9001, 9001], 3267: [9001, 9044]}
	for cid: int in want:
		var got: Array = EE.fusion_materials(cid)
		_check("recipe %d" % cid, got == want[cid], str(got))
	_check("FUSION_N 3266 Electrum", EE.EXTRA_FUSION_N.has(3266) and EE.EXTRA_FUSION_N[3266] == [2555, 2557, 2558, 2556], str(EE.EXTRA_FUSION_N.get(3266, [])))
	_check("FUSION_N 3265 Divine Neos", EE.EXTRA_FUSION_N.has(3265) and EE.EXTRA_FUSION_N[3265] == [9041, 9042, 9001, 9046, 9046], str(EE.EXTRA_FUSION_N.get(3265, [])))
	var CF = CustomEffectsMonsters2.CONTACT_FUSION_RECIPES
	_check("contact 3261 Air Neos", CF.has(3261) and CF[3261] == [[2561, 2562], [3242]], "")
	_check("contact 3268 Nebula Neos", CF.has(3268) and CF[3268] == [[2561, 2562], [3244], [3243]], "")
	_check("contact 3264 Cosmo Neos 4 slots", CF.has(3264) and CF[3264].size() == 4, "")
	# Air Neos (3261), Cosmo Neos (3264) and Nebula Neos (3268) print "During the End Phase: shuffle this card into the
	# Extra Deck" (their own stored text, checked card by card), so they belong in the list. The two the comment above the
	# list is about are Marine Neos (3228) and Shining Neos Wingman (3220), which print no such line: those two stay out.
	_check("EP return for the three contact fusions that print it", (3261 in CustomEffectsMonsters2.CONTACT_FUSION_EP_RETURN) and (3264 in CustomEffectsMonsters2.CONTACT_FUSION_EP_RETURN) and (3268 in CustomEffectsMonsters2.CONTACT_FUSION_EP_RETURN), "")
	_check("no EP return for the two that print none", not (3220 in CustomEffectsMonsters2.CONTACT_FUSION_EP_RETURN) and not (3228 in CustomEffectsMonsters2.CONTACT_FUSION_EP_RETURN), "")
	var cases := [
		["SPEC_WATER 2556 Bubbleman", 2556, EE.SPEC_WATER, 1],
		["SPEC_WATER 2566 Sparkman", 2566, EE.SPEC_WATER, 0],
		["SPEC_EARTH 2558 Clayman", 2558, EE.SPEC_EARTH, 1],
		["SPEC_EARTH 2566 Sparkman", 2566, EE.SPEC_EARTH, 0],
		["SPEC_LV4_EFFECT 3159 Stratos", 3159, EE.SPEC_LV4_EFFECT, 1],
		["SPEC_LV4_EFFECT 2561 Neos", 2561, EE.SPEC_LV4_EFFECT, 0],
		["SPEC_NEOS 2561 Neos", 2561, EE.SPEC_NEOS, 1],
		["SPEC_NEOS 2555 Avian", 2555, EE.SPEC_NEOS, 0],
		["SPEC_NEOSPACIAN 3242 Hummingbird", 3242, EE.SPEC_NEOSPACIAN, 1],
		["SPEC_NEOSPACIAN 2555 Avian", 2555, EE.SPEC_NEOSPACIAN, 0],
		["SPEC_NEOS_POOL 3242", 3242, EE.SPEC_NEOS_POOL, 1],
		["SPEC_NEOS_POOL 3260 Absolute Zero", 3260, EE.SPEC_NEOS_POOL, 1],
		["SPEC_NEOS_POOL 2500 Obelisk", 2500, EE.SPEC_NEOS_POOL, 0],
		["SPEC_HERO 3260", 3260, EE.SPEC_HERO, 1],
		["SPEC_HERO 3273", 3273, EE.SPEC_HERO, 1],
		["SPEC_HERO 2500 Obelisk", 2500, EE.SPEC_HERO, 0],
	]
	for c: Array in cases:
		var iid: int = c[1]
		if not ix_of.has(iid):
			_check(c[0], false, "index unknown")
			continue
		var r: int = EE.spec_match(stub, int(ix_of[iid]), int(c[2]), false, 0)
		_check(c[0], r == int(c[3]), "got %d want %d" % [r, c[3]])
	var miss: Array = []
	for iid3 in range(3260, 3274):
		if not (iid3 in CustomDuelOps.ELEMENTAL_HERO_IDS):
			miss.append(iid3)
	_check("ELEMENTAL_HERO_IDS 3260-3273", miss.is_empty(), str(miss))
	var miss2: Array = []
	for iid4 in range(3260, 3274):
		if not (iid4 in EE.HERO_IDS):
			miss2.append(iid4)
	_check("HERO_IDS 3260-3273", miss2.is_empty(), str(miss2))
	print("HERO14R fails=%d" % fails)
	quit(1 if fails > 0 else 0)
