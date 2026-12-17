extends Node
## Dev probe: how many cards' Arabic detail text does not fit the duel detail box?
## Replicates _setup_detail's label (yugi/kaiba layout: 172 px wide, 143 px tall, 14/15 px,
## line separation 3, RTL, word-smart wrap) and measures the height the same string needs.

const BOX_H := 143.0
const WIDTH := 172.0
const FLOOR := 12
const COLORS := {"name": "#ffff00", "type": "#00ff00", "body": "#ffffff"}

var _label := RichTextLabel.new()


func _ready() -> void:
	Assets.lang = "a"
	CardDB.load_db()
	CardTranslations.load_cache(false)
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_label.custom_minimum_size.x = WIDTH
	_label.size = Vector2(WIDTH, BOX_H)
	_label.text_direction = Control.TEXT_DIRECTION_RTL
	_label.add_theme_font_override("normal_font", Assets.ui_font())
	_label.add_theme_font_override("bold_font", Assets.ui_font(700))
	_label.add_theme_constant_override("line_separation", 3)
	add_child(_label)
	await get_tree().process_frame

	var seen := {}
	var cards: Array = []
	for c in CardDB.cards + CardDB.extra_cards:
		var id := int((c as Dictionary).get("internal_id", -1))
		if seen.has(id):
			continue
		seen[id] = true
		cards.append(c)
	print("FIT_PROBE cards=%d arabic_lang=%s" % [cards.size(), str(Assets.lang)])

	# Calibration: the card the live panel was measured on (internal 728) must come out at the
	# height the live label reported, or this probe is not asking the product's question.
	var cal := CardDB.by_id(728)
	if not cal.is_empty():
		var h14 := _measure(_text_for(cal), 14, 15)
		var live := 442.0
		print("FIT_PROBE calibrate internal=728 h14=%d lines=%d live_h=%d match=%s" % [
			int(h14), _label.get_line_count(), int(live), str(absi(int(h14) - int(live)) <= 6)])

	var over := {14: 0, 13: 0, 12: 0, 11: 0, 10: 0}
	var worst: Array = []
	var arabic_cards := 0
	for c in cards:
		var d: Dictionary = c
		if str(d.get("internal_id", "")) == "":
			continue
		var body := CardDB.text(d, "descriptions")
		if body == "":
			continue
		arabic_cards += 1
		var txt := _text_for(d)
		var h14 := _measure(txt, 14, 15)
		if h14 > BOX_H:
			over[14] += 1
			worst.append({"id": int(d.get("internal_id", 0)), "h": int(h14), "chars": body.length()})
		if _measure(txt, 13, 14) > BOX_H:
			over[13] += 1
		if _measure(txt, 12, 13) > BOX_H:
			over[12] += 1
		if _measure(txt, 11, 12) > BOX_H:
			over[11] += 1
		if _measure(txt, 10, 11) > BOX_H:
			over[10] += 1
	worst.sort_custom(func(a, b): return a.h > b.h)
	print("FIT_PROBE arabic_cards=%d box_h=%d over_14=%d over_13=%d over_12=%d over_11=%d over_10=%d" % [
		arabic_cards, int(BOX_H), over[14], over[13], over[12], over[11], over[10]])
	print("FIT_PROBE fit_at_14=%d fit_at_13=%d fit_at_12=%d fit_at_11=%d fit_at_10=%d" % [
		arabic_cards - over[14], arabic_cards - over[13], arabic_cards - over[12], arabic_cards - over[11], arabic_cards - over[10]])
	print("FIT_PROBE freed_going_to_12=%d freed_going_to_10=%d" % [over[14] - over[12], over[14] - over[10]])
	var top := worst.slice(0, 20)
	var parts: Array = []
	for w in top:
		parts.append("%d:h%d/c%d" % [w.id, w.h, w.chars])
	print("FIT_PROBE worst20_at14 " + " ".join(parts))
	get_tree().quit()


func _measure(text: String, size: int, bold: int) -> int:
	_label.add_theme_font_size_override("normal_font_size", size)
	_label.add_theme_font_size_override("bold_font_size", bold)
	_label.text = text
	var h := 0
	if _label.has_method("get_content_height"):
		h = int(round(_label.get_content_height()))
	if h <= 0:
		h = int(round(_label.get_combined_minimum_size().y))
	return h


func _text_for(card: Dictionary) -> String:
	var t := "[color=%s][b]%s[/b][/color]\n" % [COLORS.name, _bb(CardDB.text(card, "names"))]
	if card.get("category", "") == "monster" or Assets.lang == "a":
		t += "[color=%s]%s[/color]\n" % [COLORS.type, _bb(CardDB.type_text(card))]
	return t + "[color=%s]%s[/color]" % [COLORS.body, _bb(CardDB.text(card, "descriptions"))]


static func _bb(text: String) -> String:
	return text.replace("[", "[lb]")
