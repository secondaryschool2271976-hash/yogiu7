extends Node
## Probe: which face does the GAME draw for an id, per text language?
## Sets Assets.lang, asks CardDB.card_texture() for the real texture, then identifies which candidate
## file it equals by mean absolute pixel distance against each candidate loaded the same way.
##   godot --headless --path game res://tests/zz_face_lang_probe.tscn -- --data=/tmp/data --ids=1504,260

var _ids: Array = []
var _webp: Array = []


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	for s in _arg("ids", "").split(",", false):
		_ids.append(int(s))
	for s in _arg("webp", "").split(",", false):
		_webp.append(s)
	_run.call_deferred()


func _stem(v: Variant) -> String:
	if v == null:
		return ""
	var s := str(v)
	if s == "" or s == "<null>":
		return ""
	return s.get_file().get_basename().to_lower()


func _cand_stems(card: Dictionary) -> Array:
	var ordered: Array = []
	var arab := _stem(card.get("arab_image", null))
	var orig := _stem(card.get("image", null))
	if arab != "":
		ordered.append(arab)
	if orig != "":
		ordered.append(orig)
	var out: Array = []
	for s in ordered:
		if str(s).begins_with("ad_"):
			out.append("en_" + str(s).substr(3))
	for s in ordered:
		out.append(s)
	return out


func _texture_for(rel: String) -> Texture2D:
	var info: Dictionary = Assets._card_pack_lookup(rel)
	if not info.is_empty():
		return Assets._load_card_pack_texture(info)
	return Assets.texture(rel)


func _mad(a: Texture2D, b: Texture2D) -> float:
	var ia := a.get_image()
	var ib := b.get_image()
	if ia == null or ib == null or ia.get_size() != ib.get_size():
		return 999.0
	ia.convert(Image.FORMAT_RGBA8)
	ib.convert(Image.FORMAT_RGBA8)
	var da := ia.get_data()
	var db := ib.get_data()
	if da.size() != db.size() or da.size() == 0:
		return 999.0
	var acc := 0.0
	var n := da.size()
	var step := 41
	var k := 0
	for i in range(0, n, step):
		acc += absf(float(da[i]) - float(db[i]))
		k += 1
	return acc / float(maxi(1, k))


func _identify(tex: Texture2D, card: Dictionary) -> String:
	if tex == null:
		return "NULL"
	var best := ""
	var best_d := 999.0
	var report: Array = []
	for stem in _cand_stems(card):
		for prefix in ["common/card/", "common/mini/"]:
			for ext in [".webp", ".jpg"]:
				var rel: String = str(prefix) + str(stem) + str(ext)
				if not Assets.exists(rel):
					continue
				var other := _texture_for(rel)
				if other == null:
					continue
				var d := _mad(tex, other)
				report.append("%s:%.2f" % [rel.get_file(), d])
				if d < best_d:
					best_d = d
					best = rel
	return "%s (mad=%.2f) [%s]" % [best if best != "" else "NONE", best_d, ", ".join(report)]


func _names() -> void:
	var man: Variant = JSON.parse_string(FileAccess.get_file_as_string(_arg("names", "/tmp/work/batch1_manifest.json")))
	if not man is Array:
		return
	print("NAME_CHECK")
	var bad := 0
	for m: Dictionary in man:
		var id := int(m["iid"])
		var card: Dictionary = CardDB.by_id(id)
		var drawn := str(m["name"])
		var engine := CardTranslations.text(card, "names", "eng")
		var by_name := CardDB.name_of(id, "e")
		var ok: bool = drawn == engine or drawn == by_name
		if not ok:
			bad += 1
		print("  id=%d drawn=[%s] translations=[%s] name_of=[%s] match=%s" % [id, drawn, engine, by_name, str(ok)])
	print("NAME_CHECK mismatches=%d of %d" % [bad, man.size()])


func _run() -> void:
	print("PROBE cards=", CardDB.cards.size(), " extras=", CardDB.extra_cards.size())
	for lang in ["e", "a"]:
		Assets.lang = lang
		print("LANG ", lang, " text_language=", Assets.text_language())
		for id in _ids:
			var card: Dictionary = CardDB.by_id(int(id))
			var tex: Texture2D = CardDB.card_texture(int(id), false, false)
			var size := Vector2.ZERO if tex == null else tex.get_size()
			print("  id=%d size=%s from=%s" % [int(id), str(size), _identify(tex, card)])
	if not _webp.is_empty():
		print("WEBP_DECODE")
		for rel in _webp:
			var info: Dictionary = Assets._card_pack_lookup(rel)
			var buf: PackedByteArray = PackedByteArray()
			if not info.is_empty():
				buf = Assets._read_card_pack_bytes(str(info["stem"]), str(info["entry"]))
			else:
				var p := Assets.resolve(rel)
				if p != "":
					buf = FileAccess.get_file_as_bytes(p)
			if buf.is_empty():
				print("  %s MISSING" % rel)
				continue
			var im := Image.new()
			var err := im.load_webp_from_buffer(buf)
			print("  %s err=%d size=%s bytes=%d" % [rel, err, str(im.get_size()), buf.size()])
	_names()
	print("PROBE_DONE")
