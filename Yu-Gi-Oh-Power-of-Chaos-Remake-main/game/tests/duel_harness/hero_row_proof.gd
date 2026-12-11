extends Node
## TEST-ONLY proof for a new extra_cards.json row: unlock_all on a clean save, collection, deck-editor rule,
## and the card face through the same CardDB.card_texture the duel uses. Run with --storage=<fresh dir>.

func _ready() -> void:
	var out_dir := "/downloads"
	print("== PROOF storage=%s" % Paths.storage_dir)
	SaveData.ensure_game("yugi", false)
	SaveData.unlock_all()
	var ids := [3182, 3183, 3184, 3185, 3186, 3187, 3188]
	for iid in ids:
		var card: Dictionary = CardDB.by_id(int(iid))
		var has_art: bool = CardDB.has_card_art(card)
		var count: int = SaveData.card_count(int(iid))
		# deck_editor.gd:412 rule, verbatim
		var editor_ok: bool = CardDB.has_card_art(card) and SaveData.card_count(int(iid)) > 0
		print("PROOF iid=%d name=%s count=%d art=%s editor_ok=%s image=%s" % [
			int(iid), str(card.get("names", {}).get("eng", "?")), count, str(has_art), str(editor_ok),
			str(card.get("image", ""))])
	var tex: Texture2D = CardDB.card_texture(3182)
	print("PROOF texture_ok=%s size=%s" % [str(tex != null), str(tex.get_size()) if tex != null else "-"])
	if tex != null:
		tex.get_image().save_png(out_dir.path_join("proof_card_3182.png"))
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.position = Vector2(0, 0)
	rect.size = Vector2(400, 580)
	add_child(rect)
	for _i in 6:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("proof_card_3182_viewport.png"))
	print("PROOF viewport=%s saved" % str(img.get_size()))
	get_tree().quit(0)
