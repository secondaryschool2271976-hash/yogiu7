class_name ReadyDecks
extends RefCounted
## Ready decks designed for this remake (not from the original game). Every deck is legal: 40-60
## main cards, at most 15 fusion cards, normal copy limits, no limited or forbidden card used more
## than once. Shown in the "Ready decks" section of the deck import dialog.

const PREFIX := "designed:"

const DECKS := {
	"aggressive": {
		"ar": "هجومي سريع", "es": "Agresivo", "en": "Fast Aggro",
		"main": [77, 77, 77, 25, 25, 25, 26, 26, 37, 37, 40, 40, 42, 42, 21, 21, 81, 81, 34, 292, 292, 51, 51, 73, 73, 2000, 300, 300, 301, 301, 303, 303, 1079, 1079, 1015, 1015, 1080, 1021, 1021, 1002, 1002, 1425, 1055, 1055],
		"fusion": [36, 14, 216],
	},
	"defensive": {
		"ar": "دفاعي", "es": "Defensivo", "en": "Wall Defense",
		"main": [235, 235, 73, 73, 73, 1049, 1049, 1201, 1201, 1201, 1123, 1123, 94, 94, 155, 155, 50, 50, 516, 516, 353, 353, 361, 361, 1043, 1043, 1016, 1016, 1055, 1055, 1055, 1002, 1002, 1002, 1425, 1425, 960, 960, 1131, 1131, 1323, 1323, 1136, 1136, 1094, 1094, 1021, 1021],
		"fusion": [],
	},
	"fusion": {
		"ar": "الدمج", "es": "Fusión", "en": "Fusion Power",
		"main": [1003, 1003, 1003, 37, 37, 37, 38, 38, 38, 15, 15, 3, 3, 3, 141, 141, 292, 292, 424, 424, 424, 21, 21, 21, 81, 81, 81, 2000, 2000, 2000, 1040, 1040, 1547, 1547, 1079, 1079, 1015, 1015, 1002, 1002, 1021, 1021, 1055, 1055, 1080, 1008],
		"fusion": [36, 68, 14, 612, 216, 379],
	},
	"control": {
		"ar": "سيطرة السحر والفخاخ", "es": "Control de Magia y Trampas", "en": "Spell & Trap Control",
		"main": [427, 427, 1053, 1053, 1123, 1123, 759, 759, 1079, 1079, 1079, 1080, 1080, 1080, 1094, 1094, 1094, 1009, 1009, 1009, 1004, 1004, 1001, 1001, 1029, 1029, 1029, 1030, 1030, 1031, 1031, 1028, 1002, 1002, 1002, 1425, 1425, 1321, 1321, 1180, 1033, 1323, 1157, 1157, 1021, 1021],
		"fusion": [],
	},
	"mixed": {
		"ar": "متوازن", "es": "Mixto", "en": "Balanced Mix",
		"main": [34, 34, 34, 759, 759, 2000, 2000, 2000, 21, 21, 81, 81, 37, 37, 40, 40, 427, 427, 1079, 1079, 1080, 1008, 1021, 1021, 1002, 1002, 1425, 1055, 1055, 1029, 1029, 1017, 1003, 1003, 73, 73, 77, 77, 25, 25, 26, 26, 42, 42, 1015, 1015, 1040],
		"fusion": [216, 36, 379],
	},
	"exodia": {
		"ar": "إكسوديا المحرم", "es": "Exodia el Prohibido", "en": "Forbidden Exodia",
		"desc_ar": "اجمع القطع الخمس لإكسوديا واسحب بطاقاتك بسرعة خلف جدران دفاعية تعيق الخصم.", "desc_es": "Reúne las 5 piezas de Exodia robando rápido tras muros defensivos.", "desc_en": "Gather the 5 Exodia pieces with fast draw power behind defensive walls.",
		"main": [20, 17, 19, 16, 18, 1010, 968, 1221, 1065, 1447, 1447, 1447, 47, 573, 347, 1056, 1323, 1323, 1323, 1049, 1049, 1049, 1055, 1055, 1055, 960, 960, 335, 336, 1008, 590, 590, 427, 427, 427, 101, 101, 361, 361, 1201, 1201],
		"fusion": [],
	},
	"blue_eyes": {
		"ar": "التنين الأبيض أزرق العينين", "es": "Dragón Blanco de Ojos Azules", "en": "Blue-Eyes Assault",
		"desc_ar": "استدعِ التنين الأبيض بسرعة عبر سيد التنانين والفلوت، وأنهِ المباراة بالتنين المطلق.", "desc_es": "Invoca al Dragón Blanco rápido con el Señor de D. y la Flauta; remata con el Definitivo.", "desc_en": "Summon Blue-Eyes fast with Lord of D. and the Flute, then finish with the Ultimate Dragon.",
		"main": [2000, 2000, 2000, 740, 740, 740, 966, 966, 966, 1003, 1003, 1003, 705, 705, 736, 736, 81, 81, 424, 424, 424, 108, 108, 1129, 1129, 336, 335, 1027, 1008, 1056, 1068, 1061, 573, 47, 1055, 1055, 1117, 1117, 1049, 1055],
		"fusion": [379, 379, 379, 216, 216, 68, 68],
	},
	"fusion_gate": {
		"ar": "بوابة الاندماج", "es": "Puerta de Fusión", "en": "Fusion Gate Swarm",
		"desc_ar": "ادمج وحوشًا قوية بلا توقف عبر بوابة الاندماج والبوليمريزيشن ومواد سهلة البحث.", "desc_es": "Fusiona sin parar con la Puerta de Fusión, Polimerización y materiales fáciles de buscar.", "desc_en": "Fuse nonstop with Fusion Gate and Polymerization using easy-to-search materials.",
		"main": [1547, 1547, 1547, 1003, 1003, 1003, 424, 424, 424, 3, 3, 3, 15, 15, 15, 37, 37, 38, 38, 21, 21, 81, 81, 108, 108, 108, 268, 268, 268, 573, 47, 336, 335, 1056, 1027, 1008, 1065, 968, 1055, 1010],
		"fusion": [612, 612, 612, 68, 68, 68, 36, 36, 36, 216, 216, 216, 379],
	},
	"ritual": {
		"ar": "طقوس ريلينكويشد", "es": "Ritual de Relinquished", "en": "Relinquished Ritual",
		"desc_ar": "اسرق وحوش خصمك بريلينكويشد وطقوسه، وابحث عنها بسنجو وطائر سونيك.", "desc_es": "Roba los monstruos del rival con Relinquished; búscalos con Senju y Sonic Bird.", "desc_en": "Steal the opponent's monsters with Relinquished, searched by Senju and Sonic Bird.",
		"main": [730, 730, 730, 958, 958, 958, 1109, 1109, 1109, 1122, 1122, 1122, 1333, 721, 720, 573, 47, 500, 500, 500, 601, 601, 1049, 1049, 1049, 540, 540, 347, 1056, 336, 335, 1008, 1027, 1323, 1323, 968, 1010, 1065, 427, 427],
		"fusion": [1334, 1334, 706],
	},
	"burn": {
		"ar": "الحرق المباشر", "es": "Quemadura Directa", "en": "Direct Burn",
		"desc_ar": "أنقص نقاط حياة خصمك مباشرة بالسحر والفخاخ دون خوض قتال حقيقي.", "desc_es": "Resta los LP del rival directamente con magia y trampas, sin batalla real.", "desc_en": "Burn the opponent's LP directly with spells and traps, skipping real combat.",
		"main": [343, 343, 343, 346, 346, 346, 344, 344, 344, 342, 342, 342, 1150, 1038, 1038, 1038, 1045, 1045, 1305, 1305, 1305, 1140, 1140, 1114, 1114, 1114, 1049, 1049, 500, 500, 1323, 1323, 347, 1056, 335, 336, 1028, 1028, 1030, 1030],
		"fusion": [],
	},
	"jinzo_control": {
		"ar": "جينزو والتحكم بالفخاخ", "es": "Jinzo y Control de Trampas", "en": "Jinzo Trap Control",
		"desc_ar": "جمّد فخاخ خصمك بجينزو وسحره بالأمر الإمبراطوري، واضرب بوحوش قوية.", "desc_es": "Anula las trampas con Jinzo y la Orden Imperial mientras pegas fuerte.", "desc_en": "Lock traps with Jinzo and spells with Imperial Order while hitting hard.",
		"main": [751, 1154, 1056, 1214, 1029, 1029, 1029, 1030, 1030, 1030, 1002, 1002, 1002, 1180, 1180, 1425, 1425, 21, 21, 21, 531, 531, 531, 550, 550, 550, 1254, 1254, 13, 13, 336, 335, 1027, 1008, 1061, 1075, 1075, 684, 684, 1031],
		"fusion": [],
	},
	"flip_control": {
		"ar": "وحوش القلب والسيطرة", "es": "Control de Volteo", "en": "Flip Control",
		"desc_ar": "اقلب الملعب لصالحك بالوحوش المقلوبة وأعد تدوير أقوى بطاقاتك.", "desc_es": "Controla el campo con monstruos de volteo y recicla tus mejores cartas.", "desc_en": "Control the field with flip monsters and recycle your best cards.",
		"main": [427, 427, 427, 101, 101, 101, 601, 601, 601, 540, 540, 540, 500, 500, 500, 1049, 1049, 1049, 590, 590, 1106, 1163, 1163, 1157, 1157, 1159, 1159, 1159, 347, 1056, 1323, 1323, 335, 336, 1008, 1027, 968, 1010, 573, 47, 1116, 1116],
		"fusion": [],
	},
	"zombie": {
		"ar": "جيش الزومبي", "es": "Ejército Zombi", "en": "Zombie Swarm",
		"desc_ar": "أحيِ موتاك وعززهم بملك الأشباح وجراحة الحمض النووي التي تحوّل الجميع إلى زومبي.", "desc_es": "Reanima a tus muertos y poténcialos con el Rey de los Fantasmas y Cirugía de ADN.", "desc_en": "Revive your dead and boost them with Pumpking plus DNA Surgery to turn all into zombies.",
		"main": [98, 98, 98, 95, 95, 95, 96, 96, 96, 358, 358, 358, 367, 367, 367, 1514, 1514, 1513, 1513, 1513, 1145, 1145, 1145, 330, 330, 330, 1095, 1160, 1008, 335, 336, 1056, 1027, 1107, 1107, 1107, 573, 47, 1055, 334],
		"fusion": [],
	},
	"equip_beatdown": {
		"ar": "فرسان التجهيز", "es": "Caballeros del Equipo", "en": "Equip Beatdown",
		"desc_ar": "وحوش قوية وسريعة تجهزها بأقوى الأسلحة لتسحق خصمك مباشرة.", "desc_es": "Monstruos rápidos y fuertes con el mejor equipo para aplastar al rival.", "desc_en": "Fast strong monsters armed with the best equips to crush the opponent.",
		"main": [531, 531, 531, 550, 550, 550, 1254, 1254, 1254, 13, 13, 13, 11, 11, 303, 303, 303, 310, 310, 310, 320, 320, 320, 656, 656, 1450, 1449, 1313, 1313, 336, 335, 1027, 1056, 1008, 1068, 1076, 1076, 1015, 1015, 573, 47, 21, 21],
		"fusion": [],
	},
	"cannon": {
		"ar": "مدفع الجنود", "es": "Cañón de Soldados", "en": "Cannon Soldier OTK",
		"desc_ar": "ضحِّ بجيشك الصغير من المدفع والمنجنيق لإنهاء خصمك بالضرر المباشر.", "desc_es": "Sacrifica tu pequeño ejército en el cañón y la catapulta para un daño directo letal.", "desc_en": "Sacrifice your small army with Cannon Soldier and Catapult Turtle for lethal direct damage.",
		"main": [511, 511, 511, 88, 88, 88, 1115, 1115, 1115, 1114, 1114, 1114, 1123, 1123, 1123, 57, 57, 57, 1232, 1232, 1232, 1054, 1008, 335, 336, 1056, 1027, 1049, 1049, 1323, 1323, 347, 1055, 1055, 573, 47, 968, 1010, 1065, 427],
		"fusion": [],
	},
	"gate_guardian": {
		"ar": "حارس البوابة", "es": "Guardián de la Puerta", "en": "Gate Guardian Thunder",
		"desc_ar": "اجمع سانغا وكازيجين وسوجين لاستدعاء حارس البوابة مع دعم وحوش الرعد.", "desc_es": "Reúne a Sanga, Kazejin y Suijin para invocar al Guardián de la Puerta con apoyo de trueno.", "desc_en": "Combine Sanga, Kazejin and Suijin to summon Gate Guardian with thunder support.",
		"main": [370, 370, 370, 371, 371, 371, 372, 372, 372, 373, 373, 424, 424, 424, 1003, 1003, 1003, 108, 108, 1129, 1129, 1129, 336, 335, 1056, 1008, 1027, 1065, 968, 573, 47, 1016, 1016, 1016, 1049, 1049, 1049, 1076, 1076, 1117],
		"fusion": [612, 612, 612],
	},
	"toon": {
		"ar": "عالم التوون", "es": "Mundo Toon", "en": "Toon World",
		"desc_ar": "هاجم مباشرة بوحوش التوون وابقَ بأمان خلف جدران الحماية والشفاء.", "desc_es": "Ataca directo con los Toon y mantente a salvo tras muros de protección y curación.", "desc_en": "Attack directly with Toons while staying safe behind protection and healing.",
		"main": [954, 954, 954, 727, 727, 727, 728, 728, 728, 766, 766, 347, 1323, 1323, 1323, 1056, 1055, 1055, 1055, 960, 960, 1016, 1016, 1010, 968, 1065, 1447, 1447, 335, 336, 1008, 1027, 1305, 1305, 573, 47, 1140, 1140, 1049, 1049],
		"fusion": [],
	},
}


static func keys() -> Array:
	return DECKS.keys()


static func label(key: String) -> String:
	var d: Dictionary = DECKS.get(key, {})
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	return str(d.get("ar", "")) if lang == "a" else (str(d.get("es", "")) if lang == "s" else str(d.get("en", "")))


## {main, side, fusion} as plain Arrays, or {} for an unknown key.
static func deck(key: String) -> Dictionary:
	var d: Dictionary = DECKS.get(key, {})
	if d.is_empty():
		return {}
	return {"main": (d["main"] as Array).duplicate(), "side": [], "fusion": (d["fusion"] as Array).duplicate()}
