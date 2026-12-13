class_name PlayerName
extends RefCounted
## The player name cap: 12 letters, for each player. His rule, 13 Dec.
##
## ONE OWNER for the number, because the cap has to be the same in a field, in the save and on the
## relay, or a modified client walks straight past it.
##
## MARKS ARE FREE. A harakah is not a letter: Arabic names carry them as a matter of course, so a name
## written with tashkeel would otherwise show four visible letters where a plain name shows twelve.
## cap() counts base characters and lets combining marks through, and MAX_CODEPOINTS is the hard
## ceiling on the whole string so the free marks cannot be used to stuff the field instead.
##
## Godot's String is UTF-32 and length()/substr() index characters, so nothing here cuts in the middle
## of a character. The relay counts code points the same way with Array.from().

const MAX := 12
## Marks do not count towards MAX, so the string itself needs a ceiling: 12 base characters plus their
## marks fits comfortably inside this.
const MAX_CODEPOINTS := 24


## Trim, drop control characters, then cut to MAX base characters, keeping the marks that belong to
## the characters that survive.
static func cap(value: String) -> String:
	var cleaned := _clean(value)
	var out := ""
	var base := 0
	for i in cleaned.length():
		var cp := cleaned.unicode_at(i)
		if not _is_mark(cp) and not _is_zero_width(cp):
			base += 1
		if base > MAX:
			break
		out += cleaned.substr(i, 1)
	if out.length() > MAX_CODEPOINTS:
		out = out.left(MAX_CODEPOINTS)
	return out.strip_edges()


## True when cap() would change this name, so a caller can persist the shortened form once instead of
## rewriting it on every load.
static func needs_cap(value: String) -> bool:
	return cap(value) != value


## Keep a field inside the cap while it is being typed, not only when it is saved. The field's own
## max_length is the code-point ceiling (so marks are not blocked at the keyboard), and cap() does the
## letter count on every change. The caret is put back where it was, because assigning text moves it.
static func enforce_live(edit: LineEdit) -> void:
	edit.max_length = MAX_CODEPOINTS
	var apply := func() -> void:
		var capped := cap(edit.text)
		if capped == edit.text:
			return
		var caret := edit.caret_column
		edit.text = capped
		edit.caret_column = mini(caret, capped.length())
	edit.text_changed.connect(apply)
	# Belt and braces: a field that leaves with a 13th letter in it snaps back even if a platform or an
	# input method inserts text without going through text_changed.
	edit.focus_exited.connect(apply)
	edit.text_submitted.connect(func(_t: String) -> void: apply.call())


static func _clean(value: String) -> String:
	var out := ""
	for i in value.length():
		var cp := value.unicode_at(i)
		out += " " if (cp < 0x20 or cp == 0x7F) else value.substr(i, 1)
	return out.strip_edges()


static func _is_zero_width(cp: int) -> bool:
	return (cp >= 0x200B and cp <= 0x200D) or cp == 0xFEFF


## Combining marks: the Arabic, Hebrew and Syriac ranges, the generic combining blocks, and the
## Arabic mark ranges that sit in the presentation-forms area. Anything in here is free.
static func _is_mark(cp: int) -> bool:
	if cp >= 0x0300 and cp <= 0x036F: return true      # combining diacritical marks
	if cp >= 0x0483 and cp <= 0x0489: return true      # Cyrillic combining
	if cp >= 0x0591 and cp <= 0x05C7: return true      # Hebrew points
	if cp >= 0x0610 and cp <= 0x061A: return true      # Arabic signs
	if cp >= 0x064B and cp <= 0x065F: return true      # Arabic harakat (fatha, damma, kasra, shadda, sukun...)
	if cp == 0x0670: return true                       # superscript alef
	if cp >= 0x06D6 and cp <= 0x06DC: return true      # small high marks
	if cp >= 0x06DF and cp <= 0x06E4: return true      # small high marks
	if cp >= 0x06E7 and cp <= 0x06E8: return true      # small high marks
	if cp >= 0x06EA and cp <= 0x06ED: return true      # Arabic empty centre / angle marks
	if cp >= 0x0730 and cp <= 0x074A: return true      # Syriac points
	if cp >= 0x07A6 and cp <= 0x07B0: return true      # Thaana
	if cp >= 0x07EB and cp <= 0x07F3: return true      # NKo combining
	if cp >= 0x0816 and cp <= 0x082D: return true      # Samaritan marks
	if cp >= 0x08D3 and cp <= 0x08FF: return true      # Arabic extended-A marks
	if cp >= 0x1AB0 and cp <= 0x1AFF: return true      # combining diacritical marks extended
	if cp >= 0x1DC0 and cp <= 0x1DFF: return true      # combining diacritical marks supplement
	if cp >= 0x20D0 and cp <= 0x20F0: return true      # combining marks for symbols
	if cp >= 0xFE20 and cp <= 0xFE2F: return true      # combining half marks
	return false
