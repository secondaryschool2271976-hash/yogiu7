extends SceneTree

## Throwaway probe: decode three entries of assets/cards/card_art_b64.json through the
## engine's own WEBP decoder, the same call Assets uses, and dump them as PNGs so the
## pixels can be looked at. Not part of the corpus and never committed.

func _init() -> void:
	var path := "res://assets/cards/card_art_b64.json"
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		print("PROBE FAILED: cannot read ", path)
		quit(1)
		return
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		print("PROBE FAILED: json did not parse")
		quit(1)
		return
	var art: Dictionary = (data as Dictionary).get("art", {})
	print("PROBE entries=", art.size())
	for key in ["3990", "3991", "3992", "ad_11587414"]:
		if not art.has(key):
			print("PROBE ", key, " absent")
			continue
		var entry: Variant = art[key]
		var b64: String = entry[0] if typeof(entry) == TYPE_ARRAY else str(entry)
		var bytes := Marshalls.base64_to_raw(b64)
		var img := Image.new()
		var err := img.load_webp_from_buffer(bytes)
		if err != OK:
			print("PROBE ", key, " DECODE FAILED err=", err, " bytes=", bytes.size())
			continue
		img.convert(Image.FORMAT_RGBA8)
		var out := "/tmp/card_art_probe_%s.png" % key
		var save_err := img.save_png(out)
		print("PROBE %-12s bytes=%d size=%dx%d decode=ok png=%s err=%d" % [key, bytes.size(), img.get_width(), img.get_height(), out, save_err])
	quit(0)
