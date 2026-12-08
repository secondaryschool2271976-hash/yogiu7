extends SceneTree
## Three cells for CardDB.text_of / names_a_destiny_hero, no cards and no duel involved.
## CTM-1 a card whose text names a specific Destiny HERO -> true
## CTM-2 a card whose text says "a Destiny HERO monster" generically -> false (by-name vs by-archetype)
## CTM-3 an id that is not a card -> false, and the cell says missing text reads as "names nothing"
func _initialize() -> void:
	var db = load("res://autoload/card_db.gd").new()
	db.load_db()
	var ok: bool = not db.by_id(3687).is_empty()
	print("LOAD ok=", ok)
	var fails := 0
	var t1: String = db.text_of(3687)
	var r1: bool = db.names_a_destiny_hero(3687)
	print("CTM-1 text has 'Destiny HERO - Dreadmaster'=", t1.contains("Destiny HERO - Dreadmaster"), " names_a_destiny_hero=", r1, " -> ", "GREEN" if r1 else "RED")
	if not r1: fails += 1
	var t2: String = db.text_of(3688)
	var r2: bool = db.names_a_destiny_hero(3688)
	print("CTM-2 3688 text has archetype phrase=", t2.contains("Destiny HERO"), " names_a_destiny_hero=", r2, " -> ", "GREEN" if not r2 else "RED")
	if r2: fails += 1
	var t3: String = db.text_of(999999)
	var r3: bool = db.names_a_destiny_hero(999999)
	print("CTM-3 missing id text='", t3, "' names_a_destiny_hero=", r3, " -> ", "GREEN" if not r3 else "RED")
	if r3: fails += 1
	print("CTM SUMMARY fails=", fails)
	quit()
