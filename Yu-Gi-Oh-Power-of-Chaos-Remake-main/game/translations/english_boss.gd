extends RefCounted
## English display wording: every "God", "Goddess", "Deity" and "Divine" reads "Boss".
## Applies to English text read from the data pack, which this repo cannot edit.
## Extra cards (assets/cards/extra_cards.json) carry the new wording directly.
##
## It is also the only way to give a pack row a name the pack does not have. 1250, 1251, 1257 and
## 1258 ship with names.eng and names.ara both empty (measured 2026-12-16 in CardDB), so with
## nothing here they render with no name at all and cannot be found by name anywhere the card list
## searches - the four that a client sweep could not bring on screen. Their Arabic names are
## already in translations/arabic-cards.json, so only the English side was missing. Every name
## below is the source's official one, the same string the printed face carries: not a rename and
## not a translation, so it says nothing about the Boss wording above.

const NAME_BY_ID := {
	108: "Boss with the Third Eye",
	428: "Boss of Whim",
	# No name in the pack: the official English name, as printed on the card's own face.
	1250: "Swift Gaia the Fierce Knight",
	1251: "Obnoxious Celtic Guard",
	1257: "Masked Beast Des Gardius",
	1258: "The Mask of Remnants",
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
