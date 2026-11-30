extends RefCounted
## Offline vague card search for the title-screen assistant.
## Matches direct words, multilingual synonyms, and effect phrases already stored in CardDB.

const MAX_SCORED_TOKENS := 5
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


static func _query_tokens(query: String) -> Array[String]:
	var out: Array[String] = []
	for token in _norm(query).split(" ", false):
		if token.length() < 2 or STOP_WORDS.has(token):
			continue
		if not out.has(token):
			out.append(token)
	return out.slice(0, MAX_SCORED_TOKENS)


static func _dictionary_values(value: Variant, out: PackedStringArray) -> void:
	if value is Dictionary:
		for raw: Variant in value.values():
			out.append(str(raw))


static func _haystack(card: Dictionary) -> String:
	var parts := PackedStringArray()
	_dictionary_values(card.get("names", {}), parts)
	_dictionary_values(card.get("descriptions", {}), parts)
	parts.append(str(card.get("internal_id", "")))
	parts.append(str(card.get("password", card.get("code", ""))))
	return _norm(" ".join(parts))


static func _term_hit(haystack: String, term: String) -> bool:
	var normalized := _norm(term)
	if normalized == "":
		return false
	if haystack.contains(normalized):
		return true
	# Simple English suffix stemming covers vague phrases such as "steals" -> "steal".
	if normalized.ends_with("s") and normalized.length() > 3 and haystack.contains(normalized.left(-1)):
		return true
	return false


static func search(query: String, limit := 12) -> Array[Dictionary]:
	var tokens := _query_tokens(query)
	if tokens.is_empty():
		return []
	var scored: Array[Dictionary] = []
	for card: Dictionary in CardDB.cards:
		var haystack := _haystack(card)
		var score := 0
		for token: String in tokens:
			if _term_hit(haystack, token):
				score += 5
		for intent: Dictionary in INTENTS:
			var intent_hit := false
			for trigger: String in intent["triggers"]:
				if _term_hit(_norm(query), trigger):
					intent_hit = true
					break
			if not intent_hit:
				continue
			score += 8
			for term: String in intent["terms"]:
				if _term_hit(haystack, term):
					score += 10
			for card_name: String in intent["names"]:
				if _term_hit(haystack, card_name):
					score += 16
		if score > 0:
			var names: Dictionary = card.get("names", {})
			scored.append({
				"card": card,
				"score": score,
				"sort": CardDB.name_sort_rank(card),
				"name": str(names.get("eng", names.get("spa", names.get("ara", "")))),
			})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return int(a["sort"]) < int(b["sort"])
	)
	var out: Array[Dictionary] = []
	for i in mini(limit, scored.size()):
		out.append(scored[i]["card"])
	return out
