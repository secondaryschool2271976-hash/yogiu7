extends RefCounted
## Offline vague card search for the title-screen assistant.
## Full-text search over every card: all query words are matched against the complete
## name and description text (Arabic, Spanish, English). INTENTS are only a score bonus.

const MAX_QUERY_TOKENS := 24
const STOP_WORDS := [
	"a", "an", "the", "that", "this", "it", "card", "cards", "monster", "monsters",
	"me", "my", "i", "you", "your", "to", "of", "for", "with", "from", "and", "or", "can",
	"una", "un", "el", "la", "los", "las", "que", "carta", "cartas", "monstruo", "monstruos",
	"para", "con", "del", "de", "y", "o",
	"كارت", "كروت", "بطاقة", "بطاقات", "وحش", "وحوش", "التي", "الذي", "من", "في", "على", "عن", "مع", "او", "أو", "و",
]

const INTENTS := [
	{
		"triggers": ["steal", "steals", "snatch", "control", "controls", "take over", "takeover", "seize", "rob", "robar", "roba", "controlar", "يسرق", "سرقة", "يتحكم", "تحكم", "يسيطر", "سيطرة"],
		"terms": ["take control", "gain control", "switch control", "change control", "control of", "controls", "control"],
		"names": ["change of heart", "snatch steal", "brain control", "mind control", "creature swap", "enemy controller"],
	},
	{
		"triggers": ["destroy", "destroys", "wipe", "remove", "kill", "explotar", "destruir", "destruye", "eliminar", "يدمر", "تدمير", "يزيل", "ازالة"],
		"terms": ["destroy", "destroys", "destroy all", "destroy 1", "destroy target", "remove from field"],
		"names": ["dark hole", "raigeki", "torrential tribute", "mirror force", "fissure", "man-eater bug"],
	},
	{
		"triggers": ["draw", "draws", "draw two", "more cards", "extra cards", "robar cartas", "roba dos", "robar dos", "يسحب", "سحب", "بطاقتين"],
		"terms": ["draw 2", "draw two", "draw cards", "draw 1", "draw a card"],
		"names": ["pot of greed", "graceful charity", "card of sanctity", "upstart goblin"],
	},
	{
		"triggers": ["revive", "revives", "bring back", "return from grave", "graveyard", "resucitar", "revivir", "cementerio", "يحيي", "يعيد", "مقبرة"],
		"terms": ["special summon from your graveyard", "from the graveyard", "return from your graveyard", "graveyard to the field"],
		"names": ["monster reborn", "premature burial", "call of the haunted"],
	},
	{
		"triggers": ["negate", "negates", "cancel", "counter", "stop effect", "negar", "niega", "cancelar", "contra", "يلغي", "الغاء", "ينفي"],
		"terms": ["negate", "negates", "negated", "counter", "cannot activate"],
		"names": ["magic jammer", "trap jammer", "solemn judgment", "seven tools of the bandit"],
	},
	{
		"triggers": ["burn", "damage", "life points", "lp", "daño", "dano", "puntos de vida", "يحرق", "ضرر", "نقاط حياة"],
		"terms": ["inflict damage", "inflicts damage", "life points", "damage to your opponent"],
		"names": ["hinotama", "sparks", "ookazi", "tremendous fire", "ceasefire"],
	},
	{
		"triggers": ["search", "searches", "find", "add from deck", "deck to hand", "buscar", "busca", "anadir", "añadir", "يبحث", "بحث", "يضيف"],
		"terms": ["add 1", "add to your hand", "from your deck to your hand", "search your deck"],
		"names": ["sangan", "witch of the black forest", "mystic tomato", "giant rat"],
	},
	{
		"triggers": ["banish", "banishes", "remove from play", "desterrar", "destierra", "remover del juego", "ينفي", "نفي", "يستبعد"],
		"terms": ["banish", "banishes", "remove from play", "removed from play"],
		"names": ["dark core", "d.d. warrior lady", "banisher of the light"],
	},
	{
		"triggers": ["protect", "protection", "cannot be destroyed", "safe", "proteger", "protege", "no puede ser destruido", "يحمي", "حماية", "لا يدمر"],
		"terms": ["cannot be destroyed", "cannot be targeted", "not destroyed", "protect"],
		"names": ["marshmallon", "spirit reaper", "waboku", "swords of revealing light"],
	},
	{
		"triggers": ["fusion", "fuse", "combines", "combine", "fusionar", "fusiona", "combinar", "يدمج", "دمج", "اندماج"],
		"terms": ["fusion summon", "fusion material", "polymerization", "fuse"],
		"names": ["polymerization", "fusion gate", "miracle fusion"],
	},
]


static func _norm(raw: String) -> String:
	return CardDB.normalize_search_text(raw)


static var _stop_norm: Array[String] = []
static var _hay: PackedStringArray = PackedStringArray()
static var _hay_names: PackedStringArray = PackedStringArray()
static var _hay_count := -1


static func _norm(raw: String) -> String:
	return CardDB.normalize_search_text(raw)


static func _is_stop(t: String) -> bool:
	if _stop_norm.is_empty():
		for w: String in STOP_WORDS:
			_stop_norm.append(_norm(w))
	return _stop_norm.has(t)


static func _query_tokens(query: String) -> Array[String]:
	var all: Array[String] = []
	var kept: Array[String] = []
	for token in _norm(query).split(" ", false):
		var t := token.strip_edges()
		# Strip punctuation at the ends (Arabic comma/question mark included).
		while t.length() > 0 and ".,;:!?\"'()[]،؛؟".contains(t[0]):
			t = t.substr(1)
		while t.length() > 0 and ".,;:!?\"'()[]،؛؟".contains(t[t.length() - 1]):
			t = t.left(-1)
		if t.length() < 2 or all.has(t):
			continue
		all.append(t)
		if not _is_stop(t):
			kept.append(t)
	# Only fall back to stop words when nothing else is left.
	var out: Array[String] = kept if not kept.is_empty() else all
	return out.slice(0, MAX_QUERY_TOKENS)


## Variants of one word so Arabic prefixes/suffixes and English plurals still hit.
static func _variants(token: String) -> Array[String]:
	var out: Array[String] = [token]
	var is_ar := false
	for i in token.length():
		var c := token.unicode_at(i)
		if c >= 0x0600 and c <= 0x06ff:
			is_ar = true
			break
	if is_ar:
		var stem := token
		for pre in ["وال", "بال", "فال", "لل", "ال", "و", "ب", "ف", "ل"]:
			if stem.begins_with(pre) and stem.length() - pre.length() >= 3:
				stem = stem.substr(pre.length())
				break
		for suf in ["ات", "ون", "ين", "ان", "ه", "ي", "ة", "ا"]:
			if stem.ends_with(suf) and stem.length() - suf.length() >= 3:
				stem = stem.left(-suf.length())
				break
		if stem.length() >= 3 and not out.has(stem):
			out.append(stem)
		# Present-tense verb prefix (يرمي -> رمي).
		for pre in ["ي", "ت", "ن", "ا"]:
			if stem.begins_with(pre) and stem.length() >= 4:
				var s2 := stem.substr(1)
				if not out.has(s2):
					out.append(s2)
				break
	else:
		if token.length() > 3 and token.ends_with("es") and not out.has(token.left(-2)):
			out.append(token.left(-2))
		if token.length() > 3 and token.ends_with("s") and not out.has(token.left(-1)):
			out.append(token.left(-1))
		if token.length() > 4 and token.ends_with("ing") and not out.has(token.left(-3)):
			out.append(token.left(-3))
	return out


static func _field_text(card: Dictionary, field: String, parts: PackedStringArray) -> void:
	var values: Variant = card.get(field, {})
	if values is Dictionary:
		for raw: Variant in values.values():
			var v := str(raw)
			if v != "" and not parts.has(v):
				parts.append(v)
	# Arabic (and improved Spanish) text lives in the translation packs, not in card data.
	for lang in ["ara", "spa"]:
		var tr_text := CardDB.text(card, field, lang)
		if tr_text != "" and not parts.has(tr_text):
			parts.append(tr_text)


static func _ensure_index() -> void:
	var cards: Array = CardDB.cards
	if _hay_count == cards.size() and _hay.size() == cards.size():
		return
	_hay = PackedStringArray()
	_hay_names = PackedStringArray()
	_hay.resize(cards.size())
	_hay_names.resize(cards.size())
	for i in cards.size():
		var card: Dictionary = cards[i]
		var name_parts := PackedStringArray()
		var desc_parts := PackedStringArray()
		_field_text(card, "names", name_parts)
		_field_text(card, "descriptions", desc_parts)
		_hay_names[i] = _norm(" ".join(name_parts))
		_hay[i] = _norm(" ".join(name_parts + desc_parts) + " " + str(card.get("internal_id", "")) + " " + str(card.get("password", card.get("code", ""))))
	_hay_count = cards.size()


static func _term_hit(haystack: String, term: String) -> bool:
	var normalized := _norm(term)
	if normalized == "":
		return false
	return haystack.contains(normalized)


static func search(query: String, limit := 12) -> Array[Dictionary]:
	var tokens := _query_tokens(query)
	if tokens.is_empty():
		return []
	_ensure_index()
	var token_variants: Array = []
	for token: String in tokens:
		token_variants.append(_variants(token))
	var phrase := " ".join(tokens)
	# Intents are an optional bonus only; they never decide whether a card is a result.
	var norm_query := _norm(query)
	var active_intents: Array[Dictionary] = []
	for intent: Dictionary in INTENTS:
		for trigger: String in intent["triggers"]:
			if _term_hit(norm_query, trigger):
				active_intents.append(intent)
				break
	var cards: Array = CardDB.cards
	var scored: Array[Dictionary] = []
	for i in cards.size():
		var haystack: String = _hay[i]
		var name_hay: String = _hay_names[i]
		var matched := 0
		var score := 0
		for variants: Array in token_variants:
			for v: String in variants:
				if haystack.contains(v):
					matched += 1
					score += 10
					if name_hay.contains(v):
						score += 6
					break
		if matched == 0 and active_intents.is_empty():
			continue
		if matched > 0 and haystack.contains(phrase):
			score += 25
		# Cards matching more of the typed words always outrank partial matches.
		score += matched * matched * 20
		for intent: Dictionary in active_intents:
			var bonus := 0
			for term: String in intent["terms"]:
				if _term_hit(haystack, term):
					bonus += 4
			for card_name: String in intent["names"]:
				if _term_hit(name_hay, card_name):
					bonus += 8
			if matched > 0 or bonus > 0:
				score += bonus + (4 if matched > 0 else 0)
		if score > 0 and (matched > 0 or score >= 8):
			scored.append({"i": i, "score": score, "sort": CardDB.name_sort_rank(cards[i])})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return int(a["sort"]) < int(b["sort"])
	)
	var out: Array[Dictionary] = []
	for k in mini(limit, scored.size()):
		out.append(cards[int(scored[k]["i"])])
	return out
