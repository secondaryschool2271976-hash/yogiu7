extends Node
## zz_face_hold: what does the deferred card-face path hand back when the per-frame
## budget is spent, for a card whose face this session already loaded?
##
## Route (all of it player-reachable, none of it a private call into the draw path):
##   load the face -> Assets.invalidate_card_face_cache() (the card-style change path
##   drops every card face) -> spend the frame budget with misses -> ask again.
## Prints one line per reading; the four artless ids are the control.

var data_dir := "/tmp/dataext/data"
var good := 0
var good_rel := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--data="): data_dir = a.substr(7)
	Paths.data_dir = data_dir
	Assets.reindex()
	print("HOLDMODE display=%s headless_bypass=%s" % [DisplayServer.get_name(), str(DisplayServer.get_name() == "headless" or Audio.game_clock)])
	for cand in [2500, 3207, 3248, 3797, 3798, 40]:
		var rel := _rel_of(cand)
		if rel == "":
			continue
		var t: Texture2D = Assets.texture(rel)
		print("HOLDCAND id=%d rel=%s art=%s" % [cand, rel, "yes" if t != null else "no"])
		if t != null and good == 0:
			good = cand
			good_rel = rel
	if good == 0:
		print("HOLDRESULT NO_ART_NO_MEASUREMENT")
		get_tree().quit(1)
		return
	var a: Texture2D = CardDB.card_texture(good, false, true)
	print("HOLDREAD id=%d state=budget_available sig=%s" % [good, _sig(a)])
	Assets.invalidate_card_face_cache()
	var spent := _spend_budget()
	print("HOLDBUDGET sentinel_null=%s" % str(spent))
	var b: Texture2D = CardDB.card_texture(good, false, true)
	print("HOLDREAD id=%d state=budget_spent sig=%s same_as_before=%s" % [good, _sig(b), str(_sig(a) == _sig(b))])
	for id in [3902, 3912, 3913, 3914]:
		var rel2 := _rel_of(id)
		var art := "no" if rel2 == "" else ("yes" if Assets.texture(rel2) != null else "no")
		var p: Texture2D = CardDB.card_texture(id, false, true)
		print("HOLDARTLESS id=%d art=%s state=budget_spent sig=%s" % [id, art, _sig(p)])
	await get_tree().process_frame
	for id in [3902, 3912, 3913, 3914]:
		var q: Texture2D = CardDB.card_texture(id, false, true)
		print("HOLDARTLESS id=%d art=? state=budget_available sig=%s" % [id, _sig(q)])
	print("HOLDRESULT good=%d" % good)
	get_tree().quit(0)

func _rel_of(id: int) -> String:
	var card: Dictionary = CardDB.by_id(id)
	if card.is_empty():
		return ""
	for f in ["arab_image", "image"]:
		var v := str(card.get(f, ""))
		if v != "" and not CardDB.is_card_back_image(card.get(f, null), card):
			return "common/card/" + v
	return ""

func _spend_budget() -> bool:
	for i in 10:
		Assets.texture_card_deferred("common/card/zz_face_hold_miss_%d.png" % i, "")
	var sentinel: Texture2D = Assets.texture_card_deferred("common/card/zz_face_hold_sentinel.png", "")
	return sentinel == null

func _sig(t: Texture2D) -> String:
	if t == null:
		return "null"
	var img: Image = t.get_image()
	if img == null:
		return "noimg"
	var data := img.get_data()
	var h := 0
	for i in mini(data.size(), 4096):
		h = (h * 33 + int(data[i])) & 0x7fffffff
	return "%dx%d:%08x" % [img.get_width(), img.get_height(), h]
