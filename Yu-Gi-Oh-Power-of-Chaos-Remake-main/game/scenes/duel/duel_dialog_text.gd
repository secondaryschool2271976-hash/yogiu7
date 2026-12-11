extends RefCounted
## Composición nativa compartida: 5417e0/53fac0/53fb40/53f9f0.
## Las marcas @0-@9 las convierte 5415c0 en etiquetas de color con la tabla de cada juego
## (Yugi 0x59e148, Kaiba 0x5a1228, Joey 0x5dda6c): @1-@9 abren <FONT color>, @0 la cierra.
## Una "@" sin cifra detrás se queda tal cual, también en el original.
const MARKS := {
	"yugi": ["#ffffff", "#7dd1ff", "#ff7ddd", "#ff00ff", "#00ff00", "#ffff00", "#3560dc", "#000000", "#808080"],
	"kaiba": ["#ffffff", "#7dd1ff", "#ff7ddd", "#ff00ff", "#00ff00", "#ffff00", "#3560dc", "#000000", "#808080"],
	"joey": ["#ffffff", "#8cffd8", "#fa8fe2", "#ff00ff", "#00ff00", "#ffff00", "#3560dc", "#000000", "#808080"],
}


## Texto del cuadro; con keep_marks conserva las marcas @n para dibujarlas con `runs`.
static func format(dialogs: Array, d: Dictionary, keep_marks := false) -> String:
	var raw := _compose(dialogs, d)
	var pages: PackedStringArray = []
	for page in raw.split("<HR>", false):
		page = page.replace("<BR>", "\n").replace("\r", "")
		if not keep_marks:
			page = strip_marks(page)
		page = page.strip_edges()
		if strip_marks(page).strip_edges() != "":
			pages.append(page)
	var out: String = "\n".join(pages)
	return ArabicDialogs.translate_formatted(out) if Assets.lang == "a" else out


## Componer antes de normalizar saltos: un fragmento <BR> no debe desaparecer.
static func _compose(dialogs: Array, d: Dictionary) -> String:
	var msg := int(d.get("msg", -1))
	var raw: String = str(d.literal) if d.has("literal") else (String(dialogs[msg]) if msg >= 0 and msg < dialogs.size() else "")
	var tribs := int(d.get("tribs", 0))
	if tribs > 0 and msg == 2:
		raw = _with_tribute_count(raw, tribs)
	for s: Dictionary in d.get("subs", []):
		if s.has("card"):
			raw = _replace_first(raw, "%s", CardDB.name_of(int(s["card"])))
		elif s.has("msg"):
			var id := int(s["msg"])
			raw = _replace_first(raw, "%s", String(dialogs[id]) if id >= 0 and id < dialogs.size() else "")
		elif s.has("d"):
			raw = _replace_first(raw, "%d", str(int(s["d"])))
		elif s.has("append"):
			var id := int(s["append"])
			raw += "<BR>" + (String(dialogs[id]) if id >= 0 and id < dialogs.size() else "")
		elif s.get("prefix_break", false):
			raw = "<BR>" + raw
	for suffix: Dictionary in d.get("suffixes", []):
		raw += _compose(dialogs, suffix)
	return raw


static func strip_marks(text: String) -> String:
	return RegEx.create_from_string("@[0-9]").sub(text, "", true)


## Trozos [texto, Color] de `text` sin marcas. Las etiquetas se anidan como en HTML: @0 vuelve
## al color anterior y una sin cerrar sigue hasta el final.
static func runs(text: String, game: String, base := Color(1, 1, 1)) -> Array:
	var colors: Array = MARKS.get(game, MARKS["yugi"])
	var stack: Array[Color] = [base]
	var out := []
	var from := 0
	var at := 0
	while at < text.length():
		var digit := text.unicode_at(at + 1) - 0x30 if at + 1 < text.length() else -1
		if text[at] == "@" and digit >= 0 and digit <= 9:
			if at > from:
				out.append([text.substr(from, at - from), stack[-1]])
			if digit == 0:
				if stack.size() > 1: stack.pop_back()
			else:
				stack.append(Color(colors[digit - 1]))
			at += 2
			from = at
		else:
			at += 1
	if at > from:
		out.append([text.substr(from, at - from), stack[-1]])
	return out


static func _replace_first(text: String, what: String, with: String) -> String:
	var at := text.find(what)
	return text if at < 0 else text.substr(0, at) + with + text.substr(at + what.length())


## The stock "Summoning this monster requires 2 Tributes" text (message 2) with the real number for 3/5-Tribute cards
## ("@32" is colour mark @3 + the number; other languages have the bare number).
## ARABIC ARRIVES TRANSLATED. Assets.dialog_texts() localises for lang "a" before this runs, so in Arabic the numeral
## is already a word and the only "2" left in the sentence is the mark index inside the Summon mark. The old digit pass
## found that 2 and wrote the count into it, which is why a 3-Tribute prompt came out with the dual AND with its Summon
## mark rewritten to @3 (measured 2026-12-09, zz_3654_prompt.json). So for Arabic the count replaces the whole noun
## phrase, which is also the only way to reach the 3-10 plural: Arabic picks the noun form from the count. The mark
## guard below keeps every other language's digit pass off the mark indexes.
static func _with_tribute_count(raw: String, n: int) -> String:
	if raw.contains("@32"):
		return raw.replace("@32", "@3" + str(n))
	var arabic_phrase := ""
	if n == 1:
		arabic_phrase = "تضحية واحدة"
	elif n == 2:
		arabic_phrase = "تضحيتين"
	elif n <= 10:
		arabic_phrase = str(n) + " تضحيات"
	else:
		arabic_phrase = str(n) + " تضحية"
	for old in ["تضحية واحدة", "تضحيتين", "تضحيات", "تضحية"]:
		var at_ar := raw.find(old)
		if at_ar >= 0:
			var head := raw.substr(0, at_ar)
			# The count rules for 3 and 5 already carry the numeral ("@35 تضحيات"), so a numeral in front of the phrase
			# is dropped before the phrase is rewritten: otherwise the sentence reads "5 5 تضحيات".
			var prefix := str(n) + " "
			if n >= 3 and head.ends_with(prefix):
				head = head.substr(0, head.length() - prefix.length())
			return head + arabic_phrase + raw.substr(at_ar + old.length())
	var arabic_digits := ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
	for from in ["2", "٢"]:
		var at := raw.find(from)
		if at >= 0:
			var num: String = str(n) if from == "2" else arabic_digits[clampi(n, 0, 9)]
			return raw.substr(0, at) + num + raw.substr(at + 1)
	return raw
