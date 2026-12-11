extends "res://tests/duel_harness/duel_harness.gd"
## Custom Field Spell backgrounds. Every custom Field Spell in CUSTOM_ART_IDS has its own image, no image is shared, and
## a face-up one on the field switches the visual terrain value (engine nibble + art code << 4). Run:
##   godot --headless --path game res://tests/duel_harness/field_art_test.tscn -- --data=/tmp/gd2
const FV := preload("res://scenes/duel/duel_field_visual.gd")
var failed := 0

func _check(label: String, ok: bool) -> void:
	if ok: print("  OK   ", label)
	else:
		failed += 1
		print("  FAIL ", label)

func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var ids: Array = CustomDuelOps.CUSTOM_ART_IDS
	var hashes := {}
	for i in ids.size():
		var tex: Texture2D = FV.custom_art_texture(int(ids[i]))
		_check("art image exists for %d" % ids[i], tex != null and tex.get_size() == Vector2(570, 600))
		if tex != null:
			hashes[hash(tex.get_image().get_data())] = int(ids[i])
	_check("%d distinct images for %d cards" % [hashes.size(), ids.size()], hashes.size() == ids.size())
	var plain: Texture2D = FV.texture_for("joey", 6)
	_check("control: terrain 6 alone is not the Necrovalley art", plain == null or plain.get_image().get_data() != FV.custom_art_texture(2846).get_image().get_data())
	_index_names()
	for cid in [2846, 2577, 2619, 3610, 3797, 3798]:
		var duel: Duel = Duel.create(data, "yugi")
		var mainc := _filler()
		mainc.append(cid)
		duel.start_normal([{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()}, {"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
		duel.run_until_idle(4000)
		_check("%d: no art before the field spell is placed" % cid, CustomDuelOps.custom_art_code(duel) == 0 and (FV.terrain(duel) >> 4) == 0)
		var di: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, cid)
		_check("%d is in the test deck" % cid, di >= 0)
		CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, di, 0, CustomDuelOps.LOC_HAND)
		var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)
		CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true)
		CustomDuelOps.refresh_field_terrain(duel)
		var code: int = ids.find(cid) + 1
		_check("%d: face-up field spell selects art code %d" % [cid, code], CustomDuelOps.custom_art_code(duel) == code and (FV.terrain(duel) >> 4) == code)
		var pres: Dictionary = FV.normalize({"a": FV.terrain(duel), "game": "joey"}, duel)
		_check("%d: the presentation keeps terrain %d through normalize (masked & 0x1ff)" % [cid, FV.terrain(duel)], int(pres.get("terrain", -1)) == FV.terrain(duel))
		var tex2: Texture2D = FV.texture_for("joey", FV.terrain(duel))
		_check("%d: texture_for returns its own image" % cid, tex2 != null and tex2.get_image().get_data() == FV.custom_art_texture(cid).get_image().get_data())
	print("== FIELD ART %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
