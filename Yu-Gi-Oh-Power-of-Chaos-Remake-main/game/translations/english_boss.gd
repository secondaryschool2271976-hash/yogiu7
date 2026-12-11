extends RefCounted
## English display wording: every "God", "Goddess", "Deity" and "Divine" reads "Boss".
## Applies to English text read from the data pack, which this repo cannot edit.
## Extra cards (assets/cards/extra_cards.json) carry the new wording directly.

const NAME_BY_ID := {
	108: "Boss with the Third Eye",
	428: "Boss of Whim",
}


static func card_name(internal_id: int) -> String:
	return String(NAME_BY_ID.get(internal_id, ""))


## Dialog table strings (type "Divine-Beast", attribute "DIVINE").
static func localize_dialog_array(source: Array) -> Array:
	var out: Array = source.duplicate()
	for i in out.size():
		if out[i] is String:
			out[i] = localize(String(out[i]))
	return out


static func localize(s: String) -> String:
	s = s.replace("Divine-Beast", "Boss-Beast")
	if s == "DIVINE":
		return "BOSS"
	return s
