extends CanvasLayer
## Plataforma Online completa basada en la edicion elegida (Yugi / Kaiba / Joey):
## 1) Pantalla inicial de inicio de sesion (Google / Invitado / Cuenta / Offline)
## 2) Selector de edicion para Modo Online (Yugi the Destiny / Kaiba the Revenge). Joey no se ofrece online.
## 3) Hub online completo para la edicion activa:
##    - Duelo Online (Crear sala con codigo, Unirse por codigo, Wi-Fi/IP directo, Editor de mazo)
##    - Jugadores (busqueda por ID, perfil, amigos, desafio directo en la edicion activa)
##    - Amigos y solicitudes en tiempo real
##    - Mi Perfil y Visor completo de coleccion de cartas (conteos por tipo, filtros y galeria visual)
## 4) Invitaciones directas a duelo en tiempo real respetando la edicion elegida.

signal launch_online_duel(game_id: String)
## El boton de dike del hub abre el UNICO dike online (SaveData.online_deck()), no el activo de la
## edicion: un dike, dos puertas. `art_game` solo elige el aspecto del editor.
signal open_online_deck_editor_requested(art_game: String)
signal open_classic_lan_requested(game_id: String)
## El aviso de "dike solo en este dispositivo" abre la sincronizacion de la cuenta.
signal open_cloud_sync_requested

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")
const NeutralAvatar := preload("res://core/neutral_avatar.gd")
const ProfileAvatar := preload("res://scenes/launcher/profile_avatar.gd")
## The device profile's parked save: the cards a player had before his first sign-in.
const AccountSwitcher := preload("res://core/account_switcher.gd")
const RankedTab := preload("res://scenes/launcher/ranked_tab.gd")
const CARDS_PER_PAGE := 36
## The report control's art: the owner's own red triangle (20 Dec), a texture rather than a glyph so
## the control reads the same whichever font the three languages pick.
const REPORT_ICON := preload("res://assets/icons/report.png")

## Online offers Yugi and Kaiba only. Joey is not selectable in online mode (owner's order, .102): not in the
## edition picker, not in the hub switcher, not a default or a fallback, and an invite that names it is refused
## instead of opened.
const ONLINE_GAMES := ["yugi", "kaiba"]

var _backdrop := ColorRect.new()
## Bottom edge of the launcher's control bar, in this layer's coordinates. The dim starts here so the
## bar stays live while the login panel is open. The launcher sets it before opening the panel.
var _backdrop_top := 0.0
var _login_panel := PanelContainer.new()
var _picker_panel := PanelContainer.new()
var _hub_panel := PanelContainer.new()
var _invite_panel := PanelContainer.new()
var _dm_panel := PanelContainer.new()

var _mode := "" # "", "login", "pick_game", "hub"
var _after_login_mode := "" # "", "pick_game", "profile", "friends"
var _selected_game := "yugi"
var _joining_game := "yugi"
var _hub_tab := "duel" # "duel", "players", "friends", "chat", "profile"
## Set once the parked device cards have been moved in this session, so the row goes away.
var _device_cards_adopted := false
var _login_register_mode := false
var _busy := false
var _google_polling := false
var _google_state := ""

# Login controls
var _login_title: Label
var _login_status: Label
var _google_btn: Button
var _google_cancel_btn: Button
var _google_poll_ticking := false
var _guest_name_input: LineEdit
var _guest_btn: Button
var _user_input: LineEdit
var _pass_input: LineEdit
var _display_input: LineEdit
var _display_row: HBoxContainer
var _auth_submit_btn: Button
var _auth_switch_btn: Button
var _offline_btn: Button

# Edition picker controls
var _picker_me_label: Label
var _picker_cards_row: HBoxContainer
var _picker_friends_btn: Button
var _picker_status: Label

# Hub header & tabs
var _hub_me_label: Label
var _hub_presence_dot: Label
var _hub_copy_id_btn: Button
var _game_switch_btns: Dictionary = {}
var _tab_duel_btn: Button
var _tab_players_btn: Button
var _tab_ranked_btn: Button
var _ranked_tab: RefCounted
var _tab_friends_btn: Button
var _tab_chat_btn: Button
var _tab_profile_btn: Button
var _hub_status_label: Label
var _hub_content: VBoxContainer

# Matchmaking state
var _matchmaking := false
var _matchmaking_elapsed := 0.0
var _matchmaking_game := "yugi"
var _matchmaking_timer_lbl: Label
var _matchmaking_btn: Button
var _matchmaking_cancel_btn: Button
var _matchmaking_status: Label

# Duel room tab state
var _pool_comp_btn: Button
var _pool_sandbox_btn: Button
var _pool_info_lbl: Label
var _pool_lock_banner: PanelContainer
var _duel_hosting := false
var _duel_joining := false
var _duel_room_code_label: Label
var _duel_copy_code_btn: Button
var _duel_host_btn: Button
var _duel_cancel_host_btn: Button
var _duel_join_input: LineEdit
var _duel_join_btn: Button
var _duel_ip_input: LineEdit
var _duel_ip_btn: Button
var _duel_classic_lan_btn: Button
var _duel_lan_host_btn: Button
var _duel_lan_status: Label
var _lan_hosting := false
var _duel_room_status: Label

# Players tab state
var _search_input: LineEdit
var _online_only_cb: CheckBox
var _players_list: VBoxContainer
var _players_cache: Array = []

# Friends tab state
var _friends_search_input: LineEdit
var _friends_search_results: VBoxContainer
var _friends_list: VBoxContainer

# Global & Private Chat state
var _global_chat_messages: Array[Dictionary] = []
var _global_chat_scroll: ScrollContainer
var _global_chat_list: VBoxContainer
var _global_chat_input: LineEdit
var _global_chat_send_btn: Button

var _dm_friend_id := ""
var _dm_friend_name := ""
var _dm_friend_online := false
var _dm_title_lbl: Label
var _dm_scroll: ScrollContainer
var _dm_list: VBoxContainer
var _dm_input: LineEdit
var _dm_send_btn: Button
var _dm_challenge_btn: Button

# Profile viewer state
var _viewing_profile: Dictionary = {}
var _profile_filter := "all"
var _profile_page := 0
var _profile_card_ids: Array[int] = []
var _profile_container: VBoxContainer

# Live challenge & invite state
var _waiting_challenge := false
var _challenge_target_name := ""
var _challenge_game := "yugi"
var _challenge_banner: PanelContainer
var _challenge_label: Label
var _incoming_invite: Dictionary = {}
var _invite_text: Label


func _game_name(game_id: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		match game_id:
			"yugi": return "يوغي · Yugi the Destiny"
			"kaiba": return "كايبا · Kaiba the Revenge"
			"joey": return "جوي · Joey the Passion"
	return str(Game.TITLES.get(game_id, game_id))


func _game_short(game_id: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		match game_id:
			"yugi": return "يوغي"
			"kaiba": return "كايبا"
			"joey": return "جوي"
	match game_id:
		"yugi": return "Yugi"
		"kaiba": return "Kaiba"
		"joey": return "Joey"
	return game_id


func _default_installed_game() -> String:
	for g: String in ONLINE_GAMES:
		if Paths.has_game(g):
			return g
	return "yugi"


func _deck_card_count(game_id: String) -> int:
	if is_instance_valid(SaveData) and SaveData.data.get("decks") is Dictionary:
		var decks_map: Dictionary = SaveData.data["decks"]
		if decks_map.get(game_id) is Dictionary:
			var main_val: Variant = (decks_map[game_id] as Dictionary).get("main", [])
			if main_val is Array:
				return (main_val as Array).size()
	return 40


## El dike online es uno solo para las dos ediciones online, asi que aqui se cuenta ese y no el activo
## de la edicion que el jugador esta mirando. 0 es una respuesta: significa que no hay dike online.
func _online_deck_card_count() -> int:
	if is_instance_valid(SaveData) and not SaveData.data.is_empty():
		return SaveData.online_deck_main_count()
	return 0


func _t(key: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		match key:
			"login_title": return "تسجيل الدخول · Yu-Gi-Oh! Online"
			"login_sub": return "سجّل دخولك داخل اللعبة فوراً أو بحساب جوجل لتحصل على ID دائم، تحفظ أوراقك، وتلعب أونلاين"
			"google_btn": return "تسجيل الدخول بحساب جوجل (Google)"
			"google_note": return "لحماية حسابك، تفتح Google صفحة تسجيل آمنة لمرة واحدة ثم تعود هنا مسجّلاً تلقائياً — أو ادخل مباشرة من داخل اللعبة بالأسفل:"
			"google_cancel": return "إلغاء الانتظار"
			"guest_section": return "دخول مباشر من داخل اللعبة (اسمك + ID دائم بدون مغادرة اللعبة):"
			"guest_hint": return "اكتب اسمك (مثال: Yugi)"
			"guest_btn": return "دخول مباشر"
			"account_section": return "أو حساب وكلمة مرور من داخل اللعبة:"
			"user_hint": return "اسم المستخدم (إنجليزي)"
			"pass_hint": return "كلمة المرور (6 أحرف على الأقل)"
			"disp_hint": return "الاسم الظاهر في اللعبة"
			"login_btn": return "تسجيل الدخول"
			"register_btn": return "إنشاء حساب جديد"
			"switch_to_reg": return "ليس لديك حساب؟ إنشاء حساب"
			"switch_to_login": return "لديك حساب بالفعل؟ تسجيل الدخول"
			"offline_btn": return "تخطي (اللعب أوفلاين الآن)"
			"google_wait": return "تم فتح المتصفح لتسجيل الدخول بحساب جوجل... في انتظار التأكيد"
			"google_unconfigured": return "تسجيل جوجل غير مفعّل على السيرفر حالياً. يمكنك الدخول بحساب أو كضيف."
			"connecting": return "جاري الاتصال بالسيرفر... (قد يستغرق لحظات لو السيرفر كان في وضع السكون)"
			"err_net": return "تعذر الاتصال بالسيرفر. تأكد من الإنترنت وحاول مرة أخرى."
			"err_version": return "إصدار اللعبة عندك أو عند خصمك قديم أو مختلف. حدّث اللعبة لآخر إصدار عند الطرفين حتى تقدروا تلعبوا أونلاين."
			"err_creds": return "اسم المستخدم أو كلمة المرور غير صحيحة."
			# \u2066..\u2069 around the numbers are LRI/PDI: without them an RTL line swaps the two numbers. Do not remove.
			"err_user": return "اسم المستخدم يجب أن يكون \u20663-24\u2069 حرفاً إنجليزياً أو أرقاماً."
			"err_pass": return "كلمة المرور يجب أن تكون 6 أحرف على الأقل."
			"err_taken": return "اسم المستخدم محجوز بالفعل، اختر اسماً آخر."
			"picker_title": return "الوضع الأونلاين — اختر الإصدار"
			"picker_sub": return "اختر الجزء الذي تريد اللعب به أونلاين (يوغي أو كايبا) للدخول إلى المنصة الكاملة"
			"installed_ready": return "جاهز للعب أونلاين"
			"not_installed": return "غير مثبّت على جهازك"
			"deck_info": return "مجموعتك: %d ورقة"
			# \u2066..\u2069 around the range are LRI/PDI: without them an RTL line prints it backwards (80..40). Do not remove.
			"online_deck_info": return "ديك الأونلاين: %d ورقة \u00b7 \u2066%s\u2069"
			"online_deck_local_only": return "الديك ده على الجهاز ده بس \u2014 اربط المزامنة عشان يوصلك على أجهزتك التانية."
			"enter_online": return "دخول الأونلاين"
			"tab_duel": return "المبارزة الأونلاين"
			"tab_players": return "اللاعبين"
			"tab_friends": return "الأصدقاء"
			"tab_chat": return "الشات العام"
			"tab_profile": return "ملفي الشخصي"
			"tab_activity": return "النشاط العام"
			"tab_live": return "المباشر"
			"tab_settings": return "الإعدادات"
			"mode_quick": return "توفيق سريع"
			"mode_host": return "إنشاء غرفة"
			"mode_join": return "انضمام بكود"
			"mode_practice": return "الممارسة الأولية"
			"mode_title": return "المبارزة"
			"live_title": return "مباريات جارية الآن"
			"live_sub": return "اختار مباراة تتفرج عليها من غير ما تلعب."
			"live_stub": return "قائمة تجريبية — بانتظار قناة المشاهدة على السيرفر"
			"tab_live": return "بث مباشر"
			"chat_empty": return "مفيش نشاط بيتعرض دلوقتي. الشات العام تحت."
			"friends_empty": return "لسه مفيش أصدقاء ولا طلبات. ابحث بالـ ID فوق وابعت طلب."
			"players_empty": return "اكتب ID أو اسم اللاعب فوق، أو سيب البحث فاضي وشوف المتصلين."
			"live_empty": return "مفيش مباريات بتتذاع دلوقتي. أول ما تفتح مباراة للمشاهدة هتلاقيها هنا."
			"live_watchers": return "%d متفرج"
			"live_watch": return "مشاهدة"
			"settings_title": return "الإعدادات"
			"settings_sub": return "دي أذوناتك انت، والسيرفر بيمنع الفعل نفسه مش الشاشة بس."
			"set_watch": return "خلّي الناس تتفرج عليّا"
			"set_online": return "اللعب أونلاين"
			"set_online_desc": return "لو قفلتها، محدش يقدر يبعتلك تحديات، والسيرفر بيرفضها."
			"set_watch_desc": return "لما تقفلها، مفيش حد يقدر يشوف مبارياتك."
			"set_copy": return "خلّي الناس تنسخ مجموعتي"
			"set_copy_desc": return "لما تفتحها، أي لاعب يقدر ينسخ مجموعة الأوراق بتاعتك عنده."
			"live_offline": return "مفيش اتصال بالسيرفر دلوقتي، فمفيش قائمة مباريات حيّة."
			"copy_note": return "نسخ مجموعة أوراقك عند لاعب تاني مش متاح لسه."
			"set_on": return "مفتوح"
			"set_off": return "مقفول"
			"record_title": return "آخر المباريات"
			"record_wins": return "فوز"
			"record_losses": return "خسارة"
			"record_draws": return "تعادل"
			"record_empty": return "لسه مفيش مباريات مسجّلة."
			"parked_cards": return "على الجهاز ده %d بطاقة من ملفك القديم — مش ضايعة، تقدر تنقلها لحسابك."
			"parked_move": return "انقلها لحسابي"
			"parked_moved": return "تم نقل %d بطاقة"
			"parked_moved_deck": return "تم نقل %d بطاقة مع ديك الأونلاين"
			"parked_none": return "مفيش بطاقات على الجهاز"
			"record_stub": return "نموذج للشكل — محتاج سجل مباريات من السيرفر"
			"copy_collection": return "انسخ دكه"
			"copy_deck_name": return "نسخة دك"
			"copy_deck_saved": return "اتحفظت باسم: %s — افتحها من محرر الدك"
			"copy_deck_failed": return "مقدرتش أحفظ الدك"
			"peer_deck_none": return "اللاعب ده لسه معندوش دك أونلاين"
			"record_latest_n": return "آخر %d من %d"
			"copy_denied": return "اللاعب ده قافل نسخ المجموعة"
			"online_deck_title": return "ديك الأونلاين"
			"activity_title": return "الشات العام"
			"activity_sub": return "اللي بيحصل في الأونلاين دلوقتي، والشات العام تحت."

			"copy_id": return "نسخ الـ ID"
			"copied_id": return "تم نسخ الـ ID: \u200e%s\u200e"
			"copy_code": return "نسخ الكود"
			"copied_code": return "تم نسخ كود الغرفة: \u200e%s\u200e"
			"edit_deck": return "تعديل المجموعة"
			"edit_online_deck": return "ديك الأونلاين"
			"mm_title": return "توفيق عشوائي أونلاين (مباراة فورية)"
			"mm_desc": return "ابحث تلقائياً عن خصم عشوائي متصل الآن بنفس الإصدار (\u200e%s\u200e) وابدآ المبارزة فوراً"
			"mm_start": return "بدء التوفيق العشوائي"
			"mm_cancel": return "إلغاء البحث"
			"mm_searching": return "جاري البحث عن خصم في \u200e%s\u200e... (%d في الانتظار)"
			"mm_found": return "تم العثور على خصم: \u200e%s\u200e (#\u200e%s\u200e)! جاري الدخول للمبارزة..."
			"host_title": return "إنشاء غرفة مبارزة أونلاين"
			"host_desc": return "أنشئ غرفة وأرسل الكود لصديقك ليدخل معك فوراً على الإنترنت"
			"host_btn": return "إنشاء غرفة"
			"cancel_room": return "إلغاء الغرفة"
			"waiting_room": return "في انتظار خصمك... شارك هذا الكود: \u200e%s\u200e"
			"join_title": return "الانضمام بكود غرفة"
			"join_hint": return "اكتب كود الغرفة (6 أرقام)"
			"join_btn": return "دخول الغرفة"
			"wifi_title": return "لعب واي فاي محلي (Direct IP / LAN)"
			"ip_hint": return "عنوان IP المضيف (مثال: 192.168.1.5)"
			"ip_btn": return "اتصال IP"
			"classic_lan_btn": return "شاشة LAN الكلاسيكية"
			"lan_host_btn": return "استضافة على الشبكة"
			"lan_host_stop": return "إيقاف الاستضافة"
			"lan_hosting": return "أنت تستضيف على \u200e%s\u200e — اكتب هذا العنوان عند الخصم"
			"lan_host_failed": return "تعذر بدء الاستضافة (خطأ \u200e%d\u200e)"
			"joined_port": return "متصل على المنفذ \u200e%d\u200e"
			"err_net_ports": return "جربت المنافذ \u200e%d\u200e-\u200e%d\u200e ومفيش رد"
			"bad_code": return "اكتب كود الغرفة أولاً."
			"bad_ip": return "اكتب عنوان IP المضيف أولاً."
			"room_not_found": return "كود الغرفة غير موجود أو انتهت صلاحيته."
			"room_full": return "الغرفة ممتلئة بالفعل."
			"room_game_mismatch": return "هذه الغرفة مخصصة لإصدار \u200e%s\u200e — بدّل الإصدار وحاول مجدداً."
			"room_expired": return "انتهت مهلة الغرفة أو أغلقها المضيف."
			"room_timeout": return "انتهى وقت الاتصال بالغرفة، حاول مجدداً."
			"search_hint": return "ابحث بـ ID اللاعب أو الاسم..."
			"search_btn": return "بحث"
			"open_id_btn": return "فتح ID"
			"online_only": return "متصلين فقط"
			"refresh": return "تحديث"
			"online": return "متصل الآن"
			"online_not_accepting": return "متصل · مش بيقبل تحديات"
			"offline": return "أوفلاين"
			"in_match": return "في مباراة"
			"err_target_not_accepting": return "اللاعب ده متصل بس قال «لا» للأونلاين، فمش بيقبل تحديات دلوقتي."
			"err_target_in_match": return "هذا اللاعب في مباراة الآن. جرّب لاحقاً."
			"view_profile": return "الملف والأوراق"
			"add_friend": return "+ إضافة صديق"
			"pending_out": return "تم إرسال الطلب"
			"accept": return "قبول"
			"reject": return "رفض"
			"remove_friend": return "حذف"
			"challenge": return "تحدي"
			"friend_chat_btn": return "محادثة"
			"friends_badge": return "صديق"
			"incoming_title": return "طلبات صداقة واردة"
			"friends_title": return "قائمة الأصدقاء"
			"outgoing_title": return "طلبات مرسلة"
			"no_players": return "لا يوجد لاعبين مطابقين للبحث حالياً."
			"no_friends": return "لا يوجد أصدقاء بعد. ابحث عن لاعب بـ ID وأرسل له طلب صداقة!"
			"chat_hint": return "اكتب رسالة للجميع في السيرفر..."
			"chat_send": return "إرسال"
			"chat_empty": return "لا توجد رسائل بعد. ابدأ المحادثة الآن!"
			"dm_title": return "محادثة خاصة مع \u200e%s\u200e (#\u200e%s\u200e)"
			"dm_hint": return "اكتب رسالة خاصة لصديقك..."
			"dm_empty": return "لا توجد رسائل بينكما بعد."
			"rate_limited": return "أرسلت رسائل بسرعة كبيرة، انتظر قليلاً."
			"cards_lbl": return "الأوراق"
			"wins_lbl": return "فوز"
			"losses_lbl": return "خسارة"
			"total_copies": return "إجمالي النسخ"
			"unique_cards": return "فريدة"
			"f_all": return "الكل"
			"f_normal": return "وحش عادي"
			"f_effect": return "تأثير"
			"f_fusion": return "دمج"
			"f_ritual": return "طقوس"
			"f_spell": return "سحر"
			"f_trap": return "فخ"
			"prev_page": return "السابق"
			"next_page": return "التالي"
			"sync_now": return "مزامنة أوراقي"
			"synced_ok": return "تمت مزامنة أوراقك وإحصائياتك مع السيرفر!"
			"rename_btn": return "تغيير الاسم"
			"logout_btn": return "تسجيل الخروج"
			"close": return "إغلاق"
			"challenge_wait": return "تم إرسال تحدي إلى \u200e%s\u200e (\u200e%s\u200e) — في انتظار قبوله... (كود الغرفة: \u200e%s\u200e)"
			"cancel_challenge": return "إلغاء التحدي"
			"invite_title": return "⚔ إشعار تحدي مبارزة أونلاين!"
			"invite_body": return "\u200e%s\u200e أرسل لك تحدي مبارزة أونلاين!\n(الحساب: #\u200e%s\u200e  ·  الإصدار: \u200e%s\u200e)"
			"invite_accept": return "قبول التحدي"
			"invite_decline": return "رفض"
			"invite_declined": return "رفض \u200e%s\u200e التحدي."
			"invite_offline": return "اللاعب غير متصل حالياً. يمكنك إرسال كود الغرفة (\u200e%s\u200e) له يدوياً."
			"not_found_id": return "لم يتم العثور على لاعب بهذا الـ ID."
			"req_sent": return "تم إرسال طلب الصداقة!"
			"now_friends": return "أصبحتما أصدقاء الآن!"
			"need_game": return "تحتاج تثبيت ملفات إصدار \u200e%s\u200e أولاً لبدء هذه المبارزة."
			"no_cards_yet": return "لا توجد أوراق في هذا القسم بعد."
			"pool_title": return "اختر سيرفر اللعب الأونلاين"
			"pool_competitive": return "وضع المنافسة (عادي)"
			"pool_sandbox": return "وضع اختبار المجموعات"
			"pool_comp_desc": return "سيرفر المنافسة العادلة: مخصص فقط للاعبين الذين يجمعون البطاقات بالطريقة العادية بدون كود فتح كل البطاقات."
			"pool_sandbox_desc": return "سيرفر اختبار المجموعات: يضم اللاعبين الذين فتحوا كل البطاقات (ويمكن لأي لاعب الدخول إليه لتجربة المجموعات)."
			"pool_locked_banner": return "حسابك استخدم كود «فتح كل البطاقات» — لضمان العدل، تلعب حصرياً في « وضع اختبار المجموعات» ولا يمكنك دخول وضع المنافسة."
			"pool_badge_sandbox": return "اختبار المجموعات"
			"err_sandbox_only": return "حسابك مفعّل عليه كود فتح كل البطاقات — مسموح لك اللعب فقط في سيرفر « وضع اختبار المجموعات»."
			"err_account_required": return "الدويل الرانكد محتاجة حساب Google أو اسم مستخدم. الـ Guest للتجربة بس. سجّل حساب وتقدمك وكروتك هيفضلوا زي ما هم."
			"err_target_account_required": return "اللاعب ده لسه بدون حساب، فمينفعش تدعوه لدوِل رانكد."
			"err_account_banned": return "يوجد أنشطة مشبوهة في حسابك. برجاء التواصل إن كنت تريد التواصل حول المشكلة أو تم اتهامك ظلماً. تواصل مع البريد التالي\nsecondaryschool2271976@gmail.com"
			"err_pool_mismatch_comp": return "هذه الغرفة في « وضع المنافسة» — بدّل السيرفر إلى وضع المنافسة ثم حاول مجدداً."
			"err_pool_mismatch_sandbox": return "هذه الغرفة في « وضع اختبار المجموعات» — بدّل السيرفر إلى وضع اختبار المجموعات ثم حاول مجدداً."
			"err_target_sandbox_only": return "هذا اللاعب فتح كل البطاقات ويلعب فقط في « وضع اختبار المجموعات» — بدّل إلى وضع اختبار المجموعات لتتحداه."
		return ""
	if lang == "s":
		match key:
			"login_title": return "Iniciar sesión · Yu-Gi-Oh! Online"
			"login_sub": return "Inicia sesión dentro del juego o con Google para obtener tu ID permanente y jugar online"
			"google_btn": return "Iniciar sesión con Google"
			"google_note": return "Por seguridad de Google, se abre su página oficial una sola vez y vuelves ya conectado — o entra directo dentro del juego abajo:"
			"google_cancel": return "Cancelar espera"
			"guest_section": return "Entrada directa dentro del juego (sin salir del juego):"
			"guest_hint": return "Tu nombre (ej. Yugi)"
			"guest_btn": return "Jugar como invitado"
			"account_section": return "O con cuenta y contraseña:"
			"user_hint": return "Usuario (3-24 caracteres)"
			"pass_hint": return "Contraseña (mín. 6)"
			"disp_hint": return "Nombre visible"
			"login_btn": return "Iniciar sesión"
			"register_btn": return "Crear cuenta"
			"switch_to_reg": return "¿Sin cuenta? Crear una"
			"switch_to_login": return "¿Ya tienes cuenta? Entrar"
			"offline_btn": return "Omitir (Jugar offline)"
			"google_wait": return "Se abrió el navegador para Google... esperando confirmación"
			"google_unconfigured": return "Google Sign-In no está configurado en el servidor. Usa Cuenta o Invitado."
			"connecting": return "Conectando al servidor..."
			"err_net": return "No se pudo conectar al servidor."
			"err_version": return "La versión del juego tuya o de tu rival es distinta. Actualicen el juego a la última versión para jugar en línea."
			"err_creds": return "Usuario o contraseña incorrectos."
			"err_user": return "Usuario inválido (3-24 letras/números)."
			"err_pass": return "Contraseña mínima de 6 caracteres."
			"err_taken": return "Ese usuario ya existe."
			"picker_title": return "Modo Online — Elige tu edición"
			"picker_sub": return "Selecciona Yugi o Kaiba para abrir la sala online completa"
			"installed_ready": return "Listo para jugar online"
			"not_installed": return "No instalado"
			"deck_info": return "Tu mazo: %d cartas"
			"online_deck_info": return "Mazo online: %d cartas \u00b7 %s"
			"online_deck_local_only": return "Este mazo solo esta en este dispositivo \u2014 vincula la sincronizacion para tenerlo en tus otros dispositivos."
			"enter_online": return "Entrar Online"
			"tab_duel": return "Duelo Online"
			"tab_players": return "Jugadores"
			"tab_friends": return "Amigos"
			"tab_chat": return "Chat Global"
			"tab_profile": return "Mi Perfil"
			"tab_activity": return "Actividad"
			"tab_live": return "En vivo"
			"tab_settings": return "Ajustes"
			"mode_quick": return "Emparejar"
			"mode_host": return "Crear sala"
			"mode_join": return "Unirse"
			"mode_practice": return "Practica"
			"mode_title": return "Duelo"
			"live_title": return "Partidas en curso"
			"live_sub": return "Elige una partida para mirar."
			"live_stub": return "Lista de prueba: falta el canal de espectadores"
			"tab_live": return "En vivo"
			"chat_empty": return "No hay actividad que mostrar ahora. El chat publico esta abajo."
			"friends_empty": return "Todavia no hay amigos ni solicitudes. Busca por ID arriba y manda una."
			"players_empty": return "Escribe un ID o un nombre arriba, o deja la busqueda vacia para ver quien esta conectado."
			"live_empty": return "No hay partidas abiertas ahora."
			"live_watchers": return "%d mirando"
			"live_watch": return "Mirar"
			"settings_title": return "Ajustes"
			"settings_sub": return "Son tus permisos; el servidor impide la accion."
			"set_watch": return "Dejar que me miren"
			"set_online": return "Jugar online"
			"set_online_desc": return "Cerrado: nadie puede enviarte retos; el servidor los rechaza."
			"set_watch_desc": return "Cerrado: nadie puede ver tus partidas."
			"set_copy": return "Dejar copiar mi coleccion"
			"set_copy_desc": return "Abierto: cualquiera puede copiar tus cartas."
			"live_offline": return "Sin conexion con el servidor: no hay lista de partidas en vivo."
			"copy_note": return "Copiar tu coleccion en el perfil de otro jugador todavia no esta disponible."
			"set_on": return "Abierto"
			"set_off": return "Cerrado"
			"record_title": return "Ultimas partidas"
			"record_wins": return "Ganadas"
			"record_losses": return "Perdidas"
			"record_draws": return "Empates"
			"record_empty": return "Todavia sin partidas."
			"parked_cards": return "En este dispositivo hay %d cartas de tu perfil anterior. No se han perdido: puedes moverlas."
			"parked_move": return "Moverlas a mi cuenta"
			"parked_moved": return "%d cartas movidas"
			"parked_moved_deck": return "%d cartas movidas, con el mazo online"
			"parked_none": return "No hay cartas en el dispositivo"
			"record_stub": return "Muestra: falta el historial del servidor"
			"copy_collection": return "Copiar su mazo"
			"copy_deck_name": return "Mazo copiado"
			"copy_deck_saved": return "Guardado como: %s - abrelo en el editor de mazos"
			"copy_deck_failed": return "No se pudo guardar el mazo"
			"peer_deck_none": return "Este jugador todavia no tiene mazo online"
			"record_latest_n": return "Ultimas %d de %d"
			"copy_denied": return "Este jugador no permite copiar"
			"online_deck_title": return "Mazo online"
			"activity_title": return "Actividad"
			"activity_sub": return "Lo que pasa online, y el chat global abajo."

			"copy_id": return "Copiar ID"
			"copied_id": return "ID copiado: %s"
			"copy_code": return "Copiar código"
			"copied_code": return "Código copiado: %s"
			"edit_deck": return "Editar Mazo"
			"edit_online_deck": return "Mazo Online"
			"mm_title": return "Emparejamiento Aleatorio Online"
			"mm_desc": return "Busca automáticamente un oponente conectado en %s"
			"mm_start": return "Buscar Partida"
			"mm_cancel": return "Cancelar"
			"mm_searching": return "Buscando oponente en %s... (%d en cola)"
			"mm_found": return "¡Oponente encontrado: %s (#%s)! Conectando..."
			"host_title": return "Crear sala online"
			"host_desc": return "Crea una sala y comparte el código de 6 dígitos con tu amigo"
			"host_btn": return "Crear sala"
			"cancel_room": return "Cancelar sala"
			"waiting_room": return "Esperando oponente... Código: %s"
			"join_title": return "Unirse con código"
			"join_hint": return "Código de sala (6 dígitos)"
			"join_btn": return "Unirse"
			"wifi_title": return "Wi-Fi local (IP Directa / LAN)"
			"ip_hint": return "IP del anfitrión (ej. 192.168.1.5)"
			"ip_btn": return "Conectar IP"
			"classic_lan_btn": return "Pantalla LAN clásica"
			"lan_host_btn": return "Hospedar en la red"
			"lan_host_stop": return "Detener el hospedaje"
			"lan_hosting": return "Estás hospedando en %s — pásale esta dirección al rival"
			"lan_host_failed": return "No se pudo hospedar (error %d)"
			"joined_port": return "Conectado en el puerto %d"
			"err_net_ports": return "Probé los puertos %d-%d y no hubo respuesta"
			"bad_code": return "Introduce el código de sala primero."
			"bad_ip": return "Introduce la IP del anfitrión."
			"room_not_found": return "Sala no encontrada o expirada."
			"room_full": return "La sala está llena."
			"room_game_mismatch": return "Esta sala es de %s — cambia de edición e inténtalo de nuevo."
			"room_expired": return "La sala expiró o fue cerrada."
			"room_timeout": return "Tiempo de conexión agotado."
			"search_hint": return "Buscar por ID o nombre..."
			"search_btn": return "Buscar"
			"open_id_btn": return "Abrir ID"
			"online_only": return "Solo online"
			"refresh": return "Actualizar"
			"online": return "En línea"
			"online_not_accepting": return "En línea · no acepta retos"
			"offline": return "Desconectado"
			"in_match": return "En partida"
			"err_target_not_accepting": return "Este jugador está en línea pero dijo que no al modo online, así que ahora no acepta retos."
			"err_target_in_match": return "Este jugador esta en una partida ahora. Prueba mas tarde."
			"view_profile": return "Perfil y cartas"
			"add_friend": return "+ Amigo"
			"pending_out": return "Solicitud enviada"
			"accept": return "Aceptar"
			"reject": return "Rechazar"
			"remove_friend": return "Quitar"
			"challenge": return "Desafiar"
			"friend_chat_btn": return "Chat"
			"friends_badge": return "Amigo"
			"incoming_title": return "Solicitudes recibidas"
			"friends_title": return "Tus amigos"
			"outgoing_title": return "Solicitudes enviadas"
			"no_players": return "No se encontraron jugadores."
			"no_friends": return "Aún no tienes amigos. ¡Busca por ID para añadir!"
			"chat_hint": return "Escribe un mensaje global..."
			"chat_send": return "Enviar"
			"chat_empty": return "Sin mensajes aún. ¡Saluda!"
			"dm_title": return "Chat privado con %s (#%s)"
			"dm_hint": return "Escribe un mensaje privado..."
			"dm_empty": return "No hay mensajes privados aún."
			"rate_limited": return "Envías mensajes demasiado rápido."
			"cards_lbl": return "Cartas"
			"wins_lbl": return "Victorias"
			"losses_lbl": return "Derrotas"
			"total_copies": return "Copias totales"
			"unique_cards": return "Únicas"
			"f_all": return "Todas"
			"f_normal": return "Normal"
			"f_effect": return "Efecto"
			"f_fusion": return "Fusión"
			"f_ritual": return "Ritual"
			"f_spell": return "Magia"
			"f_trap": return "Trampa"
			"prev_page": return "Anterior"
			"next_page": return "Siguiente"
			"sync_now": return "Sincronizar"
			"synced_ok": return "¡Colección sincronizada con el servidor!"
			"rename_btn": return "Cambiar nombre"
			"logout_btn": return "Cerrar sesión"
			"close": return "Cerrar"
			"challenge_wait": return "Desafío enviado a %s (%s) — Esperando respuesta... (Código: %s)"
			"cancel_challenge": return "Cancelar reto"
			"invite_title": return "⚔ ¡Notificación de desafío online!"
			"invite_body": return "¡%s te envió un desafío de duelo!\n(Cuenta: #%s  ·  Edición: %s)"
			"invite_accept": return "Aceptar desafío"
			"invite_decline": return "Rechazar"
			"invite_declined": return "%s rechazó el desafío."
			"invite_offline": return "Jugador desconectado. Comparte el código %s manualmente."
			"not_found_id": return "No existe ningún jugador con ese ID."
			"req_sent": return "¡Solicitud de amistad enviada!"
			"now_friends": return "¡Ahora son amigos!"
			"need_game": return "Necesitas los archivos de %s para jugar este duelo."
			"no_cards_yet": return "No hay cartas en esta categoría."
			"pool_title": return "Servidor Online"
			"pool_competitive": return "Modo Competitivo"
			"pool_sandbox": return "Prueba de Mazos"
			"pool_comp_desc": return "Servidor justo: solo jugadores con progresión normal (sin código de todas las cartas)."
			"pool_sandbox_desc": return "Servidor libre: jugadores con todas las cartas desbloqueadas y cualquiera que quiera probar mazos."
			"pool_locked_banner": return "Tu cuenta usó el código de Todas las Cartas — juegas exclusivamente en « Prueba de Mazos» para mantener el modo competitivo justo."
			"pool_badge_sandbox": return "Prueba de Mazos"
			"err_sandbox_only": return "Tu cuenta tiene todas las cartas desbloqueadas: solo puedes jugar en « Prueba de Mazos»."
			"err_account_required": return "El modo competitivo requiere una cuenta de Google o de usuario. Invitado es solo para probar. Tu progreso y tus cartas se conservan al registrarte."
			"err_target_account_required": return "Este jugador aún no tiene cuenta, no puedes invitarlo a un duelo competitivo."
			"err_account_banned": return "Tu cuenta está suspendida de los duelos en línea. Puedes apelar enviando el número de caso a secondaryschool2271976@gmail.com."
			"err_pool_mismatch_comp": return "Esta sala pertenece al « Modo Competitivo». Cambia de servidor e inténtalo de nuevo."
			"err_pool_mismatch_sandbox": return "Esta sala pertenece a « Prueba de Mazos». Cambia de servidor e inténtalo de nuevo."
			"err_target_sandbox_only": return "Este jugador solo juega en « Prueba de Mazos». Cambia a Prueba de Mazos para desafiarlo."
		return ""
	match key:
		"login_title": return "Sign In · Yu-Gi-Oh! Online"
		"login_sub": return "Sign in right inside the game or with Google to get your permanent Player ID & duel online"
		"google_btn": return "Sign in with Google"
		"google_note": return "Google security opens its official sign-in page once and returns you automatically — or sign in 100% in-game below:"
		"google_cancel": return "Cancel Wait"
		"guest_section": return "Instant In-Game Sign In (stays 100% inside the game):"
		"guest_hint": return "Your name (e.g. Yugi)"
		"guest_btn": return "Play as Guest"
		"account_section": return "Or sign in with Username & Password:"
		"user_hint": return "Username (3-24 chars)"
		"pass_hint": return "Password (min 6 chars)"
		"disp_hint": return "Display Name"
		"login_btn": return "Sign In"
		"register_btn": return "Create Account"
		"switch_to_reg": return "New here? Create Account"
		"switch_to_login": return "Already have an account? Sign In"
		"offline_btn": return "Skip (Play Offline)"
		"google_wait": return "Browser opened for Google Sign-In... waiting for confirmation"
		"google_unconfigured": return "Google Sign-In is not enabled on this server. Use Account or Guest."
		"connecting": return "Connecting to server... (Render free tier may take ~30s to wake up)"
		"err_net": return "Could not reach server. Check your internet connection."
		"err_version": return "Your game version and your opponent's do not match. Both players must update to the latest version to play online."
		"err_creds": return "Invalid username or password."
		"err_user": return "Username must be 3-24 letters/numbers."
		"err_pass": return "Password must be at least 6 characters."
		"err_taken": return "That username is already taken."
		"picker_title": return "Online Mode — Choose Your Edition"
		"picker_sub": return "Pick Yugi or Kaiba to enter the full online dueling platform"
		"installed_ready": return "Ready for Online"
		"not_installed": return "Not installed"
		"deck_info": return "Your Deck: %d cards"
		"online_deck_info": return "Online Deck: %d cards \u00b7 %s"
		"online_deck_local_only": return "This deck is only on this device \u2014 link sync to have it on your other devices."
		"enter_online": return "Enter Online"
		"tab_duel": return "Online Duel"
		"tab_players": return "Players"
		"tab_friends": return "Friends"
		"tab_chat": return "Global Chat"
		"tab_profile": return "My Profile"
		"tab_activity": return "Activity"
		"tab_live": return "Live"
		"tab_settings": return "Settings"
		"mode_quick": return "Quick match"
		"mode_host": return "Create room"
		"mode_join": return "Join by code"
		"mode_practice": return "Practice"
		"mode_title": return "Duel"
		"live_title": return "Matches running now"
		"live_sub": return "Pick a match to watch without playing."
		"live_stub": return "Sample list: waiting for the spectator channel"
		"tab_live": return "Live"
		"chat_empty": return "Nothing to show right now. The public chat is below."
		"friends_empty": return "No friends or requests yet. Search by ID above and send a request."
		"players_empty": return "Type an ID or name above, or leave the search empty to see who is online."
		"live_empty": return "No matches open to spectators right now."
		"live_watchers": return "%d watching"
		"live_watch": return "Watch"
		"settings_title": return "Settings"
		"settings_sub": return "These are your permissions; the server enforces the action."
		"set_watch": return "Let people watch me"
		"set_online": return "Play online"
		"set_online_desc": return "Closed: nobody can send you a challenge; the server refuses it."
		"set_watch_desc": return "Closed: nobody can watch your matches."
		"set_copy": return "Let people copy my collection"
		"set_copy_desc": return "Open: any player can copy your cards."
		"live_offline": return "Not connected to the server, so there is no live match list."
		"copy_note": return "Copying your collection to another player is not available yet."
		"set_on": return "On"
		"set_off": return "Off"
		"record_title": return "Recent matches"
		"record_wins": return "Won"
		"record_losses": return "Lost"
		"record_draws": return "Drawn"
		"record_empty": return "No matches recorded yet."
		"parked_cards": return "This device holds %d cards from your earlier profile. Nothing is lost: you can move them into this account."
		"parked_move": return "Move them into my account"
		"parked_moved": return "Moved %d cards"
		"parked_moved_deck": return "Moved %d cards, with your online deck"
		"parked_none": return "No cards on this device"
		"record_stub": return "Sample shape: needs the server match log"
		"copy_collection": return "Copy their deck"
		"copy_deck_name": return "Deck copy"
		"copy_deck_saved": return "Saved as: %s - open it in the deck editor"
		"copy_deck_failed": return "Could not save the deck"
		"peer_deck_none": return "This player has no online deck yet"
		"record_latest_n": return "Latest %d of %d"
		"copy_denied": return "This player does not allow copying"
		"online_deck_title": return "Online deck"
		"activity_title": return "Activity"
		"activity_sub": return "What is happening online, with global chat below."

		"copy_id": return "Copy ID"
		"copied_id": return "Copied Player ID: %s"
		"copy_code": return "Copy Code"
		"copied_code": return "Copied Room Code: %s"
		"edit_deck": return "Edit Deck"
		"edit_online_deck": return "Online Deck"
		"mm_title": return "Random Online Matchmaking"
		"mm_desc": return "Automatically pair with a random connected duelist in %s"
		"mm_start": return "Find Random Match"
		"mm_cancel": return "Cancel Search"
		"mm_searching": return "Searching in %s... (%d in queue)"
		"mm_found": return "Matched with %s (#%s)! Connecting to duel..."
		"host_title": return "Create Online Room"
		"host_desc": return "Host a room and share the 6-digit code with your opponent"
		"host_btn": return "Create Room"
		"cancel_room": return "Cancel Room"
		"waiting_room": return "Waiting for opponent... Share code: %s"
		"join_title": return "Join by Room Code"
		"join_hint": return "Enter 6-digit Room Code"
		"join_btn": return "Join Room"
		"wifi_title": return "Local Wi-Fi (Direct IP / LAN)"
		"ip_hint": return "Host IP (e.g. 192.168.1.5)"
		"ip_btn": return "Connect IP"
		"classic_lan_btn": return "Classic LAN Screen"
		"lan_host_btn": return "Host on LAN"
		"lan_host_stop": return "Stop hosting"
		"lan_hosting": return "Hosting on %s — give this address to your opponent"
		"lan_host_failed": return "Could not start hosting (error %d)"
		"joined_port": return "Connected on port %d"
		"err_net_ports": return "Tried ports %d-%d, nothing answered"
		"bad_code": return "Enter a room code first."
		"bad_ip": return "Enter the host IP address first."
		"room_not_found": return "Room code not found or expired."
		"room_full": return "That room is already full."
		"room_game_mismatch": return "This room is for %s — switch edition and try again."
		"room_expired": return "Room expired or closed by host."
		"room_timeout": return "Connection timed out. Please try again."
		"search_hint": return "Search by Player ID or name..."
		"search_btn": return "Search"
		"open_id_btn": return "Open ID"
		"online_only": return "Online only"
		"refresh": return "Refresh"
		"online": return "Online"
		"online_not_accepting": return "Online · not accepting challenges"
		"offline": return "Offline"
		"in_match": return "In a match"
		"err_target_not_accepting": return "This player is online but answered no to online play, so he is not accepting challenges right now."
		"err_target_in_match": return "This player is in a match right now. Try again later."
		"view_profile": return "Profile & Cards"
		"add_friend": return "+ Add Friend"
		"pending_out": return "Request Sent"
		"accept": return "Accept"
		"reject": return "Reject"
		"remove_friend": return "Remove"
		"challenge": return "Challenge"
		"friend_chat_btn": return "Chat"
		"friends_badge": return "Friend"
		"incoming_title": return "Incoming Friend Requests"
		"friends_title": return "Friends List"
		"outgoing_title": return "Outgoing Requests"
		"no_players": return "No players found."
		"no_friends": return "No friends yet. Search a Player ID to add friends!"
		"chat_hint": return "Write a message to everyone on the server..."
		"chat_send": return "Send"
		"chat_empty": return "No messages yet. Say hello!"
		"dm_title": return "Private Chat with %s (#%s)"
		"dm_hint": return "Write a private message..."
		"dm_empty": return "No messages yet."
		"rate_limited": return "Sending messages too fast, please wait a moment."
		"cards_lbl": return "Cards"
		"wins_lbl": return "Wins"
		"losses_lbl": return "Losses"
		"total_copies": return "Total Copies"
		"unique_cards": return "Unique"
		"f_all": return "All"
		"f_normal": return "Normal"
		"f_effect": return "Effect"
		"f_fusion": return "Fusion"
		"f_ritual": return "Ritual"
		"f_spell": return "Spell"
		"f_trap": return "Trap"
		"prev_page": return "Prev"
		"next_page": return "Next"
		"sync_now": return "Sync Cards"
		"synced_ok": return "Your cards and stats are synced!"
		"rename_btn": return "Rename"
		"logout_btn": return "Sign Out"
		"close": return "Close"
		"challenge_wait": return "Challenge sent to %s (%s) — Waiting for response... (Room: %s)"
		"cancel_challenge": return "Cancel"
		"invite_title": return "⚔ Online Duel Challenge!"
		"invite_body": return "%s sent you a duel challenge!\n(Account: #%s  ·  Edition: %s)"
		"invite_accept": return "Accept Challenge"
		"invite_decline": return "Decline"
		"invite_declined": return "%s declined your challenge."
		"invite_offline": return "Player is offline. Share room code %s manually."
		"not_found_id": return "No player found with that ID."
		"req_sent": return "Friend request sent!"
		"now_friends": return "You are now friends!"
		"need_game": return "%s data files are required to play this duel."
		"no_cards_yet": return "No cards in this category yet."
		"pool_title": return "Online Server Mode"
		"pool_competitive": return "Competitive Mode"
		"pool_sandbox": return "Deck Testing"
		"pool_comp_desc": return "Fair ladder server: only normal progression accounts (without the Unlock All Cards code)."
		"pool_sandbox_desc": return "Free testing server: accounts with all cards unlocked (normal players may also join here to test decks)."
		"pool_locked_banner": return "Your account redeemed the Unlock All Cards code — to keep Competitive fair, you play exclusively in « Deck Testing»."
		"pool_badge_sandbox": return "Deck Testing"
		"err_sandbox_only": return "Unlocked-all accounts can only play in the « Deck Testing» server pool."
		"err_account_required": return "Ranked duels need a Google or Username account. Guest is for trials only. Your progress and cards stay when you sign up."
		"err_target_account_required": return "This player has no account yet, so you cannot invite them to a ranked duel."
		"err_account_banned": return "Your account is banned from online duels. You can appeal by sending your case ID to secondaryschool2271976@gmail.com."
		"err_pool_mismatch_comp": return "This room is in « Competitive Mode» — switch server pool and try again."
		"err_pool_mismatch_sandbox": return "This room is in « Deck Testing» — switch server pool and try again."
		"err_target_sandbox_only": return "This player is in « Deck Testing» only — switch to Deck Testing to challenge them."
	return ""


func _make_box(bg: Color, border: Color, radius := 10, bw := 2, pad := 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(bw)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(pad)
	box.anti_aliasing = true
	return box


func _style_accent_button(btn: Button, bg: Color, hover: Color, border: Color) -> void:
	btn.add_theme_font_override("font", Assets.ui_font(700))
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 8, 2, 8))
	btn.add_theme_stylebox_override("hover", _make_box(hover, DialogTheme.CYAN_SOFT, 8, 2, 8))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.18), DialogTheme.GOLD, 8, 2, 8))
	btn.add_theme_stylebox_override("disabled", _make_box(Color(0.08, 0.10, 0.18, 0.72), Color(0.35, 0.45, 0.60, 0.4), 8, 1, 8))


func _style_input(edit: LineEdit) -> void:
	var n := _make_box(Color(0.028, 0.036, 0.088, 0.98), Color(DialogTheme.CYAN, 0.45), 6, 1, 7)
	var f := _make_box(Color(0.036, 0.048, 0.115, 0.99), DialogTheme.CYAN, 6, 2, 7)
	edit.add_theme_stylebox_override("normal", n)
	edit.add_theme_stylebox_override("focus", f)
	edit.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	edit.add_theme_color_override("font_placeholder_color", Color(0.62, 0.74, 0.90, 0.55))
	edit.add_theme_color_override("caret_color", DialogTheme.CYAN)
	edit.add_theme_font_override("font", Assets.ui_font())
	edit.add_theme_font_size_override("font_size", 14)


func _ready() -> void:
	layer = 92
	_selected_game = _default_installed_game()
	_backdrop.color = Color(0.012, 0.015, 0.045, 0.86)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The dim starts below the launcher's control bar, never over it: a launcher button under an open
	# panel cannot be pressed, and the player learns to press an empty spot first. The launcher tells
	# us where the bar ends; until it does, the bar is zero and the dim covers everything.
	_backdrop.offset_top = _backdrop_top
	_backdrop.hide()
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(center)

	_build_login_panel(center)
	_build_picker_panel(center)
	_build_hub_panel(center)
	_build_dm_panel()
	_build_invite_panel()
	_fit_panels_to_viewport()
	get_viewport().size_changed.connect(_fit_panels_to_viewport)

	Online.session_changed.connect(_on_session_changed)
	Online.friend_request_received.connect(_on_friend_request_received)
	Online.friend_accepted_received.connect(_on_friend_accepted_received)
	Online.duel_invite_received.connect(_on_duel_invite_received)
	Online.invite_declined_received.connect(_on_invite_declined_received)
	Online.invite_status_received.connect(_on_invite_status_received)
	Online.invite_error_received.connect(_on_invite_error_received)
	Online.matchmaking_queued.connect(_on_matchmaking_queued)
	Online.matchmaking_found.connect(_on_matchmaking_found)
	Online.matchmaking_left.connect(_on_matchmaking_left)
	Online.matchmaking_error_received.connect(_on_matchmaking_error_received)
	Online.global_chat_received.connect(_on_global_chat_received)
	Online.dm_received.connect(_on_dm_received)
	Online.chat_error_received.connect(_on_chat_error_received)
	Online.report_sent.connect(_on_report_sent)
	Online.ban_changed.connect(_on_ban_changed)
	Online.watch_list_received.connect(_on_watch_list)


func _exit_tree() -> void:
	if Online.session_changed.is_connected(_on_session_changed):
		Online.session_changed.disconnect(_on_session_changed)
	if Online.friend_request_received.is_connected(_on_friend_request_received):
		Online.friend_request_received.disconnect(_on_friend_request_received)
	if Online.friend_accepted_received.is_connected(_on_friend_accepted_received):
		Online.friend_accepted_received.disconnect(_on_friend_accepted_received)
	if Online.duel_invite_received.is_connected(_on_duel_invite_received):
		Online.duel_invite_received.disconnect(_on_duel_invite_received)
	if Online.invite_declined_received.is_connected(_on_invite_declined_received):
		Online.invite_declined_received.disconnect(_on_invite_declined_received)
	if Online.invite_status_received.is_connected(_on_invite_status_received):
		Online.invite_status_received.disconnect(_on_invite_status_received)
	if Online.invite_error_received.is_connected(_on_invite_error_received):
		Online.invite_error_received.disconnect(_on_invite_error_received)
	if Online.matchmaking_queued.is_connected(_on_matchmaking_queued):
		Online.matchmaking_queued.disconnect(_on_matchmaking_queued)
	if Online.matchmaking_found.is_connected(_on_matchmaking_found):
		Online.matchmaking_found.disconnect(_on_matchmaking_found)
	if Online.matchmaking_left.is_connected(_on_matchmaking_left):
		Online.matchmaking_left.disconnect(_on_matchmaking_left)
	if Online.matchmaking_error_received.is_connected(_on_matchmaking_error_received):
		Online.matchmaking_error_received.disconnect(_on_matchmaking_error_received)
	if Online.global_chat_received.is_connected(_on_global_chat_received):
		Online.global_chat_received.disconnect(_on_global_chat_received)
	if Online.dm_received.is_connected(_on_dm_received):
		Online.dm_received.disconnect(_on_dm_received)
	if Online.chat_error_received.is_connected(_on_chat_error_received):
		Online.chat_error_received.disconnect(_on_chat_error_received)
	if Online.watch_list_received.is_connected(_on_watch_list):
		Online.watch_list_received.disconnect(_on_watch_list)


func _fit_panels_to_viewport() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 10.0 or vp.y <= 10.0:
		return
	var login_w: float = minf(540.0, vp.x - 28.0)
	_login_panel.custom_minimum_size = Vector2(login_w, 0)
	var pick_w: float = minf(760.0, vp.x - 24.0)
	_picker_panel.custom_minimum_size = Vector2(pick_w, 0)
	_hub_panel.custom_minimum_size = Vector2(0, 0)
	_layout_tab_rows()
	if is_instance_valid(_dm_panel):
		_dm_panel.custom_minimum_size = Vector2(minf(520.0, vp.x - 28.0), minf(440.0, vp.y - 40.0))
	if is_instance_valid(_invite_panel) and _invite_panel.visible:
		_center_invite_panel()


## Where the dim starts. Called by the launcher with the bottom edge of its control bar.
func set_backdrop_top(px: float) -> void:
	_backdrop_top = maxf(0.0, px)
	if _backdrop != null:
		_backdrop.offset_top = _backdrop_top


func is_open() -> bool:
	return _mode != "" or _invite_panel.visible or _dm_panel.visible


## The launcher's "check for updates" button is pinned at a fixed top band (launcher_android.gd:282,
## CHECK_TOP = 58) and the launcher's controls see a press before this layer's controls do, so a tap
## on the top-right tab also pressed that button and opened the version dialog inside the hub. The
## button belongs to the main screen: while anything of ours is showing, it is hidden and inert.
func _sync_launcher_update_button() -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var controls: Variant = host.get("_controls")
	if controls != null and "hub_open" in controls:
		controls.hub_open = is_open()
	# The circles in that bar are drawn UNDER this full-screen panel, so they must be inert while it
	# is up, or they take a press meant for a control at the bottom of this screen. Only the hub
	# panel is full screen: the login and picker panels start below the bar and leave it live.
	if controls != null and "hub_full" in controls:
		controls.hub_full = (_mode == "hub")


func open_login(after_mode := "") -> void:
	_after_login_mode = after_mode
	_mode = "login"
	_google_polling = false
	_set_login_busy(false)
	_login_register_mode = false
	_update_login_mode_ui()
	_login_status.text = ""
	_fit_panels_to_viewport()
	_backdrop.show()
	_picker_panel.hide()
	_hub_panel.hide()
	_login_panel.show()
	_sync_launcher_update_button()


func open_game_picker() -> void:
	if not Online.is_logged_in():
		open_login("pick_game")
		return
	_stop_active_room_wait()
	_mode = "pick_game"
	_fit_panels_to_viewport()
	_backdrop.show()
	_login_panel.hide()
	_hub_panel.hide()
	_picker_panel.show()
	_refresh_picker_cards()
	_sync_launcher_update_button()


func open_hub(initial_tab := "duel", game_id := "") -> void:
	if not Online.is_logged_in():
		open_login("pick_game" if initial_tab == "duel" else initial_tab)
		return
	if game_id != "" and game_id in ONLINE_GAMES:
		_selected_game = game_id
	elif not Paths.has_game(_selected_game):
		_selected_game = _default_installed_game()
	_mode = "hub"
	_hub_tab = initial_tab
	# Warm the friend list so a challenge can tell a friend (no ranked points) from a stranger.
	Online.fetch_friends()
	_fit_panels_to_viewport()
	_backdrop.show()
	_login_panel.hide()
	_picker_panel.hide()
	_hub_panel.show()
	_refresh_hub_header()
	if initial_tab == "profile":
		_open_profile_by_id(Online.player_id)
	else:
		_switch_tab(initial_tab)
	_sync_launcher_update_button()


func _on_login_succeeded() -> void:
	Online.startup_prompt_dismissed = true
	LauncherSettings.save_preferences()
	if _after_login_mode == "pick_game":
		open_game_picker()
	elif _after_login_mode == "profile":
		open_hub("profile")
	elif _after_login_mode == "friends":
		open_hub("friends")
	else:
		# Startup login complete: close cleanly so user sees the main menu with their Online ID ready.
		close_all()


func _stop_active_room_wait() -> void:
	if _matchmaking:
		_cancel_matchmaking()
	if _waiting_challenge:
		_cancel_challenge()
	if _duel_hosting or _duel_joining:
		_duel_hosting = false
		_duel_joining = false
		if Lan.active() and Lan.players() < 2:
			Lan.close()


func close_all() -> void:
	if _invite_panel.visible:
		_on_decline_invite()
		return
	_close_dm_modal()
	_stop_active_room_wait()
	_google_polling = false
	_set_login_busy(false)
	if _mode == "login":
		Online.startup_prompt_dismissed = true
		LauncherSettings.save_preferences()
	_mode = ""
	_backdrop.hide()
	_login_panel.hide()
	_picker_panel.hide()
	_hub_panel.hide()
	_sync_launcher_update_button()


# --- 1. Startup Login Panel ---

func _build_login_panel(parent: Control) -> void:
	_login_panel.theme = DialogTheme.theme()
	_login_panel.add_theme_stylebox_override("panel", _make_box(DialogTheme.BACKGROUND, DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.55), 14, 2, 12))
	_login_panel.custom_minimum_size = Vector2(540, 0)
	_login_panel.hide()
	parent.add_child(_login_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_login_panel.add_child(v)

	_login_title = Label.new()
	_login_title.text = _t("login_title")
	_login_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_login_title.add_theme_font_override("font", Assets.ui_font(700))
	_login_title.add_theme_font_size_override("font_size", 19)
	_login_title.add_theme_color_override("font_color", DialogTheme.GOLD)
	v.add_child(_login_title)

	var sub := Label.new()
	sub.text = _t("login_sub")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
	v.add_child(sub)

	var google_row := HBoxContainer.new()
	google_row.add_theme_constant_override("separation", 8)
	v.add_child(google_row)

	_google_btn = Button.new()
	_google_btn.text = _t("google_btn")
	_google_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_google_btn.custom_minimum_size = Vector2(0, 38)
	_google_btn.add_theme_font_size_override("font_size", 14)
	_style_accent_button(_google_btn, Color(0.14, 0.36, 0.78, 0.98), Color(0.20, 0.45, 0.90, 1.0), DialogTheme.GOLD)
	_google_btn.pressed.connect(_on_google_pressed)
	google_row.add_child(_google_btn)

	_google_cancel_btn = Button.new()
	_google_cancel_btn.text = _t("google_cancel")
	_google_cancel_btn.custom_minimum_size = Vector2(120, 38)
	_google_cancel_btn.hide()
	_google_cancel_btn.pressed.connect(_cancel_google_login)
	google_row.add_child(_google_cancel_btn)

	var g_note := Label.new()
	g_note.text = _t("google_note")
	g_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g_note.add_theme_font_size_override("font_size", 11)
	g_note.add_theme_color_override("font_color", Color(0.76, 0.72, 0.64))
	v.add_child(g_note)

	v.add_child(HSeparator.new())

	var g_lbl := Label.new()
	g_lbl.text = _t("guest_section")
	g_lbl.add_theme_font_size_override("font_size", 12)
	v.add_child(g_lbl)

	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 8)
	v.add_child(g_row)

	_guest_name_input = LineEdit.new()
	_guest_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PlayerName.enforce_live(_guest_name_input)
	_guest_name_input.placeholder_text = _t("guest_hint")
	var lan_cfg: Variant = SaveData.data.get("lan", {})
	if lan_cfg is Dictionary:
		_guest_name_input.text = PlayerName.cap(str((lan_cfg as Dictionary).get("name", "")))
	_style_input(_guest_name_input)
	g_row.add_child(_guest_name_input)

	_guest_btn = Button.new()
	_guest_btn.text = _t("guest_btn")
	_guest_btn.custom_minimum_size = Vector2(146, 34)
	_guest_btn.pressed.connect(_on_guest_pressed)
	g_row.add_child(_guest_btn)

	v.add_child(HSeparator.new())

	var a_lbl := Label.new()
	a_lbl.text = _t("account_section")
	a_lbl.add_theme_font_size_override("font_size", 12)
	v.add_child(a_lbl)

	var cred_row := HBoxContainer.new()
	cred_row.add_theme_constant_override("separation", 8)
	v.add_child(cred_row)

	_user_input = LineEdit.new()
	_user_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_user_input.max_length = 24
	_user_input.placeholder_text = _t("user_hint")
	_style_input(_user_input)
	cred_row.add_child(_user_input)

	_pass_input = LineEdit.new()
	_pass_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pass_input.max_length = 72
	_pass_input.secret = true
	_pass_input.placeholder_text = _t("pass_hint")
	_style_input(_pass_input)
	cred_row.add_child(_pass_input)

	_display_row = HBoxContainer.new()
	_display_row.hide()
	v.add_child(_display_row)

	_display_input = LineEdit.new()
	_display_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PlayerName.enforce_live(_display_input)
	_display_input.placeholder_text = _t("disp_hint")
	_style_input(_display_input)
	_display_row.add_child(_display_input)

	var a_btns := HBoxContainer.new()
	a_btns.add_theme_constant_override("separation", 8)
	v.add_child(a_btns)

	_auth_submit_btn = Button.new()
	_auth_submit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auth_submit_btn.custom_minimum_size = Vector2(0, 34)
	_auth_submit_btn.pressed.connect(_on_account_submit)
	a_btns.add_child(_auth_submit_btn)

	_auth_switch_btn = Button.new()
	_auth_switch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auth_switch_btn.custom_minimum_size = Vector2(0, 34)
	_auth_switch_btn.pressed.connect(func() -> void:
		_login_register_mode = not _login_register_mode
		_update_login_mode_ui())
	a_btns.add_child(_auth_switch_btn)

	_login_status = Label.new()
	_login_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_login_status.custom_minimum_size = Vector2(0, 18)
	_login_status.add_theme_font_size_override("font_size", 12)
	v.add_child(_login_status)

	_offline_btn = Button.new()
	_offline_btn.text = _t("offline_btn")
	_offline_btn.custom_minimum_size = Vector2(0, 32)
	_offline_btn.pressed.connect(close_all)
	v.add_child(_offline_btn)

	_update_login_mode_ui()


func _update_login_mode_ui() -> void:
	_display_row.visible = _login_register_mode
	_auth_submit_btn.text = _t("register_btn") if _login_register_mode else _t("login_btn")
	_auth_switch_btn.text = _t("switch_to_login") if _login_register_mode else _t("switch_to_reg")


func _set_login_busy(busy: bool) -> void:
	_busy = busy
	if is_instance_valid(_google_btn):
		_google_btn.disabled = busy
	if is_instance_valid(_guest_btn):
		_guest_btn.disabled = busy
	if is_instance_valid(_auth_submit_btn):
		_auth_submit_btn.disabled = busy
	if is_instance_valid(_auth_switch_btn):
		_auth_switch_btn.disabled = busy
	if is_instance_valid(_google_cancel_btn):
		_google_cancel_btn.visible = _google_polling


func _cancel_google_login() -> void:
	_google_polling = false
	_google_state = ""
	_set_login_busy(false)
	_login_status.text = ""


func _poll_google_once() -> void:
	if not _google_polling or _google_state == "" or _google_poll_ticking:
		return
	_google_poll_ticking = true
	var poll: Dictionary = await Online.poll_google_login(_google_state)
	_google_poll_ticking = false
	if not _google_polling:
		return
	var st: String = str(poll.get("status", ""))
	if st == "done":
		_google_polling = false
		_google_state = ""
		_set_login_busy(false)
		if DisplayServer.get_name() != "headless":
			DisplayServer.window_request_attention()
		_on_login_succeeded()
	elif st == "error" or st == "expired":
		_google_polling = false
		_google_state = ""
		_set_login_busy(false)
		_login_status.text = _t("err_net")
		_login_status.add_theme_color_override("font_color", Color(1.0, 0.52, 0.45))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		if _google_polling and _google_state != "":
			_poll_google_once()


func _login_error_text(code: String) -> String:
	match code:
		"invalid_credentials": return _t("err_creds")
		"invalid_username": return _t("err_user")
		"invalid_password": return _t("err_pass")
		"username_taken": return _t("err_taken")
		"google_not_configured": return _t("google_unconfigured")
		_: return _t("err_net")


func _on_guest_pressed() -> void:
	if _busy: return
	_set_login_busy(true)
	_login_status.text = _t("connecting")
	_login_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	var res: Dictionary = await Online.login_guest(PlayerName.cap(_guest_name_input.text))
	_set_login_busy(false)
	if bool(res.get("ok", false)):
		_on_login_succeeded()
	else:
		_login_status.text = _login_error_text(str(res.get("error", "")))
		_login_status.add_theme_color_override("font_color", Color(1.0, 0.52, 0.45))


func _on_account_submit() -> void:
	if _busy: return
	_set_login_busy(true)
	_login_status.text = _t("connecting")
	_login_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	var res: Dictionary
	if _login_register_mode:
		res = await Online.register_account(_user_input.text, _pass_input.text, PlayerName.cap(_display_input.text))
	else:
		res = await Online.login_account(_user_input.text, _pass_input.text)
	_set_login_busy(false)
	if bool(res.get("ok", false)):
		_on_login_succeeded()
	else:
		_login_status.text = _login_error_text(str(res.get("error", "")))
		_login_status.add_theme_color_override("font_color", Color(1.0, 0.52, 0.45))


func _on_google_pressed() -> void:
	if _busy: return
	_set_login_busy(true)
	_login_status.text = _t("connecting")
	_login_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	var start: Dictionary = await Online.start_google_login()
	if not bool(start.get("ok", false)):
		_set_login_busy(false)
		_login_status.text = _login_error_text(str(start.get("error", "")))
		_login_status.add_theme_color_override("font_color", Color(1.0, 0.52, 0.45))
		return
	var auth_url: String = str(start.get("authUrl", ""))
	_google_state = str(start.get("state", ""))
	if auth_url == "" or _google_state == "":
		_set_login_busy(false)
		_login_status.text = _t("err_net")
		return
	_google_polling = true
	_set_login_busy(true)
	OS.shell_open(auth_url)
	_login_status.text = _t("google_wait")
	var deadline: int = Time.get_ticks_msec() + 180000
	while _google_polling and Time.get_ticks_msec() < deadline:
		await get_tree().create_timer(1.0).timeout
		if not _google_polling:
			break
		await _poll_google_once()
	if _google_polling:
		_google_polling = false
		_google_state = ""
		_set_login_busy(false)


# --- 2. Edition Picker Screen (Yugi / Kaiba) ---

func _build_picker_panel(parent: Control) -> void:
	_picker_panel.theme = DialogTheme.theme()
	_picker_panel.add_theme_stylebox_override("panel", _make_box(DialogTheme.BACKGROUND, DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.55), 16, 2, 18))
	_picker_panel.custom_minimum_size = Vector2(760, 0)
	_picker_panel.hide()
	parent.add_child(_picker_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_picker_panel.add_child(v)

	# Top identity & quick links bar
	var top := HBoxContainer.new()
	top.name = "HubTop"
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)

	_picker_me_label = Label.new()
	_picker_me_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker_me_label.add_theme_font_override("font", Assets.ui_font(700))
	_picker_me_label.add_theme_font_size_override("font_size", 15)
	_picker_me_label.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	top.add_child(_picker_me_label)

	_picker_friends_btn = Button.new()
	_picker_friends_btn.text = _t("tab_friends")
	_picker_friends_btn.pressed.connect(func() -> void: open_hub("friends"))
	top.add_child(_picker_friends_btn)

	var prof_btn := Button.new()
	prof_btn.text = _t("tab_profile")
	prof_btn.pressed.connect(func() -> void: open_hub("profile"))
	top.add_child(prof_btn)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 34)
	close_btn.pressed.connect(close_all)
	top.add_child(close_btn)

	var title := Label.new()
	title.text = _t("picker_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", DialogTheme.GOLD)
	v.add_child(title)

	var sub := Label.new()
	sub.text = _t("picker_sub")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
	v.add_child(sub)

	_picker_cards_row = HBoxContainer.new()
	_picker_cards_row.add_theme_constant_override("separation", 12)
	v.add_child(_picker_cards_row)

	_picker_status = Label.new()
	_picker_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_picker_status.add_theme_font_size_override("font_size", 13)
	v.add_child(_picker_status)


func _refresh_picker_cards() -> void:
	var dot: String = "● " if Online.presence_connected else "○ "
	_picker_me_label.text = "%s%s   ·   ID: %s" % [dot, Online.display_name, Online.id_text()]
	var f_txt: String = _t("tab_friends")
	var fr_badge: int = Online.incoming_request_count + Online.total_dm_unread()
	if fr_badge > 0:
		f_txt += " (%d)" % fr_badge
	_picker_friends_btn.text = f_txt
	_picker_status.text = ""

	for c in _picker_cards_row.get_children():
		c.queue_free()

	var accents: Dictionary = {
		"yugi": Color(0.58, 0.34, 0.82),
		"kaiba": Color(0.24, 0.60, 0.88),
		"joey": Color(0.86, 0.54, 0.22)
	}
	for game_id: String in ONLINE_GAMES:
		var installed: bool = Paths.has_game(game_id)
		var accent: Color = accents.get(game_id, DialogTheme.GOLD)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var border_col: Color = accent.lightened(0.25) if installed else Color(0.28, 0.34, 0.48, 0.5)
		var bg_col: Color = DialogTheme.SURFACE if installed else Color(0.04, 0.05, 0.11, 0.84)
		card.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 12, 2, 12))
		_picker_cards_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)

		var logo_rect := TextureRect.new()
		logo_rect.custom_minimum_size = Vector2(0, 108)
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if installed:
			logo_rect.texture = TitleArt.logo_texture(game_id)
		else:
			logo_rect.modulate = Color(0.4, 0.4, 0.45, 0.6)
		cv.add_child(logo_rect)

		var name_lbl := Label.new()
		name_lbl.text = _game_name(game_id)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_override("font", Assets.ui_font(700))
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT if installed else Color(0.6, 0.58, 0.62))
		cv.add_child(name_lbl)

		var status_lbl := Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 12)
		if installed:
			status_lbl.text = "● %s · %s" % [_t("installed_ready"), _t("deck_info") % _deck_card_count(game_id)]
			status_lbl.add_theme_color_override("font_color", Color(0.45, 0.94, 0.58))
		else:
			status_lbl.text = _t("not_installed")
			status_lbl.add_theme_color_override("font_color", Color(0.70, 0.56, 0.56))
		cv.add_child(status_lbl)

		var enter_btn := Button.new()
		enter_btn.text = _t("enter_online")
		enter_btn.custom_minimum_size = Vector2(0, 40)
		enter_btn.disabled = not installed
		if installed:
			_style_accent_button(enter_btn, accent.darkened(0.28), accent.darkened(0.08), DialogTheme.GOLD)
		enter_btn.pressed.connect(func() -> void: open_hub("duel", game_id))
		cv.add_child(enter_btn)


# --- 3. Complete Edition Online Hub ---

func _build_hub_panel(_center: Control) -> void:
	var host := Control.new()
	host.name = "HubHost"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(host)

	_hub_panel.theme = DialogTheme.theme()
	_hub_panel.add_theme_stylebox_override("panel", _make_box(DialogTheme.BACKGROUND, DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.55), 0, 0, 12))
	_hub_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hub_panel.custom_minimum_size = Vector2(0, 0)
	_layout_tab_rows()
	_hub_panel.hide()
	host.add_child(_hub_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	_hub_panel.add_child(root_v)

	# Top bar: player identity + edition switcher + copy ID + close. Arabic reads right to left,
	# so the identity sits at the right edge and the close button ends up at the far left.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.layout_direction = Control.LAYOUT_DIRECTION_RTL
	root_v.add_child(top)

	_hub_presence_dot = Label.new()
	_hub_presence_dot.text = "●"
	_hub_presence_dot.add_theme_font_size_override("font_size", 20)
	_hub_presence_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_hub_presence_dot)

	# The identity line has to be able to SHRINK. A Label reports its own text width as its minimum, so
	# in a row with the edition pills and the close button it pushed them off the left edge at phone
	# width and the player lost the first half of his own name (measured at 540 wide in English with a
	# long name: "Tournamentist 900" rendered as "tist 900"). A plain Control has no text, so its
	# minimum is nothing: the row gives it what is left and clips what does not fit, and the ellipsis
	# falls on the pool word rather than on the name.
	var me_host := Control.new()
	me_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	me_host.custom_minimum_size = Vector2(0, 24)
	me_host.clip_contents = true
	top.add_child(me_host)
	_hub_me_label = Label.new()
	_hub_me_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hub_me_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_me_label.clip_text = true
	_hub_me_label.add_theme_font_override("font", Assets.ui_font(700))
	_hub_me_label.add_theme_font_size_override("font_size", 18)
	_hub_me_label.add_theme_color_override("font_color", DialogTheme.GOLD)
	me_host.add_child(_hub_me_label)
	_hub_me_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The full line stays reachable when it is cut: the tooltip carries what the row cannot show.
	_hub_me_label.mouse_filter = Control.MOUSE_FILTER_PASS

	# Edition switcher pills (Yugi | Kaiba): Joey is not offered online.
	for g: String in ONLINE_GAMES:
		var gbtn := Button.new()
		gbtn.text = _game_short(g)
		gbtn.custom_minimum_size = Vector2(70, 44)
		gbtn.add_theme_font_size_override("font_size", 16)
		gbtn.pressed.connect(func() -> void: _switch_selected_game(g))
		top.add_child(gbtn)
		_game_switch_btns[g] = gbtn

	_hub_copy_id_btn = Button.new()
	_hub_copy_id_btn.text = _t("copy_id")
	_hub_copy_id_btn.custom_minimum_size = Vector2(104, 44)
	_hub_copy_id_btn.add_theme_font_size_override("font_size", 15)
	_hub_copy_id_btn.pressed.connect(func() -> void:
		if Online.player_id != "":
			DisplayServer.clipboard_set(Online.player_id)
			_set_hub_status(_t("copied_id") % Online.player_id, Color(0.65, 0.95, 0.65)))
	top.add_child(_hub_copy_id_btn)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(46, 44)
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.pressed.connect(close_all)
	top.add_child(close_btn)

	# Challenge waiting banner (hidden unless actively challenging someone)
	_challenge_banner = PanelContainer.new()
	_challenge_banner.add_theme_stylebox_override("panel", _make_box(Color(0.16, 0.11, 0.04, 0.96), DialogTheme.GOLD, 8, 2, 8))
	_challenge_banner.hide()
	root_v.add_child(_challenge_banner)
	var ch_row := HBoxContainer.new()
	ch_row.add_theme_constant_override("separation", 8)
	_challenge_banner.add_child(ch_row)
	_challenge_label = Label.new()
	_challenge_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_challenge_label.add_theme_font_size_override("font_size", 15)
	_challenge_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	ch_row.add_child(_challenge_label)
	var ch_cancel := Button.new()
	ch_cancel.text = _t("cancel_challenge")
	ch_cancel.pressed.connect(_cancel_challenge)
	ch_row.add_child(ch_cancel)

	# Seven tabs, one row, full width
	# The tab block is laid out by _layout_tab_rows(), which reads the canvas shape: a tall canvas
	# gets two rows of four at font 22, a short one gets a single row at font 13.
	_tabs_box = VBoxContainer.new()
	_tabs_box.name = "HubTabs"
	_tabs_box.add_theme_constant_override("separation", 3)
	root_v.add_child(_tabs_box)
	_layout_tab_rows()

	_hub_content = VBoxContainer.new()
	_hub_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hub_content.add_theme_constant_override("separation", 8)
	root_v.add_child(_hub_content)

	_hub_status_label = Label.new()
	_hub_status_label.custom_minimum_size = Vector2(0, 22)
	_hub_status_label.add_theme_font_size_override("font_size", 14)
	root_v.add_child(_hub_status_label)

func _hub_availability_color() -> Color:
	return Color(0.28, 0.88, 0.42) if Online.play_online_this_session else Color(0.95, 0.24, 0.24)


func _update_hub_presence_marker() -> void:
	if not is_instance_valid(_hub_presence_dot):
		return
	_hub_presence_dot.text = "●"
	_hub_presence_dot.modulate = _hub_availability_color()


func _switch_selected_game(game_id: String) -> void:
	if not Paths.has_game(game_id):
		_set_hub_status(_t("need_game") % _game_name(game_id), Color(1.0, 0.58, 0.45))
		return
	if _selected_game == game_id:
		return
	_stop_active_room_wait()
	_selected_game = game_id
	_refresh_hub_header()
	if _hub_tab == "duel":
		_switch_tab("duel")


func _refresh_hub_header() -> void:
	_update_hub_presence_marker()
	var pool_tag: String = "  ·  " + Online.pool_label(Online.effective_pool())
	_hub_me_label.text = "%s  ·  %s%s" % [Online.display_name, Online.id_text(), pool_tag]
	_hub_me_label.tooltip_text = _hub_me_label.text
	var f_txt: String = _t("tab_friends")
	var fr_badge: int = Online.incoming_request_count + Online.total_dm_unread()
	if fr_badge > 0:
		f_txt += " (%d)" % fr_badge
	if _tab_btns.has("friends"):
		var fbtn: Button = _tab_btns["friends"]
		fbtn.text = f_txt
	for g: String in ONLINE_GAMES:
		var btn: Button = _game_switch_btns.get(g)
		if btn == null:
			continue
		var installed: bool = Paths.has_game(g)
		btn.disabled = not installed
		if g == _selected_game:
			_style_accent_button(btn, Color(0.10, 0.32, 0.54, 0.98), Color(0.14, 0.42, 0.68, 1.0), DialogTheme.CYAN)
		else:
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")
			btn.remove_theme_stylebox_override("pressed")
			btn.remove_theme_stylebox_override("disabled")
			btn.remove_theme_color_override("font_color")
	# The selected tab used to be drawn by disabling it, which handed its label the theme's disabled
	# colour: the active tab came out the dimmest thing on the row (measured 2.74:1 against 12.43:1
	# for the inactive ones) and read as unavailable. It stays enabled and carries its own box and ink.
	for t: String in _tab_btns.keys():
		var tb: Button = _tab_btns[t]
		var is_on: bool = _hub_tab == t
		tb.disabled = false
		var box: StyleBox = _tab_box_on if is_on else _tab_box_off
		if box != null:
			for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
				tb.add_theme_stylebox_override(st, box)
		tb.add_theme_color_override("font_color", TAB_INK_ON if is_on else TAB_INK_OFF)
		tb.add_theme_color_override("font_hover_color", TAB_INK_ON)
		tb.add_theme_color_override("font_pressed_color", TAB_INK_ON)
		tb.add_theme_color_override("font_disabled_color", TAB_INK_OFF)


func _set_hub_status(text: String, color := Color(1.0, 0.94, 0.72)) -> void:
	_hub_status_label.text = text
	_hub_status_label.horizontal_alignment = _hub_status_alignment()
	_hub_status_label.add_theme_color_override("font_color", color)


## Arabic reads right to left: right-align the status block. English and Spanish keep the left edge.
## Note: this label has autowrap OFF; its Arabic line fits only because it is short. A longer Arabic
## sentence here overflows the panel instead of wrapping, so re-check the width if the notice changes.
func _hub_status_alignment() -> HorizontalAlignment:
	if is_instance_valid(Assets) and Assets.lang == "a":
		return HORIZONTAL_ALIGNMENT_RIGHT
	return HORIZONTAL_ALIGNMENT_LEFT


## A single viewport for a tab's flowing content. Tabs that already size their
## own lists keep their existing layout. The tab strip stays above this viewport.
func _add_page_scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "HubPageScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hub_content.add_child(scroll)
	return scroll


func _clear_hub_content() -> void:
	for c in _hub_content.get_children():
		c.queue_free()


func _switch_tab(tab: String) -> void:
	if tab == "activity":
		tab = "chat"
	if tab != "duel" and (_duel_hosting or _duel_joining or _matchmaking):
		_stop_active_room_wait()
	_hub_tab = tab
	_refresh_hub_header()
	_clear_hub_content()
	if tab == "duel":
		_build_duel_view()
	elif tab == "players":
		_build_players_view()
		_load_players()
	elif tab == "ranked":
		_ranked_tab = RankedTab.new()
		_ranked_tab.build(_hub_content, _set_hub_status, func() -> bool: return _hub_tab == "ranked")
	elif tab == "friends":
		_build_friends_view()
		_load_friends()
	elif tab == "chat":
		_build_activity_view()
		_load_global_chat()
	elif tab == "profile":
		_build_profile_view()
	elif tab == "live":
		_build_live_view()
	elif tab == "settings":
		_build_settings_view()
	_ui_scale(_hub_content, 1.22)

## The id as a screen should print it: an empty id must not become a bare "#", which is what a player
## with no session sees and which reads as a bug rather than as "not signed in".
func _id_text(id: String) -> String:
	var clean: String = id.strip_edges()
	return "#" + clean if clean != "" else "—"


## Tab: بث مباشر. Its own tab, as he asked; the room tools stay in المبارزة and the live list lives here.
func _build_live_view() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hub_content.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	_append_live_section(body)


## One line that explains an empty space instead of leaving a void, so no tab reads as broken when the
## honest answer is "there is nothing here yet".
func _empty_line(key: String) -> Label:
	var l := Label.new()
	l.text = _t(key)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.74, 0.78, 0.74))
	return l


func _build_duel_view() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hub_content.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	# Selected edition banner + Edit Deck shortcut
	var ed_box := PanelContainer.new()
	ed_box.add_theme_stylebox_override("panel", _make_box(DialogTheme.SURFACE, Color(DialogTheme.CYAN, 0.55), 10, 1, 10))
	body.add_child(ed_box)
	var ed_row := HBoxContainer.new()
	ed_row.add_theme_constant_override("separation", 12)
	ed_box.add_child(ed_row)

	var logo := TextureRect.new()
	logo.custom_minimum_size = Vector2(110, 62)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if Paths.has_game(_selected_game):
		logo.texture = TitleArt.logo_texture(_selected_game)
	ed_row.add_child(logo)

	var ed_info := VBoxContainer.new()
	ed_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed_info.alignment = BoxContainer.ALIGNMENT_CENTER
	ed_row.add_child(ed_info)

	var ed_title := Label.new()
	ed_title.text = _game_name(_selected_game)
	ed_title.add_theme_font_override("font", Assets.ui_font(700))
	ed_title.add_theme_font_size_override("font_size", 17)
	ed_title.add_theme_color_override("font_color", DialogTheme.GOLD)
	ed_info.add_child(ed_title)

	var ed_deck := Label.new()
	ed_deck.text = _t("online_deck_info") % [_online_deck_card_count(), SaveData.online_deck_range_text()]
	ed_deck.add_theme_font_size_override("font_size", 13)
	ed_deck.add_theme_color_override("font_color", Color(0.86, 0.80, 0.68))
	ed_info.add_child(ed_deck)

	var deck_btn := Button.new()
	deck_btn.text = _t("edit_online_deck")
	deck_btn.custom_minimum_size = Vector2(140, 38)
	deck_btn.pressed.connect(func() -> void:
		if not Paths.has_game(_selected_game):
			return
		var g: String = _selected_game
		close_all()
		open_online_deck_editor_requested.emit(g))
	ed_row.add_child(deck_btn)

	# Sin cuenta vinculada el dike no viaja: decirlo donde esta la cuenta de cartas, no callarlo.
	if is_instance_valid(CloudSync) and not CloudSync.linked():
		var ed_sync := Button.new()
		ed_sync.text = _t("online_deck_local_only")
		ed_sync.flat = true
		ed_sync.alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
		ed_sync.add_theme_font_size_override("font_size", 11)
		ed_sync.add_theme_color_override("font_color", Color(0.98, 0.76, 0.36))
		ed_sync.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.55))
		ed_sync.pressed.connect(func() -> void: open_cloud_sync_requested.emit())
		body.add_child(ed_sync)

	# Online Server Pool Selector (Competitive vs Deck Testing)
	var pool_card := PanelContainer.new()
	pool_card.add_theme_stylebox_override("panel", _make_box(Color(0.065, 0.085, 0.19, 0.96), Color(DialogTheme.CYAN, 0.65), 10, 1, 10))
	body.add_child(pool_card)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	pool_card.add_child(pv)

	var pt := Label.new()
	pt.text = _t("pool_title")
	pt.add_theme_font_override("font", Assets.ui_font(700))
	pt.add_theme_font_size_override("font_size", 14)
	pt.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	pv.add_child(pt)

	var p_btns := HBoxContainer.new()
	p_btns.add_theme_constant_override("separation", 8)
	pv.add_child(p_btns)

	_pool_comp_btn = Button.new()
	_pool_comp_btn.text = _t("pool_competitive")
	_pool_comp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pool_comp_btn.custom_minimum_size = Vector2(0, 38)
	_pool_comp_btn.pressed.connect(func() -> void: _on_select_online_pool("competitive"))
	p_btns.add_child(_pool_comp_btn)

	_pool_sandbox_btn = Button.new()
	_pool_sandbox_btn.text = _t("pool_sandbox")
	_pool_sandbox_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pool_sandbox_btn.custom_minimum_size = Vector2(0, 38)
	_pool_sandbox_btn.pressed.connect(func() -> void: _on_select_online_pool("sandbox"))
	p_btns.add_child(_pool_sandbox_btn)

	_pool_info_lbl = Label.new()
	_pool_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pool_info_lbl.add_theme_font_size_override("font_size", 12)
	_pool_info_lbl.add_theme_color_override("font_color", Color(0.88, 0.86, 0.78))
	pv.add_child(_pool_info_lbl)

	_pool_lock_banner = PanelContainer.new()
	_pool_lock_banner.add_theme_stylebox_override("panel", _make_box(Color(0.24, 0.11, 0.30, 0.96), DialogTheme.GOLD, 8, 1, 8))
	var lock_lbl := Label.new()
	lock_lbl.text = _t("pool_locked_banner")
	lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lock_lbl.add_theme_font_override("font", Assets.ui_font(600))
	lock_lbl.add_theme_font_size_override("font_size", 12)
	lock_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	_pool_lock_banner.add_child(lock_lbl)
	pv.add_child(_pool_lock_banner)

	# Random Online Matchmaking Card
	var mm_card := PanelContainer.new()
	mm_card.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.11, 0.24, 0.96), DialogTheme.GOLD, 10, 2, 12))
	body.add_child(mm_card)
	var mm_v := VBoxContainer.new()
	mm_v.add_theme_constant_override("separation", 6)
	mm_card.add_child(mm_v)

	var mm_top := HBoxContainer.new()
	mm_top.add_theme_constant_override("separation", 10)
	mm_v.add_child(mm_top)

	var mm_info := VBoxContainer.new()
	mm_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mm_top.add_child(mm_info)

	var mm_t := Label.new()
	mm_t.text = _t("mm_title")
	mm_t.add_theme_font_override("font", Assets.ui_font(700))
	mm_t.add_theme_font_size_override("font_size", 16)
	mm_t.add_theme_color_override("font_color", DialogTheme.GOLD)
	mm_info.add_child(mm_t)

	var mm_d := Label.new()
	mm_d.text = _t("mm_desc") % _game_short(_selected_game)
	mm_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mm_d.add_theme_font_size_override("font_size", 12)
	mm_d.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	mm_info.add_child(mm_d)

	_matchmaking_timer_lbl = Label.new()
	# His build shows 00:00 before a queue starts. Keep that placeholder, do not blank it.
	_matchmaking_timer_lbl.text = "00:00"
	_matchmaking_timer_lbl.custom_minimum_size = Vector2(78, 0)
	_matchmaking_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_matchmaking_timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_matchmaking_timer_lbl.add_theme_font_override("font", Assets.ui_font(700))
	_matchmaking_timer_lbl.add_theme_font_size_override("font_size", 22)
	_matchmaking_timer_lbl.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	mm_top.add_child(_matchmaking_timer_lbl)

	var mm_btns := HBoxContainer.new()
	mm_btns.add_theme_constant_override("separation", 8)
	mm_v.add_child(mm_btns)

	_matchmaking_btn = Button.new()
	_matchmaking_btn.text = "%s (%s)" % [_t("mm_start"), _game_short(_selected_game)]
	_matchmaking_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_matchmaking_btn.custom_minimum_size = Vector2(0, 40)
	_style_accent_button(_matchmaking_btn, Color(0.58, 0.34, 0.08, 0.98), Color(0.72, 0.44, 0.12, 1.0), DialogTheme.GOLD)
	_matchmaking_btn.pressed.connect(_start_matchmaking)
	mm_btns.add_child(_matchmaking_btn)

	_matchmaking_cancel_btn = Button.new()
	_matchmaking_cancel_btn.text = _t("mm_cancel")
	_matchmaking_cancel_btn.custom_minimum_size = Vector2(120, 40)
	_matchmaking_cancel_btn.hide()
	_matchmaking_cancel_btn.pressed.connect(_cancel_matchmaking)
	mm_btns.add_child(_matchmaking_cancel_btn)

	_matchmaking_status = Label.new()
	_matchmaking_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_matchmaking_status.add_theme_font_size_override("font_size", 12)
	_matchmaking_status.add_theme_color_override("font_color", Color(0.95, 0.88, 0.62))
	mm_v.add_child(_matchmaking_status)

	# Row of 2 main cards: Host Room & Join Room
	var rooms_row := HBoxContainer.new()
	rooms_row.add_theme_constant_override("separation", 10)
	body.add_child(rooms_row)

	# Host Card
	var host_card := PanelContainer.new()
	host_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_card.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.11, 0.18, 0.95), Color(DialogTheme.CYAN, 0.65), 10, 1, 12))
	rooms_row.add_child(host_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 8)
	host_card.add_child(hv)

	var ht := Label.new()
	ht.text = _t("host_title")
	ht.add_theme_font_override("font", Assets.ui_font(700))
	ht.add_theme_font_size_override("font_size", 15)
	ht.add_theme_color_override("font_color", Color(0.65, 0.98, 0.72))
	hv.add_child(ht)

	var hd := Label.new()
	hd.text = _t("host_desc")
	hd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hd.add_theme_font_size_override("font_size", 12)
	hd.add_theme_color_override("font_color", Color(0.84, 0.86, 0.80))
	hv.add_child(hd)

	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	hv.add_child(code_row)

	_duel_room_code_label = Label.new()
	_duel_room_code_label.text = "------"
	_duel_room_code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_duel_room_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_duel_room_code_label.add_theme_font_override("font", Assets.ui_font(700))
	_duel_room_code_label.add_theme_font_size_override("font_size", 24)
	_duel_room_code_label.add_theme_color_override("font_color", DialogTheme.GOLD)
	code_row.add_child(_duel_room_code_label)

	_duel_copy_code_btn = Button.new()
	_duel_copy_code_btn.text = _t("copy_code")
	_duel_copy_code_btn.disabled = true
	_duel_copy_code_btn.pressed.connect(func() -> void:
		if Lan.room_code != "":
			DisplayServer.clipboard_set(Lan.room_code)
			_set_hub_status(_t("copied_code") % Lan.room_code, Color(0.65, 0.95, 0.65)))
	code_row.add_child(_duel_copy_code_btn)

	var hbtns := HBoxContainer.new()
	hbtns.add_theme_constant_override("separation", 8)
	hv.add_child(hbtns)

	_duel_host_btn = Button.new()
	_duel_host_btn.text = _t("host_btn")
	_duel_host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_duel_host_btn.custom_minimum_size = Vector2(0, 38)
	_style_accent_button(_duel_host_btn, Color(0.09, 0.36, 0.42, 0.98), Color(0.13, 0.48, 0.56, 1.0), DialogTheme.GOLD)
	_duel_host_btn.pressed.connect(_on_duel_host_pressed)
	hbtns.add_child(_duel_host_btn)

	_duel_cancel_host_btn = Button.new()
	_duel_cancel_host_btn.text = _t("cancel_room")
	_duel_cancel_host_btn.custom_minimum_size = Vector2(106, 38)
	_duel_cancel_host_btn.hide()
	_duel_cancel_host_btn.pressed.connect(_on_duel_cancel_pressed)
	hbtns.add_child(_duel_cancel_host_btn)

	# Join Card
	var join_card := PanelContainer.new()
	join_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_card.add_theme_stylebox_override("panel", _make_box(DialogTheme.SURFACE, Color(DialogTheme.GOLD, 0.55), 10, 1, 12))
	rooms_row.add_child(join_card)
	var jv := VBoxContainer.new()
	jv.add_theme_constant_override("separation", 8)
	join_card.add_child(jv)

	var jt := Label.new()
	jt.text = _t("join_title")
	jt.add_theme_font_override("font", Assets.ui_font(700))
	jt.add_theme_font_size_override("font_size", 15)
	jt.add_theme_color_override("font_color", DialogTheme.GOLD)
	jv.add_child(jt)

	_duel_join_input = LineEdit.new()
	_duel_join_input.placeholder_text = _t("join_hint")
	_duel_join_input.max_length = 12
	_duel_join_input.text_submitted.connect(func(_s: String) -> void: _on_duel_join_pressed())
	_style_input(_duel_join_input)
	jv.add_child(_duel_join_input)

	_duel_join_btn = Button.new()
	_duel_join_btn.text = _t("join_btn")
	_duel_join_btn.custom_minimum_size = Vector2(0, 38)
	_style_accent_button(_duel_join_btn, Color(0.14, 0.30, 0.64, 0.98), Color(0.20, 0.42, 0.80, 1.0), DialogTheme.CYAN)
	_duel_join_btn.pressed.connect(_on_duel_join_pressed)
	jv.add_child(_duel_join_btn)

	_duel_room_status = Label.new()
	_duel_room_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_duel_room_status.add_theme_font_size_override("font_size", 13)
	_duel_room_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	jv.add_child(_duel_room_status)

	# Local Wi-Fi / Direct IP Card
	var wifi_card := PanelContainer.new()
	wifi_card.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.068, 0.145, 0.94), Color(DialogTheme.CYAN, 0.35), 10, 1, 10))
	body.add_child(wifi_card)
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 6)
	wifi_card.add_child(wv)

	var wt := Label.new()
	wt.text = _t("wifi_title")
	wt.add_theme_font_size_override("font_size", 13)
	wt.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
	wv.add_child(wt)

	var wrow := HBoxContainer.new()
	wrow.add_theme_constant_override("separation", 8)
	wv.add_child(wrow)

	_duel_ip_input = LineEdit.new()
	_duel_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_duel_ip_input.placeholder_text = _t("ip_hint")
	_style_input(_duel_ip_input)
	wrow.add_child(_duel_ip_input)

	_duel_ip_btn = Button.new()
	_duel_ip_btn.text = _t("ip_btn")
	_duel_ip_btn.pressed.connect(_on_duel_ip_pressed)
	wrow.add_child(_duel_ip_btn)

	# Classic LAN screen: browse/host on the local network. This panel stays join-only;
	# the button only hands off to the screen that already knows how to host.
	_duel_classic_lan_btn = Button.new()
	_duel_classic_lan_btn.text = _t("classic_lan_btn")
	_duel_classic_lan_btn.custom_minimum_size = Vector2(0, 34)
	_duel_classic_lan_btn.pressed.connect(_on_duel_classic_lan_pressed)
	wv.add_child(_duel_classic_lan_btn)

	# Host from inside the panel: the same Lan.host() the LAN screen calls, so neither side has to
	# leave the hub. The address line is the point - lan.gd walks the port range, so the guest needs
	# the exact ip:port the host actually landed on, not just the IP.
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	wv.add_child(hrow)

	_duel_lan_host_btn = Button.new()
	_duel_lan_host_btn.text = _t("lan_host_btn")
	_duel_lan_host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_duel_lan_host_btn.custom_minimum_size = Vector2(0, 34)
	_duel_lan_host_btn.pressed.connect(_on_duel_lan_host_pressed)
	hrow.add_child(_duel_lan_host_btn)

	_duel_lan_status = Label.new()
	_duel_lan_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_duel_lan_status.add_theme_font_size_override("font_size", 13)
	_duel_lan_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	wv.add_child(_duel_lan_status)

	_build_trace_row(body)
	_refresh_pool_selector_ui()


## Latency trace: off by default. One line says what it records; the button saves the log with
## the system file picker (same route as the save export) so it can be attached to a message.
func _trace_text(ar: String, es: String, en: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a": return ar
	return es if lang == "s" else en


func _build_trace_row(body: VBoxContainer) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	body.add_child(box)
	var cb := CheckBox.new()
	cb.text = _trace_text("تسجيل زمن الاستجابة (للتشخيص)", "Registrar la latencia (diagnostico)", "Record latency trace (diagnostics)")
	cb.button_pressed = LauncherSettings.net_trace
	cb.toggled.connect(func(on: bool) -> void: LauncherSettings.set_net_trace(on))
	box.add_child(cb)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.text = _trace_text(
		"يسجّل توقيت كل حركة أونلاين (اللمس، الأنيميشن، الإرسال والاستقبال) في ملف نصي، بدون أسماء أو دردشة أو بيانات حساب. مغلق افتراضياً.",
		"Guarda el tiempo de cada accion online (toque, animacion, envio y recepcion) en un archivo de texto, sin nombres, chat ni datos de cuenta. Apagado por defecto.",
		"Records the timing of each online action (tap, animation, network send and receive) to a text file. No names, chat or account data. Off by default.")
	box.add_child(note)
	var btn := Button.new()
	btn.text = _trace_text("حفظ ملف التتبع", "Guardar archivo de traza", "Save trace file")
	btn.pressed.connect(_on_save_trace_pressed)
	box.add_child(btn)


func _on_save_trace_pressed() -> void:
	if not FileAccess.file_exists(NetLatencyTrace.LOG_PATH):
		_set_hub_status(_trace_text("لا يوجد تتبع بعد: فعّل الخيار والعب دويل أونلاين.", "Aun no hay traza: activa la opcion y juega un duelo online.", "No trace yet: turn it on and play an online duel."), Color(1.0, 0.52, 0.45))
		return
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.use_native_dialog = true
	dlg.current_file = "net_latency.log"
	dlg.filters = PackedStringArray(["*.log;Latency log;text/plain"])
	dlg.file_selected.connect(func(path: String) -> void:
		var err := NetLatencyTrace.export_to(path)
		if err == OK:
			_set_hub_status(_trace_text("تم حفظ ملف التتبع.", "Archivo de traza guardado.", "Trace file saved."), Color(0.65, 0.95, 0.65))
		else:
			_set_hub_status(_trace_text("تعذر حفظ الملف: ", "No se pudo guardar: ", "Could not save: ") + error_string(err), Color(1.0, 0.52, 0.45))
		dlg.queue_free())
	dlg.canceled.connect(func() -> void: dlg.queue_free())
	add_child(dlg)
	dlg.popup_file_dialog()


func _refresh_pool_selector_ui() -> void:
	if not is_instance_valid(_pool_comp_btn) or not is_instance_valid(_pool_sandbox_btn):
		return
	var unlocked: bool = Online.all_cards_unlocked
	var active_pool: String = Online.effective_pool()
	_pool_comp_btn.disabled = unlocked
	if active_pool == "competitive" and not unlocked:
		_style_accent_button(_pool_comp_btn, Color(0.11, 0.42, 0.28, 0.98), Color(0.16, 0.54, 0.36, 1.0), DialogTheme.GOLD)
		_style_accent_button(_pool_sandbox_btn, Color(0.10, 0.13, 0.24, 0.90), Color(0.16, 0.20, 0.34, 1.0), Color(DialogTheme.CYAN, 0.45))
	else:
		_style_accent_button(_pool_comp_btn, Color(0.10, 0.13, 0.24, 0.90), Color(0.16, 0.20, 0.34, 1.0), Color(DialogTheme.CYAN, 0.40))
		_style_accent_button(_pool_sandbox_btn, Color(0.36, 0.16, 0.54, 0.98), Color(0.46, 0.22, 0.68, 1.0), DialogTheme.GOLD)
	if is_instance_valid(_pool_info_lbl):
		_pool_info_lbl.text = _t("pool_sandbox_desc") if active_pool == "sandbox" else _t("pool_comp_desc")
	if is_instance_valid(_pool_lock_banner):
		_pool_lock_banner.visible = unlocked
	if is_instance_valid(_matchmaking_btn):
		_matchmaking_btn.text = "%s (%s · %s)" % [_t("mm_start"), _game_short(_selected_game), Online.pool_label(active_pool)]


func _on_select_online_pool(pool: String) -> void:
	if Online.all_cards_unlocked and pool == "competitive":
		_set_hub_status(_t("err_sandbox_only"), Color(1.0, 0.65, 0.40))
		_refresh_pool_selector_ui()
		return
	if Online.effective_pool() == pool:
		return
	_stop_active_room_wait()
	Online.set_online_pool(pool)
	_refresh_hub_header()
	_refresh_pool_selector_ui()
	_set_hub_status(Online.pool_label(Online.effective_pool()), Color(0.65, 0.95, 0.72))


func _on_duel_host_pressed() -> void:
	if not Paths.has_game(_selected_game):
		_set_hub_status(_t("need_game") % _game_name(_selected_game), Color(1.0, 0.52, 0.45))
		return
	# Joey online: opening a room asks for the password first. Wrong/empty/cancel: no room, lobby unchanged.
	OnlineRoomGate.ask(self, _selected_game, func(ok: bool, message: String) -> void:
		if ok:
			_do_duel_host()
		else:
			_set_hub_status(message, Color(1.0, 0.52, 0.45)))


func _do_duel_host() -> void:
	_stop_active_room_wait()
	var pname: String = Online.display_name if Online.display_name != "" else "Duelist"
	var err: int = Lan.host_online(Online.server_url, pname, _selected_game, Online.effective_pool())
	if err != OK:
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_duel_hosting = true
	_joining_game = _selected_game
	_duel_room_code_label.text = "..."
	_duel_copy_code_btn.disabled = true
	_duel_host_btn.disabled = true
	_duel_cancel_host_btn.show()
	_duel_room_status.text = _t("connecting")
	_set_hub_status(_t("connecting"))


func _on_duel_cancel_pressed() -> void:
	_stop_active_room_wait()
	if is_instance_valid(_duel_room_code_label):
		_duel_room_code_label.text = "------"
	if is_instance_valid(_duel_copy_code_btn):
		_duel_copy_code_btn.disabled = true
	if is_instance_valid(_duel_host_btn):
		_duel_host_btn.disabled = false
	if is_instance_valid(_duel_cancel_host_btn):
		_duel_cancel_host_btn.hide()
	if is_instance_valid(_duel_room_status):
		_duel_room_status.text = ""
	_set_hub_status("")


func _on_duel_join_pressed() -> void:
	if not Paths.has_game(_selected_game):
		_set_hub_status(_t("need_game") % _game_name(_selected_game), Color(1.0, 0.52, 0.45))
		return
	var code: String = Lan.normalize_room_code(_duel_join_input.text)
	if code == "":
		_set_hub_status(_t("bad_code"), Color(1.0, 0.58, 0.45))
		return
	# Joey online: entering a room asks for the password first. Wrong/empty/cancel: no join, code field untouched.
	OnlineRoomGate.ask(self, _selected_game, func(ok: bool, message: String) -> void:
		if ok:
			_do_duel_join(code)
		else:
			_set_hub_status(message, Color(1.0, 0.58, 0.45)), true)


func _do_duel_join(code: String) -> void:
	_stop_active_room_wait()
	var pname: String = Online.display_name if Online.display_name != "" else "Duelist"
	var err: int = Lan.join_online(Online.server_url, code, pname, _selected_game, Online.effective_pool())
	if err != OK:
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_duel_joining = true
	_joining_game = _selected_game
	_duel_room_status.text = _t("connecting")
	_set_hub_status(_t("connecting"))


## lan.gd's host walks GAME_PORT..GAME_PORT+PORT_TRIES-1 (:23, :30, :235-241), so a guest who types
## only the IP must walk the same range or a host that shifted is invisible. Each port gets a short
## window; the first one that answers wins and its number goes in the status line, so a failure to
## connect is a fact ("tried 47624-47631") rather than a shrug.
## Note for whoever reads this next: on the guest side Lan.game_port stays at the default, because
## join() does not record the port it used. The status line is the record of which port answered.
const JOIN_PROBE_SECONDS := 0.25

var _probe_answered := false


func _probe_join(host_addr: String, first_port: int) -> void:
	var last_port: int = first_port + Lan.PORT_TRIES - 1
	for i in Lan.PORT_TRIES:
		var port: int = first_port + i
		_probe_answered = false
		var on_connected := func() -> void: _probe_answered = true
		Lan.connected.connect(on_connected, CONNECT_ONE_SHOT)
		if Lan.join(host_addr, port) != OK:
			continue
		var waited := 0.0
		while waited < JOIN_PROBE_SECONDS and not _probe_answered and Lan.players() < 2:
			await get_tree().create_timer(0.05).timeout
			waited += 0.05
		if _probe_answered or Lan.players() >= 2:
			_duel_joining = true
			_joining_game = _selected_game
			_duel_room_status.text = _t("connecting")
			_set_hub_status(_t("joined_port") % port)
			return
		Lan.close()
	_set_hub_status(_t("err_net_ports") % [first_port, last_port], Color(1.0, 0.52, 0.45))


func _lan_local_ipv4() -> String:
	for address in IP.get_local_addresses():
		if address.count(".") == 3 and not address.begins_with("127.") and not address.begins_with("169.254."):
			return address
	return "127.0.0.1"


func _on_duel_lan_host_pressed() -> void:
	if _lan_hosting:
		Lan.close()
		_lan_hosting = false
		_duel_lan_host_btn.text = _t("lan_host_btn")
		_duel_lan_status.text = ""
		return
	if not Paths.has_game(_selected_game):
		_set_hub_status(_t("need_game") % _game_name(_selected_game), Color(1.0, 0.52, 0.45))
		return
	var pname: String = Online.display_name if Online.display_name != "" else "Duelist"
	var err: int = Lan.host(pname, _selected_game)
	if err != OK:
		_duel_lan_status.text = _t("lan_host_failed") % err
		return
	_lan_hosting = true
	_duel_lan_host_btn.text = _t("lan_host_stop")
	_duel_lan_status.text = _t("lan_hosting") % ("%s:%d" % [_lan_local_ipv4(), Lan.game_port])


func _on_duel_classic_lan_pressed() -> void:
	if not Paths.has_game(_selected_game):
		_set_hub_status(_t("need_game") % _game_name(_selected_game), Color(1.0, 0.52, 0.45))
		return
	open_classic_lan_requested.emit(_selected_game)


func _on_duel_ip_pressed() -> void:
	if not Paths.has_game(_selected_game):
		_set_hub_status(_t("need_game") % _game_name(_selected_game), Color(1.0, 0.52, 0.45))
		return
	var raw: String = _duel_ip_input.text.strip_edges()
	if raw == "":
		_set_hub_status(_t("bad_ip"), Color(1.0, 0.58, 0.45))
		return
	# Joey: joining a room by IP asks for the same password as the room code path.
	OnlineRoomGate.ask(self, _selected_game, func(ok: bool, message: String) -> void:
		if ok:
			_do_duel_ip_join(raw)
		else:
			_set_hub_status(message, Color(1.0, 0.58, 0.45)), true)


func _do_duel_ip_join(raw: String) -> void:
	var host_addr: String = raw
	var port: int = Lan.GAME_PORT
	if ":" in raw:
		var parts: PackedStringArray = raw.split(":", false, 1)
		host_addr = parts[0].strip_edges()
		var parsed_port: int = int(parts[1].strip_edges())
		if parsed_port > 0 and parsed_port <= 65535:
			port = parsed_port
	_stop_active_room_wait()
	Lan.local_name = Online.display_name if Online.display_name != "" else "Duelist"
	Lan.game = _selected_game
	_probe_join(host_addr, port)


# --- Tab 2: Players Directory ---

func _build_players_view() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	_hub_content.add_child(bar)

	_search_input = LineEdit.new()
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_input.placeholder_text = _t("search_hint")
	_search_input.text_submitted.connect(func(_s: String) -> void: _load_players())
	_style_input(_search_input)
	bar.add_child(_search_input)

	var s_btn := Button.new()
	s_btn.text = _t("search_btn")
	s_btn.pressed.connect(_load_players)
	bar.add_child(s_btn)

	var id_btn := Button.new()
	id_btn.text = _t("open_id_btn")
	id_btn.pressed.connect(func() -> void:
		var q: String = _search_input.text.strip_edges().trim_prefix("#")
		if q != "":
			_open_profile_by_id(q))
	bar.add_child(id_btn)

	_online_only_cb = CheckBox.new()
	_online_only_cb.text = _t("online_only")
	_online_only_cb.toggled.connect(func(_v: bool) -> void: _load_players())
	bar.add_child(_online_only_cb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hub_content.add_child(_empty_line("players_empty"))
	_hub_content.add_child(scroll)

	_players_list = VBoxContainer.new()
	_players_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_players_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_players_list)


func _load_players() -> void:
	if _players_list == null or not is_instance_valid(_players_list):
		return
	_set_hub_status(_t("connecting"))
	var q: String = _search_input.text.strip_edges() if is_instance_valid(_search_input) else ""
	var online_only: bool = _online_only_cb.button_pressed if is_instance_valid(_online_only_cb) else false
	var res: Dictionary = await Online.fetch_players(q, online_only)
	if _hub_tab != "players" or not is_instance_valid(_players_list):
		return
	for c in _players_list.get_children():
		c.queue_free()
	if not bool(res.get("ok", false)):
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_set_hub_status("")
	var list_val: Variant = res.get("players", [])
	var list: Array = list_val if list_val is Array else []
	_players_cache = list
	if list.is_empty():
		var empty := Label.new()
		empty.text = _t("no_players")
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_players_list.add_child(empty)
		return
	for item_val: Variant in list:
		if item_val is Dictionary:
			_players_list.add_child(_make_player_row(item_val as Dictionary))


func _make_player_row(p: Dictionary) -> Control:
	var pid: String = str(p.get("playerId", ""))
	var pname: String = str(p.get("displayName", "Duelist"))
	var is_on: bool = bool(p.get("online", false))
	var in_match: bool = is_on and bool(p.get("inMatch", false))
	# The launch question's answer, as the relay holds it. Missing (an older relay) reads as accepting,
	# which is the same default the relay itself uses.
	var accepts: bool = bool(p.get("acceptsChallenges", is_on))
	var fstatus: String = str(p.get("friendStatus", "none"))
	var st_val: Variant = p.get("stats", {})
	var st: Dictionary = st_val if st_val is Dictionary else {}
	var ucards: int = int(st.get("unique_cards", 0))
	var wins: int = int(st.get("wins", 0))

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(DialogTheme.SURFACE, Color(DialogTheme.CYAN, 0.38), 8, 1, 8))
	# Two lines: identity and stats on the first, actions on the second. On a phone the
	# old single line squeezed the stats label until it clipped mid-word.
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	act_row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(act_row)

	# HIS OWN PICTURE, from the relay's own row: publicPlayerSummary() carries each player's avatarUrl
	# (the Google picture) and that is the only picture another player can actually see. This row used
	# to draw ProfileAvatar.preview(int(p["avatarIcon"])) - an index that lives on the OWNER's device
	# (ProfileStore presets) and that the relay never carries, so every row read 0 and drew the same
	# built-in icon. The neutral silhouette is the fallback, the same one the match history row uses,
	# because an empty ring reads as a broken image and "no picture" is the common case: a guest has
	# no Google picture, and a locally picked preset is not on the wire.
	var avatar := Button.new()
	avatar.custom_minimum_size = Vector2(30, 30)
	avatar.expand_icon = true
	avatar.focus_mode = Control.FOCUS_NONE
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.add_theme_stylebox_override("normal", _make_box(Color(0.13, 0.17, 0.28), Color(DialogTheme.CYAN, 0.35), 15, 1, 0))
	avatar.add_theme_stylebox_override("hover", _make_box(Color(0.13, 0.17, 0.28), Color(DialogTheme.CYAN, 0.35), 15, 1, 0))
	avatar.add_theme_stylebox_override("pressed", _make_box(Color(0.13, 0.17, 0.28), Color(DialogTheme.CYAN, 0.35), 15, 1, 0))
	avatar.icon = NeutralAvatar.texture()
	var avatar_url: String = str(p.get("avatarUrl", ""))
	if avatar_url != "":
		_load_avatar(avatar, avatar_url)
	act_row.add_child(avatar)

	var dot := Label.new()
	dot.text = "●"
	# The lamp answers one question: can I challenge him? Orange while he is in a match, green when he
	# is online and said yes, RED when he is online and said no, grey when he is not connected at all.
	# Online-and-red is the state the user asked for: he is connected, and the light says he is not
	# taking challenges. It must not fall back to green, which would promise a duel he refuses.
	var lamp: Color = Color(0.55, 0.52, 0.58)
	if in_match:
		lamp = Color(1.0, 0.62, 0.20)
	elif is_on and accepts:
		lamp = Color(0.32, 0.95, 0.45)
	elif is_on:
		lamp = Color(0.95, 0.24, 0.24)
	dot.add_theme_color_override("font_color", lamp)
	act_row.add_child(dot)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.add_child(info)

	var name_lbl := Label.new()
	name_lbl.text = "%s   (#%s)" % [pname, pid]
	name_lbl.add_theme_font_override("font", Assets.ui_font(700))
	name_lbl.add_theme_font_size_override("font_size", 15)
	info.add_child(name_lbl)

	var meta := Label.new()
	# The row must never dictate the panel width: without this the longest meta line
	# widens the whole hub and pushes the last tab off the screen edge.
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sandbox_suffix: String = (" · " + _t("pool_badge_sandbox")) if bool(p.get("allCardsUnlocked", false)) else ""
	meta.text = "%s · %s: %d من %d · %s: %d%s" % [
		_t("in_match") if in_match else (_t("online_not_accepting") if (is_on and not accepts) else (_t("online") if is_on else _t("offline"))),
		_t("cards_lbl"), ucards, _catalog_total_cards(),
		_t("wins_lbl"), wins,
		sandbox_suffix
	]
	meta.add_theme_font_size_override("font_size", 12)
	meta.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
	info.add_child(meta)

	var prof_btn := Button.new()
	prof_btn.text = _t("view_profile")
	prof_btn.pressed.connect(func() -> void: _open_profile_by_id(pid))
	act_row.add_child(prof_btn)

	if fstatus == "none":
		var add_btn := Button.new()
		add_btn.text = _t("add_friend")
		add_btn.pressed.connect(func() -> void: _send_friend_request_ui(pid))
		act_row.add_child(add_btn)
	elif fstatus == "incoming":
		var acc_btn := Button.new()
		acc_btn.text = _t("accept")
		acc_btn.pressed.connect(func() -> void: _respond_request_ui(pid, true))
		act_row.add_child(acc_btn)
		var rej_btn := Button.new()
		rej_btn.text = _t("reject")
		rej_btn.pressed.connect(func() -> void: _respond_request_ui(pid, false))
		act_row.add_child(rej_btn)
	elif fstatus == "outgoing":
		var tag := Label.new()
		tag.text = _t("pending_out")
		tag.add_theme_font_size_override("font_size", 12)
		tag.add_theme_color_override("font_color", DialogTheme.GOLD)
		act_row.add_child(tag)
	elif fstatus == "friend":
		var dm_btn := Button.new()
		var unread: int = int(Online.dm_unread.get(pid, 0))
		dm_btn.text = "%s (%d)" % [_t("friend_chat_btn"), unread] if unread > 0 else _t("friend_chat_btn")
		_style_accent_button(dm_btn, Color(0.16, 0.28, 0.52, 0.96), Color(0.22, 0.36, 0.65, 1.0), DialogTheme.GOLD)
		dm_btn.pressed.connect(func() -> void: _open_dm_modal(pid, pname, is_on, in_match))
		act_row.add_child(dm_btn)
		if is_on:
			var ch_btn := Button.new()
			ch_btn.text = "%s (%s)" % [_t("challenge"), _game_short(_selected_game)]
			if in_match:
				ch_btn.text = _t("in_match")
				ch_btn.disabled = true
			elif not accepts:
				ch_btn.disabled = true
				ch_btn.tooltip_text = _t("err_target_not_accepting")
			else:
				ch_btn.pressed.connect(func() -> void: _start_challenge(pid, pname))
			act_row.add_child(ch_btn)
		if _hub_tab == "friends":
			var rm_btn := Button.new()
			rm_btn.text = _t("remove_friend")
			rm_btn.pressed.connect(func() -> void: _remove_friend_ui(pid))
			act_row.add_child(rm_btn)
	if fstatus != "self" and fstatus != "friend" and is_on:
		var ch2 := Button.new()
		ch2.text = "%s (%s)" % [_t("challenge"), _game_short(_selected_game)]
		if in_match:
			ch2.text = _t("in_match")
			ch2.disabled = true
		elif not accepts:
			ch2.disabled = true
			ch2.tooltip_text = _t("err_target_not_accepting")
		else:
			ch2.pressed.connect(func() -> void: _start_challenge(pid, pname))
		act_row.add_child(ch2)

	return card


# --- Tab 3: Friends ---

func _build_friends_view() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	_hub_content.add_child(bar)

	_friends_search_input = LineEdit.new()
	_friends_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_friends_search_input.placeholder_text = _t("search_hint")
	_friends_search_input.text_submitted.connect(func(_s: String) -> void: _search_in_friends_tab())
	_style_input(_friends_search_input)
	bar.add_child(_friends_search_input)

	var s_btn := Button.new()
	s_btn.text = _t("search_btn")
	_style_accent_button(s_btn, Color(0.14, 0.34, 0.64, 0.98), Color(0.20, 0.44, 0.80, 1.0), DialogTheme.CYAN)
	s_btn.pressed.connect(_search_in_friends_tab)
	bar.add_child(s_btn)
	_hub_content.add_child(_empty_line("friends_empty"))

	var add_id_btn := Button.new()
	add_id_btn.text = _t("add_friend")
	_style_accent_button(add_id_btn, Color(0.12, 0.42, 0.26, 0.98), Color(0.16, 0.54, 0.34, 1.0), DialogTheme.GOLD)
	add_id_btn.pressed.connect(_add_friend_by_query_in_friends_tab)
	bar.add_child(add_id_btn)

	var ref_btn := Button.new()
	ref_btn.text = _t("refresh")
	ref_btn.pressed.connect(func() -> void:
		if is_instance_valid(_friends_search_results):
			for c in _friends_search_results.get_children():
				c.queue_free()
		_load_friends())
	bar.add_child(ref_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hub_content.add_child(scroll)

	var scroll_body := VBoxContainer.new()
	scroll_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_body.add_theme_constant_override("separation", 8)
	scroll.add_child(scroll_body)

	_friends_search_results = VBoxContainer.new()
	_friends_search_results.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_friends_search_results.add_theme_constant_override("separation", 6)
	scroll_body.add_child(_friends_search_results)

	_friends_list = VBoxContainer.new()
	_friends_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_friends_list.add_theme_constant_override("separation", 6)
	scroll_body.add_child(_friends_list)


func _search_in_friends_tab() -> void:
	if not is_instance_valid(_friends_search_input) or not is_instance_valid(_friends_search_results):
		return
	var q: String = _friends_search_input.text.strip_edges().trim_prefix("#")
	for c in _friends_search_results.get_children():
		c.queue_free()
	if q == "":
		_load_friends()
		return
	_set_hub_status(_t("connecting"))
	var res: Dictionary = await Online.fetch_players(q, false)
	if _hub_tab != "friends" or not is_instance_valid(_friends_search_results):
		return
	for c in _friends_search_results.get_children():
		c.queue_free()
	if not bool(res.get("ok", false)):
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_set_hub_status("")
	var list_val: Variant = res.get("players", [])
	var list: Array = list_val if list_val is Array else []
	var hdr := Label.new()
	hdr.text = "%s (%d):" % [_t("search_btn"), list.size()]
	hdr.add_theme_font_override("font", Assets.ui_font(700))
	hdr.add_theme_color_override("font_color", DialogTheme.CYAN)
	_friends_search_results.add_child(hdr)
	if list.is_empty():
		var emp := Label.new()
		emp.text = _t("no_players")
		emp.add_theme_font_size_override("font_size", 13)
		_friends_search_results.add_child(emp)
	else:
		for item_val: Variant in list:
			if item_val is Dictionary:
				_friends_search_results.add_child(_make_player_row(item_val as Dictionary))
	var sep := HSeparator.new()
	_friends_search_results.add_child(sep)


func _add_friend_by_query_in_friends_tab() -> void:
	if not is_instance_valid(_friends_search_input):
		return
	var q: String = _friends_search_input.text.strip_edges().trim_prefix("#")
	if q == "":
		_search_in_friends_tab()
		return
	_set_hub_status(_t("connecting"))
	var direct_res: Dictionary = await Online.send_friend_request(q)
	if bool(direct_res.get("ok", false)):
		var st: String = str(direct_res.get("status", ""))
		_set_hub_status(_t("now_friends") if st == "friend" else _t("req_sent"), Color(0.65, 0.95, 0.65))
		_load_friends()
		return
	# If q was a name instead of an exact ID, search players by name/ID and display results
	await _search_in_friends_tab()


func _load_friends() -> void:
	if _friends_list == null or not is_instance_valid(_friends_list):
		return
	_set_hub_status(_t("connecting"))
	var res: Dictionary = await Online.fetch_friends()
	if _hub_tab != "friends" or not is_instance_valid(_friends_list):
		return
	for c in _friends_list.get_children():
		c.queue_free()
	if not bool(res.get("ok", false)):
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_set_hub_status("")
	_refresh_hub_header()
	var inc_val: Variant = res.get("incoming", [])
	var fr_val: Variant = res.get("friends", [])
	var out_val: Variant = res.get("outgoing", [])
	var inc: Array = inc_val if inc_val is Array else []
	var fr: Array = fr_val if fr_val is Array else []
	var out_req: Array = out_val if out_val is Array else []

	if not inc.is_empty():
		var h1 := Label.new()
		h1.text = _t("incoming_title")
		h1.horizontal_alignment = _hub_status_alignment()
		h1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h1.add_theme_color_override("font_color", DialogTheme.GOLD)
		_friends_list.add_child(h1)
		for item: Variant in inc:
			if item is Dictionary:
				_friends_list.add_child(_make_player_row(item as Dictionary))

	var h2 := Label.new()
	h2.text = _t("friends_title")
	h2.horizontal_alignment = _hub_status_alignment()
	h2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h2.add_theme_color_override("font_color", DialogTheme.GOLD)
	_friends_list.add_child(h2)
	if fr.is_empty():
		var emp := Label.new()
		emp.text = _t("no_friends")
		emp.horizontal_alignment = _hub_status_alignment()
		emp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp.add_theme_font_size_override("font_size", 13)
		_friends_list.add_child(emp)
	else:
		for item: Variant in fr:
			if item is Dictionary:
				_friends_list.add_child(_make_player_row(item as Dictionary))

	if not out_req.is_empty():
		var h3 := Label.new()
		h3.text = _t("outgoing_title")
		h3.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
		_friends_list.add_child(h3)
		for item: Variant in out_req:
			if item is Dictionary:
				_friends_list.add_child(_make_player_row(item as Dictionary))


func _send_friend_request_ui(target_id: String) -> void:
	var res: Dictionary = await Online.send_friend_request(target_id)
	if bool(res.get("ok", false)):
		var st: String = str(res.get("status", ""))
		_set_hub_status(_t("now_friends") if st == "friend" else _t("req_sent"), Color(0.65, 0.95, 0.65))
		if _hub_tab == "players":
			_load_players()
		elif _hub_tab == "friends":
			if is_instance_valid(_friends_search_input) and _friends_search_input.text.strip_edges() != "":
				_search_in_friends_tab()
			_load_friends()
		elif _hub_tab == "profile":
			_open_profile_by_id(target_id)
	else:
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))


func _respond_request_ui(from_id: String, accept: bool) -> void:
	var res: Dictionary = await Online.respond_friend_request(from_id, accept)
	if bool(res.get("ok", false)):
		if accept:
			_set_hub_status(_t("now_friends"), Color(0.65, 0.95, 0.65))
		if _hub_tab == "friends":
			if is_instance_valid(_friends_search_input) and _friends_search_input.text.strip_edges() != "":
				_search_in_friends_tab()
			_load_friends()
		elif _hub_tab == "players":
			_load_players()
		elif _hub_tab == "profile":
			_open_profile_by_id(from_id)


func _remove_friend_ui(target_id: String) -> void:
	var res: Dictionary = await Online.remove_friend(target_id)
	if bool(res.get("ok", false)):
		if _hub_tab == "friends":
			if is_instance_valid(_friends_search_input) and _friends_search_input.text.strip_edges() != "":
				_search_in_friends_tab()
			_load_friends()
		elif _hub_tab == "profile":
			_open_profile_by_id(target_id)


# --- Tab 4: Profile & Full Card Collection Showcase ---

func _local_self_profile_snapshot() -> Dictionary:
	var col_out: Dictionary = {}
	var wins_total: int = 0
	var losses_total: int = 0
	var draws_total: int = 0
	var unique_cards: int = 0
	var total_cards: int = 0
	if is_instance_valid(SaveData) and SaveData.data is Dictionary:
		var raw_col: Variant = SaveData.data.get("collection", {})
		if raw_col is Dictionary:
			for k: Variant in (raw_col as Dictionary).keys():
				var id: int = int(k)
				var cnt: int = int((raw_col as Dictionary)[k])
				if id > 0 and cnt > 0:
					col_out[str(id)] = cnt
					unique_cards += 1
					total_cards += cnt
		# One shared slot, read once. The old keys "win"/"lose"/"draw" do not exist.
		var rec: Dictionary = SaveData.shared_record()
		wins_total = int(rec["wins"])
		losses_total = int(rec["losses"])
		draws_total = int(rec["draws"])
	return {
		"playerId": Online.player_id,
		"displayName": Online.display_name if Online.display_name != "" else "Duelist",
		"online": true,
		"friendStatus": "self",
		"collection": col_out,
		"stats": {
			"unique_cards": unique_cards,
			"total_cards": total_cards,
			"wins": wins_total,
			"losses": losses_total,
			"draws": draws_total
		}
	}


func _merge_self_profile_with_local(remote_prof: Dictionary) -> Dictionary:
	var local_snap: Dictionary = _local_self_profile_snapshot()
	var merged: Dictionary = remote_prof.duplicate(true)
	var r_st_val: Variant = merged.get("stats", {})
	var r_st: Dictionary = (r_st_val as Dictionary).duplicate() if r_st_val is Dictionary else {}
	var l_st: Dictionary = local_snap["stats"]
	r_st["wins"] = maxi(int(r_st.get("wins", 0)), int(l_st.get("wins", 0)))
	r_st["losses"] = maxi(int(r_st.get("losses", 0)), int(l_st.get("losses", 0)))
	r_st["draws"] = maxi(int(r_st.get("draws", 0)), int(l_st.get("draws", 0)))
	r_st["unique_cards"] = maxi(int(r_st.get("unique_cards", 0)), int(l_st.get("unique_cards", 0)))
	r_st["total_cards"] = maxi(int(r_st.get("total_cards", 0)), int(l_st.get("total_cards", 0)))
	merged["stats"] = r_st
	var r_col_val: Variant = merged.get("collection", {})
	var r_col: Dictionary = (r_col_val as Dictionary).duplicate() if r_col_val is Dictionary else {}
	var l_col: Dictionary = local_snap["collection"]
	for k: String in l_col.keys():
		r_col[k] = maxi(int(r_col.get(k, 0)), int(l_col[k]))
	merged["collection"] = r_col
	return merged


func _open_profile_by_id(target_id: String) -> void:
	var is_self_target: bool = target_id == "" or target_id == Online.player_id
	if is_self_target:
		_viewing_profile = _local_self_profile_snapshot()
		_profile_filter = "all"
		_profile_page = 0
		_switch_tab("profile")
		Online.sync_collection_now()
	_set_hub_status(_t("connecting"))
	var res: Dictionary = await Online.fetch_player_profile(target_id if target_id != "" else Online.player_id)
	if not bool(res.get("ok", false)):
		if is_self_target:
			_set_hub_status("")
			return
		var err_code: String = str(res.get("error", ""))
		_set_hub_status(_t("not_found_id") if err_code == "player_not_found" else _t("err_net"), Color(1.0, 0.52, 0.45))
		return
	var p_val: Variant = res.get("player", {})
	if not (p_val is Dictionary):
		return
	var fetched: Dictionary = p_val as Dictionary
	if is_self_target or str(fetched.get("playerId", "")) == Online.player_id:
		_viewing_profile = _merge_self_profile_with_local(fetched)
	else:
		_viewing_profile = fetched
		_profile_filter = "all"
		_profile_page = 0
	_set_hub_status("")
	if _hub_tab == "profile":
		_render_profile_contents()
	else:
		_switch_tab("profile")


func _build_profile_view() -> void:
	if _viewing_profile.is_empty() or str(_viewing_profile.get("playerId", Online.player_id)) == Online.player_id:
		_viewing_profile = _merge_self_profile_with_local(_viewing_profile)
	var page := _add_page_scroll()
	_profile_container = VBoxContainer.new()
	_profile_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_container.add_theme_constant_override("separation", 8)
	page.add_child(_profile_container)
	_render_profile_contents()


func _catalog_total_cards() -> int:
	if is_instance_valid(CardDB) and CardDB.cards.size() >= 1400:
		return CardDB.cards.size()
	return 1400


func _classify_collection(col: Dictionary) -> Dictionary:
	var counts: Dictionary = {
		"total_copies": 0, "unique": 0,
		"normal": 0, "effect": 0, "fusion": 0, "ritual": 0, "spell": 0, "trap": 0
	}
	for k: Variant in col.keys():
		var id: int = int(str(k))
		var copies: int = int(col[k])
		if id <= 0 or copies <= 0:
			continue
		counts["total_copies"] = int(counts["total_copies"]) + copies
		counts["unique"] = int(counts["unique"]) + 1
		var card: Dictionary = CardDB.by_id(id)
		if card.is_empty():
			continue
		match CardDB.group_of(card):
			CardDB.Group.NORMAL: counts["normal"] = int(counts["normal"]) + 1
			CardDB.Group.EFFECT: counts["effect"] = int(counts["effect"]) + 1
			CardDB.Group.FUSION: counts["fusion"] = int(counts["fusion"]) + 1
			CardDB.Group.RITUAL: counts["ritual"] = int(counts["ritual"]) + 1
			CardDB.Group.SPELL: counts["spell"] = int(counts["spell"]) + 1
			CardDB.Group.TRAP: counts["trap"] = int(counts["trap"]) + 1
	return counts


## The deck as a list of entries, one per card in it: a forty-card deck holding three copies of a card
## is forty entries, not thirty-eight. The list, the type counts and anything that hands the deck to
## another player all work from this, so a duplicate stays a duplicate the whole way through.
func _profile_deck_entries() -> Array[int]:
	if not is_instance_valid(SaveData) or not (SaveData.data is Dictionary):
		return []
	return _entries_from_deck(SaveData.online_deck())


## A deck as entries, one per card, from the same three-zone shape the editor and the relay use.
func _entries_from_deck(deck: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for zone: String in ["main", "fusion"]:
		var list: Variant = deck.get(zone, [])
		if not (list is Array):
			continue
		for id: Variant in (list as Array):
			var cid: int = int(id)
			# Id 0 es una carta (Blue-Eyes): con `cid > 0` el dike online se quedaba sin ella.
			if cid >= 0:
				out.append(cid)
	out.sort()
	return out


## Type counts over the deck's entries, so the six numbers on the screen add up to the deck size the
## player can count for himself. Counting distinct cards here is what makes them add up to something
## else, which is how a duplicate goes missing on the way to the screen.
func _deck_breakdown(entries: Array[int]) -> Dictionary:
	var counts: Dictionary = {
		"total": entries.size(),
		"normal": 0, "effect": 0, "fusion": 0, "ritual": 0, "spell": 0, "trap": 0
	}
	for cid: int in entries:
		var card: Dictionary = CardDB.by_id(cid)
		if card.is_empty():
			continue
		match CardDB.group_of(card):
			CardDB.Group.NORMAL: counts["normal"] = int(counts["normal"]) + 1
			CardDB.Group.EFFECT: counts["effect"] = int(counts["effect"]) + 1
			CardDB.Group.FUSION: counts["fusion"] = int(counts["fusion"]) + 1
			CardDB.Group.RITUAL: counts["ritual"] = int(counts["ritual"]) + 1
			CardDB.Group.SPELL: counts["spell"] = int(counts["spell"]) + 1
			CardDB.Group.TRAP: counts["trap"] = int(counts["trap"]) + 1
	return counts


## The same type filter as the collection's, over a list that keeps its duplicates.
func _filter_entries(entries: Array[int], flt: String) -> Array[int]:
	if flt == "all":
		return entries
	var out: Array[int] = []
	for cid: int in entries:
		var card: Dictionary = CardDB.by_id(cid)
		if card.is_empty():
			continue
		var grp: int = CardDB.group_of(card)
		if flt == "normal" and grp != CardDB.Group.NORMAL: continue
		if flt == "effect" and grp != CardDB.Group.EFFECT: continue
		if flt == "fusion" and grp != CardDB.Group.FUSION: continue
		if flt == "ritual" and grp != CardDB.Group.RITUAL: continue
		if flt == "spell" and grp != CardDB.Group.SPELL: continue
		if flt == "trap" and grp != CardDB.Group.TRAP: continue
		out.append(cid)
	return out


func _filter_card_ids(col: Dictionary, flt: String) -> Array[int]:
	var ids: Array[int] = []
	for k: Variant in col.keys():
		var id: int = int(str(k))
		if id <= 0 or int(col[k]) <= 0:
			continue
		if flt != "all":
			var card: Dictionary = CardDB.by_id(id)
			if card.is_empty():
				continue
			var grp: int = CardDB.group_of(card)
			if flt == "normal" and grp != CardDB.Group.NORMAL: continue
			if flt == "effect" and grp != CardDB.Group.EFFECT: continue
			if flt == "fusion" and grp != CardDB.Group.FUSION: continue
			if flt == "ritual" and grp != CardDB.Group.RITUAL: continue
			if flt == "spell" and grp != CardDB.Group.SPELL: continue
			if flt == "trap" and grp != CardDB.Group.TRAP: continue
		ids.append(id)
	ids.sort()
	return ids


## The cards the profile lists. For the owner it is the online deck, the cards he actually plays, not
## his collection: the collection keeps its own screen and its own query. For anyone else it is what the
## relay sends, which is their collection until a peer's deck has a source of its own.
func _profile_cards(p: Dictionary, is_self: bool) -> Dictionary:
	if not is_self:
		var v: Variant = p.get("collection", {})
		return v if v is Dictionary else {}
	var out: Dictionary = {}
	if not is_instance_valid(SaveData) or not (SaveData.data is Dictionary):
		return out
	var d: Dictionary = SaveData.online_deck()
	for zone: String in ["main", "fusion"]:
		var list: Variant = d.get(zone, [])
		if not (list is Array):
			continue
		for id: Variant in (list as Array):
			var cid: int = int(id)
			# Id 0 es una carta (Blue-Eyes): con `cid > 0` el dike online se quedaba sin ella.
			if cid >= 0:
				out[cid] = int(out.get(cid, 0)) + 1
	return out


func _render_profile_contents() -> void:
	if _profile_container == null or not is_instance_valid(_profile_container):
		return
	for c in _profile_container.get_children():
		c.queue_free()
	var p: Dictionary = _viewing_profile
	var pid: String = str(p.get("playerId", Online.player_id))
	var pname: String = str(p.get("displayName", Online.display_name))
	var is_self: bool = pid == Online.player_id
	var is_on: bool = bool(p.get("online", is_self))
	var in_match: bool = is_on and not is_self and bool(p.get("inMatch", false))
	# Same field the players-list lamp reads: online but answered no means he is not challengeable.
	var accepts: bool = bool(p.get("acceptsChallenges", is_on))
	var fstatus: String = str(p.get("friendStatus", "self" if is_self else "none"))
	var st_val: Variant = p.get("stats", {})
	var st: Dictionary = st_val if st_val is Dictionary else {}
	var col: Dictionary = _profile_cards(p, is_self)
	var deck_entries: Array[int] = []
	if is_self:
		deck_entries = _profile_deck_entries()
	var peer_deck_val: Variant = p.get("deck", {})
	var peer_deck: Dictionary = peer_deck_val if peer_deck_val is Dictionary else {}
	var peer_entries: Array[int] = []
	if not is_self:
		peer_entries = _entries_from_deck(peer_deck)
	var shown_entries: Array[int] = peer_entries
	if is_self:
		shown_entries = deck_entries
	var deck_counts: Dictionary = _deck_breakdown(shown_entries)
	# The counters are the player's record over every match the save holds, and the list below is a
	# window onto it: the last five, and it says so in its own header. Counting only the five would
	# print the record of the last five as if it were the record.
	var log_rows: Array = Online.match_log() if (is_self and is_instance_valid(Online)) else []
	if is_self and not log_rows.is_empty():
		var lw := 0
		var ll := 0
		var ld := 0
		for r_val: Variant in log_rows:
			if r_val is Dictionary:
				match int((r_val as Dictionary).get("result", 0)):
					1: lw += 1
					2: ll += 1
					_: ld += 1
		st = {"wins": lw, "losses": ll, "draws": ld}
		p = p.duplicate()
		p["stats"] = st
	# Una coleccion cerrada no llega: el relevo no manda la lista. Decirlo es mejor que dibujar una
	# galeria de ceros, que se lee como "este jugador no tiene cartas".
	# A peer with a deck is not a peer with a closed collection: the deck is what the relay sends him,
	# so the "nothing to show" line belongs only to the profile that has neither.
	var col_hidden: bool = not is_self and not p.has("collection") and peer_entries.is_empty()
	var breakdown: Dictionary = _classify_collection(col)

	var hdr_box := PanelContainer.new()
	hdr_box.add_theme_stylebox_override("panel", _make_box(DialogTheme.SURFACE, Color(DialogTheme.CYAN, 0.45), 10, 1, 10))
	_profile_container.add_child(hdr_box)
	_record_section(_profile_container, p, is_self)
	var hdr_v := VBoxContainer.new()
	hdr_v.add_theme_constant_override("separation", 6)
	hdr_box.add_child(hdr_v)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 6)
	hdr_v.add_child(top_r)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.text = "%s %s  ·  ID: %s  ·  %s: %d  ·  %s: %d" % [
		"●" if is_on else "○", pname, _id_text(pid),
		_t("wins_lbl"), int(st.get("wins", 0)),
		_t("losses_lbl"), int(st.get("losses", 0))
	]
	if in_match:
		title_lbl.text += "  ·  " + _t("in_match")
	title_lbl.add_theme_font_override("font", Assets.ui_font(700))
	title_lbl.add_theme_font_size_override("font_size", 15)
	top_r.add_child(title_lbl)

	var cp_btn := Button.new()
	cp_btn.text = _t("copy_id")
	cp_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(pid)
		_set_hub_status(_t("copied_id") % pid, Color(0.65, 0.95, 0.65)))
	top_r.add_child(cp_btn)

	if is_self:
		var sync_btn := Button.new()
		sync_btn.text = _t("sync_now")
		sync_btn.pressed.connect(func() -> void:
			_set_hub_status(_t("connecting"))
			var r: Dictionary = await Online.sync_collection_now()
			if bool(r.get("ok", false)):
				_set_hub_status(_t("synced_ok"), Color(0.65, 0.95, 0.65))
				_open_profile_by_id(Online.player_id))
		top_r.add_child(sync_btn)

		var out_btn := Button.new()
		out_btn.text = _t("logout_btn")
		out_btn.pressed.connect(func() -> void:
			Online.logout()
			open_login(""))
		top_r.add_child(out_btn)
	else:
		if fstatus == "none":
			var af := Button.new()
			af.text = _t("add_friend")
			af.pressed.connect(func() -> void: _send_friend_request_ui(pid))
			top_r.add_child(af)
		elif fstatus == "incoming":
			var ac := Button.new()
			ac.text = _t("accept")
			ac.pressed.connect(func() -> void: _respond_request_ui(pid, true))
			top_r.add_child(ac)
		elif fstatus == "friend":
			var dm_pbtn := Button.new()
			dm_pbtn.text = _t("friend_chat_btn")
			dm_pbtn.pressed.connect(func() -> void: _open_dm_modal(pid, pname, is_on, in_match))
			top_r.add_child(dm_pbtn)
			var rm := Button.new()
			rm.text = _t("remove_friend")
			rm.pressed.connect(func() -> void: _remove_friend_ui(pid))
			top_r.add_child(rm)
		if is_on:
			var ch := Button.new()
			ch.text = "%s (%s)" % [_t("challenge"), _game_short(_selected_game)]
			if in_match:
				ch.text = _t("in_match")
				ch.disabled = true
			elif not accepts:
				# He answered no, so there is nothing to press: the relay would refuse the challenge
				# anyway, and a button that only fails is a worse answer than one that is not offered.
				ch.disabled = true
				ch.tooltip_text = _t("err_target_not_accepting")
			else:
				ch.pressed.connect(func() -> void: _start_challenge(pid, pname))
			top_r.add_child(ch)

	var sum_lbl := Label.new()
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The owner's list is his deck, counted as entries: the deck size and the six type counts are the
	# same population, so the six add up to the size. A collection is counted in unique cards and
	# copies, and keeps the catalogue total, which a deck has no place for.
	var head_txt: String = ""
	var type_src: Dictionary = breakdown
	if is_self or not peer_entries.is_empty():
		type_src = deck_counts
		head_txt = "%s: %d" % [_t("online_deck_title"), int(deck_counts["total"])]
	else:
		head_txt = "%s: %d من %d  |  %s: %d" % [
			_t("unique_cards"), int(breakdown["unique"]), _catalog_total_cards(),
			_t("total_copies"), int(breakdown["total_copies"])]
	sum_lbl.text = head_txt + "  |  %s: %d  ·  %s: %d  ·  %s: %d  ·  %s: %d  ·  %s: %d  ·  %s: %d" % [
		_t("f_normal"), int(type_src["normal"]),
		_t("f_effect"), int(type_src["effect"]),
		_t("f_fusion"), int(type_src["fusion"]),
		_t("f_ritual"), int(type_src["ritual"]),
		_t("f_spell"), int(type_src["spell"]),
		_t("f_trap"), int(type_src["trap"])
	]
	if col_hidden:
		# A peer's card area says which of the two it is: he closed it, or he has no online deck yet.
		sum_lbl.text = _t("copy_denied") if not bool(p.get("allowCopy", false)) else _t("peer_deck_none")
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.add_theme_font_size_override("font_size", 12)
	sum_lbl.add_theme_color_override("font_color", Color(0.95, 0.87, 0.65))
	hdr_v.add_child(sum_lbl)

	# Copying belongs to the deck, so the button sits with the deck and its count, not down in the
	# record. No deck means no button: a button that refuses because there is nothing there is the same
	# lie in a smaller font. With the switch off there is nothing to offer either.
	if not is_self and bool(p.get("allowCopy", false)) and not peer_entries.is_empty():
		var copy_row := HBoxContainer.new()
		copy_row.add_theme_constant_override("separation", 8)
		hdr_v.add_child(copy_row)
		var cb := Button.new()
		cb.text = _t("copy_collection")
		cb.custom_minimum_size = Vector2(0, 40)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.add_theme_font_size_override("font_size", 14)
		cb.pressed.connect(func() -> void: _copy_peer_deck(pname, peer_deck))
		copy_row.add_child(cb)

	if is_self:
		var rn_row := HBoxContainer.new()
		rn_row.add_theme_constant_override("separation", 6)
		hdr_v.add_child(rn_row)
		var rn_edit := LineEdit.new()
		rn_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		PlayerName.enforce_live(rn_edit)
		rn_edit.text = pname
		_style_input(rn_edit)
		rn_row.add_child(rn_edit)
		var rn_btn := Button.new()
		rn_btn.text = _t("rename_btn")
		rn_btn.pressed.connect(func() -> void:
			var nv: String = PlayerName.cap(rn_edit.text)
			if nv.length() < 2:
				return
			var rr: Dictionary = await Online.update_display_name(nv)
			if bool(rr.get("ok", false)):
				_open_profile_by_id(Online.player_id))
		rn_row.add_child(rn_btn)

	var flt_row := HBoxContainer.new()
	flt_row.add_theme_constant_override("separation", 5)
	_profile_container.add_child(flt_row)
	var filters: Array[Array] = [
		["all", _t("f_all")], ["normal", _t("f_normal")], ["effect", _t("f_effect")],
		["fusion", _t("f_fusion")], ["ritual", _t("f_ritual")], ["spell", _t("f_spell")], ["trap", _t("f_trap")]
	]
	for pair: Array in filters:
		var fkey: String = str(pair[0])
		var b := Button.new()
		b.text = str(pair[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = _profile_filter == fkey
		b.pressed.connect(func() -> void:
			_profile_filter = fkey
			_profile_page = 0
			_render_profile_contents())
		flt_row.add_child(b)

	if is_self or not peer_entries.is_empty():
		_profile_card_ids = _filter_entries(shown_entries, _profile_filter)
	else:
		_profile_card_ids = _filter_card_ids(col, _profile_filter)
	var total_pages: int = maxi(1, int(ceil(float(_profile_card_ids.size()) / float(CARDS_PER_PAGE))))
	_profile_page = clampi(_profile_page, 0, total_pages - 1)
	var start_idx: int = _profile_page * CARDS_PER_PAGE
	var end_idx: int = mini(start_idx + CARDS_PER_PAGE, _profile_card_ids.size())

	if _profile_card_ids.is_empty():
		var emp := Label.new()
		emp.text = _t("no_cards_yet")
		emp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_profile_container.add_child(emp)
	else:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_profile_container.add_child(grid)
		for i in range(start_idx, end_idx):
			var cid: int = _profile_card_ids[i]
			var is_deck_list: bool = is_self or not peer_entries.is_empty()
			var copies: int = 1 if is_deck_list else int(col.get(str(cid), 1))
			grid.add_child(_make_card_tile(cid, copies, not is_deck_list))

	if total_pages > 1:
		var pager := HBoxContainer.new()
		pager.alignment = BoxContainer.ALIGNMENT_CENTER
		pager.add_theme_constant_override("separation", 12)
		_profile_container.add_child(pager)
		var prev := Button.new()
		prev.text = _t("prev_page")
		prev.disabled = _profile_page <= 0
		prev.pressed.connect(func() -> void:
			_profile_page -= 1
			_render_profile_contents())
		pager.add_child(prev)
		var pg_lbl := Label.new()
		pg_lbl.text = "%d / %d" % [_profile_page + 1, total_pages]
		pager.add_child(pg_lbl)
		var nxt := Button.new()
		nxt.text = _t("next_page")
		nxt.disabled = _profile_page + 1 >= total_pages
		nxt.pressed.connect(func() -> void:
			_profile_page += 1
			_render_profile_contents())
		pager.add_child(nxt)


func _make_card_tile(card_id: int, copies: int, show_copies := true) -> Control:
	var card: Dictionary = CardDB.by_id(card_id)
	var cname: String = CardDB.name_of(card_id)
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border_col: Color = Color(DialogTheme.GOLD, 0.35)
	if not card.is_empty():
		match CardDB.group_of(card):
			CardDB.Group.SPELL: border_col = Color(0.25, 0.80, 0.55, 0.65)
			CardDB.Group.TRAP: border_col = Color(0.85, 0.35, 0.65, 0.65)
			CardDB.Group.FUSION: border_col = Color(0.65, 0.42, 0.92, 0.70)
			CardDB.Group.RITUAL: border_col = Color(0.35, 0.65, 0.95, 0.70)
			CardDB.Group.EFFECT: border_col = Color(0.92, 0.55, 0.25, 0.65)
	tile.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.068, 0.145, 0.95), border_col, 7, 1, 6))

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	tile.add_child(h)

	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(36, 50)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if is_instance_valid(CardDB):
		thumb.texture = CardDB.card_texture(card_id, true)
	h.add_child(thumb)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)

	var nl := Label.new()
	nl.text = cname
	nl.clip_text = true
	nl.add_theme_font_override("font", Assets.ui_font(700))
	nl.add_theme_font_size_override("font_size", 12)
	v.add_child(nl)

	var sub_txt := "×%d" % copies
	# A deck is listed one entry per card, so the count would be a column of "×1": it is left off.
	if not card.is_empty():
		var cat: String = str(card.get("category", "monster"))
		if cat == "monster":
			var atk: int = int(card.get("atk", 0))
			var def_v: int = int(card.get("def", 0))
			var tname: String = CardDB.type_name(int(card.get("type_id", 0)))
			sub_txt = "%s · %d/%d · ×%d" % [tname, atk, def_v, copies]
		elif cat == "spell":
			sub_txt = "%s · ×%d" % [_t("f_spell"), copies]
		else:
			sub_txt = "%s · ×%d" % [_t("f_trap"), copies]
	var sl := Label.new()
	if not show_copies:
		sub_txt = sub_txt.replace(" · ×%d" % copies, "")
		if sub_txt == "×%d" % copies:
			sub_txt = ""
	sl.text = sub_txt
	sl.clip_text = true
	sl.add_theme_font_size_override("font_size", 11)
	sl.add_theme_color_override("font_color", Color(0.86, 0.80, 0.66))
	v.add_child(sl)

	return tile


# --- Matchmaking Handlers ---

func _start_matchmaking() -> void:
	if not Paths.has_game(_selected_game):
		_set_hub_status(_t("need_game") % _game_name(_selected_game), Color(1.0, 0.52, 0.45))
		return
	# Joey online: random matchmaking asks for the password first. Wrong/empty/cancel: not queued.
	OnlineRoomGate.ask(self, _selected_game, func(ok: bool, message: String) -> void:
		if ok:
			_do_start_matchmaking()
		else:
			_set_hub_status(message, Color(1.0, 0.52, 0.45)))


func _do_start_matchmaking() -> void:
	_stop_active_room_wait()
	if not Online.start_matchmaking(_selected_game, Online.effective_pool()):
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_matchmaking = true
	_matchmaking_elapsed = 0.0
	_matchmaking_game = _selected_game
	if is_instance_valid(_matchmaking_timer_lbl):
		_matchmaking_timer_lbl.text = "00:00"
	if is_instance_valid(_matchmaking_btn):
		_matchmaking_btn.disabled = true
	if is_instance_valid(_matchmaking_cancel_btn):
		_matchmaking_cancel_btn.show()
	if is_instance_valid(_matchmaking_status):
		_matchmaking_status.text = _t("connecting")
	_set_hub_status(_t("connecting"))


func _cancel_matchmaking() -> void:
	_matchmaking = false
	_matchmaking_elapsed = 0.0
	Online.cancel_matchmaking()
	if is_instance_valid(_matchmaking_timer_lbl):
		_matchmaking_timer_lbl.text = "00:00"
		_matchmaking_timer_lbl.show()
	if is_instance_valid(_matchmaking_btn):
		_matchmaking_btn.disabled = false
	if is_instance_valid(_matchmaking_cancel_btn):
		_matchmaking_cancel_btn.hide()
	if is_instance_valid(_matchmaking_status):
		_matchmaking_status.text = ""
	_set_hub_status("")


func _on_matchmaking_queued(game_id: String, queue_size: int) -> void:
	if not _matchmaking or game_id != _matchmaking_game:
		return
	var msg: String = "%s · %s" % [_t("mm_searching") % [_game_short(game_id), queue_size], Online.pool_label(Online.effective_pool())]
	if is_instance_valid(_matchmaking_status):
		_matchmaking_status.text = msg
	_set_hub_status(msg)


func _on_matchmaking_found(game_id: String, room_code: String, is_host: bool, opp_id: String, opp_name: String) -> void:
	_matchmaking = false
	_matchmaking_elapsed = 0.0
	if is_instance_valid(_matchmaking_timer_lbl):
		_matchmaking_timer_lbl.text = "00:00"
	if is_instance_valid(_matchmaking_btn):
		_matchmaking_btn.disabled = false
	if is_instance_valid(_matchmaking_cancel_btn):
		_matchmaking_cancel_btn.hide()
	var mg: String = game_id if game_id in ONLINE_GAMES else _selected_game
	# El aviso sonoro va aqui, en el momento en que el relay dice que hay rival, y antes de pedir
	# la sala: suena desde el autoload de audio, asi que no depende de que panel este encima ni de
	# que este panel siga en pantalla. Es el momento en que el jugador puede dejar el movil.
	Audio.play_match_found(mg)
	var found_msg: String = _t("mm_found") % [opp_name, opp_id]
	if is_instance_valid(_matchmaking_status):
		_matchmaking_status.text = found_msg
	_set_hub_status(found_msg, Color(0.65, 0.95, 0.65))
	if Online.join_matchmaking_room(room_code, is_host, mg, Online.effective_pool()) != OK:
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_duel_joining = true
	_joining_game = mg


func _on_matchmaking_left() -> void:
	if not _matchmaking:
		return
	_matchmaking = false
	_matchmaking_elapsed = 0.0
	if is_instance_valid(_matchmaking_timer_lbl):
		_matchmaking_timer_lbl.text = "00:00"
	if is_instance_valid(_matchmaking_btn):
		_matchmaking_btn.disabled = false
	if is_instance_valid(_matchmaking_cancel_btn):
		_matchmaking_cancel_btn.hide()
	if is_instance_valid(_matchmaking_status):
		_matchmaking_status.text = ""


func _on_matchmaking_error_received(code: String) -> void:
	_cancel_matchmaking()
	if code == "unlocked_account_sandbox_only":
		_refresh_hub_header()
		_refresh_pool_selector_ui()
		_set_hub_status(_t("err_sandbox_only"), Color(1.0, 0.62, 0.40))
	elif code == "account_required":
		_set_hub_status(_t("err_account_required"), Color(1.0, 0.62, 0.40))
	elif code == "account_banned":
		_set_hub_status(_ban_text(), Color(1.0, 0.45, 0.40))
	else:
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))


## Texto de cuenta suspendida con el numero de caso que mando el relay (si lo hay).
func _ban_text() -> String:
	var text: String = _t("err_account_banned")
	if Online.last_gate_case != "":
		text += "\n[%s]" % Online.last_gate_case
	return text


# --- Tab 5: Global World Chat & Private Friend DM Modal ---

func _build_chat_into(body: VBoxContainer) -> void:
	_global_chat_list = VBoxContainer.new()
	_global_chat_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_global_chat_list.add_theme_constant_override("separation", 6)
	body.add_child(_global_chat_list)

	# Keep the composer available while the activity and messages scroll together.
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	_hub_content.add_child(bar)

	_global_chat_input = LineEdit.new()
	_global_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_global_chat_input.max_length = 400
	_global_chat_input.placeholder_text = _t("chat_hint")
	_global_chat_input.text_submitted.connect(func(_s: String) -> void: _on_send_global_chat())
	_style_input(_global_chat_input)
	bar.add_child(_global_chat_input)

	_global_chat_send_btn = Button.new()
	_global_chat_send_btn.text = _t("chat_send")
	_global_chat_send_btn.custom_minimum_size = Vector2(108, 38)
	_style_accent_button(_global_chat_send_btn, Color(0.14, 0.38, 0.68, 0.98), Color(0.20, 0.48, 0.82, 1.0), DialogTheme.GOLD)
	_global_chat_send_btn.pressed.connect(_on_send_global_chat)
	bar.add_child(_global_chat_send_btn)


func _load_global_chat() -> void:
	if _global_chat_list == null or not is_instance_valid(_global_chat_list):
		return
	_set_hub_status(_t("connecting"))
	var res: Dictionary = await Online.fetch_global_chat()
	if _hub_tab != "chat" or not is_instance_valid(_global_chat_list):
		return
	for c in _global_chat_list.get_children():
		c.queue_free()
	if not bool(res.get("ok", false)):
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_set_hub_status("")
	_global_chat_messages.clear()
	var msgs_val: Variant = res.get("messages", [])
	var msgs: Array = msgs_val if msgs_val is Array else []
	if msgs.is_empty():
		var emp := Label.new()
		emp.text = _t("chat_empty")
		emp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		emp.add_theme_color_override("font_color", Color(0.75, 0.70, 0.62))
		_global_chat_list.add_child(emp)
		return
	for m_val: Variant in msgs:
		if m_val is Dictionary:
			var msg: Dictionary = m_val as Dictionary
			_global_chat_messages.append(msg)
			_global_chat_list.add_child(_make_chat_bubble(msg, true))
	_scroll_to_bottom.call_deferred(_global_chat_scroll)


func _scroll_to_bottom(scroll: ScrollContainer) -> void:
	if not is_instance_valid(scroll):
		return
	await get_tree().process_frame
	if not is_instance_valid(scroll):
		return
	var vbar: VScrollBar = scroll.get_v_scroll_bar()
	if vbar != null:
		scroll.scroll_vertical = int(vbar.max_value)


func _format_chat_time(ts_val: Variant) -> String:
	if ts_val is int or ts_val is float:
		var unix_sec: int = int(float(ts_val) / 1000.0)
		if unix_sec > 0:
			var d: Dictionary = Time.get_datetime_dict_from_unix_time(unix_sec)
			return "%02d:%02d" % [int(d.get("hour", 0)), int(d.get("minute", 0))]
	var iso_ts: String = str(ts_val)
	if iso_ts.is_valid_int():
		var unix_sec2: int = int(int(iso_ts) / 1000)
		if unix_sec2 > 0:
			var d2: Dictionary = Time.get_datetime_dict_from_unix_time(unix_sec2)
			return "%02d:%02d" % [int(d2.get("hour", 0)), int(d2.get("minute", 0))]
	var t_idx: int = iso_ts.find("T")
	if t_idx >= 0 and iso_ts.length() >= t_idx + 6:
		return iso_ts.substr(t_idx + 1, 5)
	return ""


## `surface` is what the report says it is reporting: the global chat, a DM, or (from the duel panel)
## the duel chat. It decides nothing here except which stored row the relay can check the copy against.
func _make_chat_bubble(msg: Dictionary, clickable_profile: bool, surface := "global") -> Control:
	var from_id: String = str(msg.get("fromId", msg.get("senderId", "")))
	var from_name: String = str(msg.get("senderName", msg.get("fromName", "Duelist")))
	var body: String = str(msg.get("body", ""))
	var ts_txt: String = _format_chat_time(msg.get("createdAt", 0))
	var is_self: bool = from_id == Online.player_id

	var card := PanelContainer.new()
	var bg_col: Color = Color(0.08, 0.16, 0.24, 0.95) if is_self else Color(0.06, 0.075, 0.155, 0.95)
	var bdr_col: Color = Color(DialogTheme.GOLD, 0.55) if is_self else Color(DialogTheme.CYAN, 0.4)
	card.add_theme_stylebox_override("panel", _make_box(bg_col, bdr_col, 8, 1, 8))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	v.add_child(top)

	if clickable_profile and not is_self and from_id != "":
		var who_btn := Button.new()
		who_btn.flat = true
		who_btn.text = "%s (#%s)" % [from_name, from_id]
		who_btn.add_theme_font_override("font", Assets.ui_font(700))
		who_btn.add_theme_font_size_override("font_size", 12)
		who_btn.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
		who_btn.pressed.connect(func() -> void: _open_profile_by_id(from_id))
		top.add_child(who_btn)
	else:
		var who_lbl := Label.new()
		who_lbl.text = "%s (#%s)" % [from_name, from_id]
		who_lbl.add_theme_font_override("font", Assets.ui_font(700))
		who_lbl.add_theme_font_size_override("font_size", 12)
		who_lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.68) if is_self else DialogTheme.GOLD_LIGHT)
		top.add_child(who_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	if ts_txt != "":
		var tl := Label.new()
		tl.text = ts_txt
		tl.add_theme_font_size_override("font_size", 11)
		tl.add_theme_color_override("font_color", Color(0.68, 0.65, 0.58))
		top.add_child(tl)

	# The report control sits at the end of every message that is not mine, so every message he can
	# read he can report. It is the owner's red triangle, not a word: it has to fit beside a timestamp
	# on a phone.
	if not is_self and from_id != "":
		# The owner's own art, not a glyph. The source is 272x242, so the box is set and the texture is
		# fitted inside it with its aspect kept (STRETCH_KEEP_ASPECT_CENTERED) instead of stretched to
		# fill it: ignore_texture_size keeps the 272 px source from setting the row's height, and the
		# minimum size is the row's 18x16.
		var report_btn := TextureButton.new()
		report_btn.focus_mode = Control.FOCUS_NONE
		report_btn.texture_normal = REPORT_ICON
		report_btn.ignore_texture_size = true
		report_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		report_btn.custom_minimum_size = Vector2(18, 16)
		report_btn.tooltip_text = _report_t("tip")
		var msg_id: int = int(msg.get("id", 0))
		report_btn.pressed.connect(func() -> void: _confirm_report(surface, from_id, from_name, msg_id, body))
		top.add_child(report_btn)

	var bl := Label.new()
	bl.text = body
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_font_size_override("font_size", 13)
	bl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
	v.add_child(bl)
	return card


func _on_send_global_chat() -> void:
	if not is_instance_valid(_global_chat_input):
		return
	var text: String = _global_chat_input.text.strip_edges()
	if text == "":
		return
	if not Online.send_global_chat(text):
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_global_chat_input.text = ""


func _on_global_chat_received(msg: Dictionary) -> void:
	_global_chat_messages.append(msg)
	if _global_chat_messages.size() > 100:
		_global_chat_messages.remove_at(0)
	if _mode == "hub" and _hub_tab == "chat" and is_instance_valid(_global_chat_list):
		if _global_chat_messages.size() == 1:
			for c in _global_chat_list.get_children():
				if c is Label:
					c.queue_free()
		_global_chat_list.add_child(_make_chat_bubble(msg, true))
		_scroll_to_bottom.call_deferred(_global_chat_scroll)


## One report per tap, with the words on screen first: a mis-tap in a busy chat must not file a report
## against a friend. The copy of the message goes with it, because the relay trims chat rows and the
## panel has to be able to show what was said long after.
func _confirm_report(surface: String, reported_id: String, reported_name: String, message_id: int, body: String) -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = _report_t("title")
	dlg.dialog_text = _report_t("confirm") % reported_name
	dlg.ok_button_text = _report_t("send")
	dlg.cancel_button_text = _report_t("cancel")
	dlg.theme = DialogTheme.theme()
	add_child(dlg)
	dlg.confirmed.connect(func() -> void:
		if not Online.send_report(surface, reported_id, message_id, body):
			_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45)))
	dlg.confirmed.connect(func() -> void: dlg.queue_free())
	dlg.canceled.connect(func() -> void: dlg.queue_free())
	dlg.close_requested.connect(func() -> void: dlg.queue_free())
	dlg.popup_centered(Vector2i(380, 170))


## The relay's answer. "Sent" is not "believed": a global or DM report comes back verified only when
## the stored row matched, and a duel report never can, so the player is told which it was.
func _on_report_sent(ok: bool, code: String, verified: bool) -> void:
	if not ok:
		_set_hub_status(_report_t("failed") if code != "network_error" else _t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_set_hub_status(_report_t("ok_verified") if verified else _report_t("ok_unverified"), Color(0.62, 0.96, 0.68))


## A ban that lands while he is connected, or that the session reported at launch.
func _on_ban_changed(_info: Dictionary) -> void:
	_set_hub_status(_moderation_ban_text(), Color(1.0, 0.52, 0.45))


## The report words. Kept here rather than in _t(): three strings that belong to one control, and the
## owner's Arabic is his to change without touching the rest of the table.
func _report_t(key: String) -> String:
	var ar: bool = is_instance_valid(Assets) and Assets.lang == "a"
	var es: bool = is_instance_valid(Assets) and Assets.lang == "s"
	match key:
		"tip": return "إبلاغ" if ar else ("Reportar" if es else "Report")
		"title": return "إبلاغ عن رسالة" if ar else ("Reportar mensaje" if es else "Report a message")
		"confirm": return "تبعت بلاغ عن %s؟" if ar else ("¿Enviar un reporte sobre %s?" if es else "Send a report about %s?")
		"send": return "إبلاغ" if ar else ("Reportar" if es else "Report")
		"cancel": return "إلغاء" if ar else ("Cancelar" if es else "Cancel")
		"failed": return "البلاغ مابعتش" if ar else ("No se envió el reporte" if es else "The report was not sent")
		"ok_verified": return "تم إرسال البلاغ — الرسالة موثّقة" if ar else ("Reporte enviado — mensaje verificado" if es else "Report sent - message verified")
		"ok_unverified": return "تم إرسال البلاغ — الإدارة هتراجعه" if ar else ("Reporte enviado — la administración lo revisará" if es else "Report sent - the admin will review it")
	return key


func _build_dm_panel() -> void:
	_dm_panel.theme = DialogTheme.theme()
	_dm_panel.add_theme_stylebox_override("panel", _make_box(DialogTheme.BACKGROUND, DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.5), 12, 2, 14))
	_dm_panel.custom_minimum_size = Vector2(500, 420)
	_dm_panel.hide()
	add_child(_dm_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_dm_panel.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)

	_dm_title_lbl = Label.new()
	_dm_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dm_title_lbl.clip_text = true
	_dm_title_lbl.add_theme_font_override("font", Assets.ui_font(700))
	_dm_title_lbl.add_theme_font_size_override("font_size", 15)
	_dm_title_lbl.add_theme_color_override("font_color", DialogTheme.GOLD)
	top.add_child(_dm_title_lbl)

	_dm_challenge_btn = Button.new()
	_dm_challenge_btn.text = _t("challenge")
	_dm_challenge_btn.pressed.connect(func() -> void:
		var tid: String = _dm_friend_id
		var tname: String = _dm_friend_name
		_close_dm_modal()
		if tid != "":
			_start_challenge(tid, tname))
	top.add_child(_dm_challenge_btn)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 30)
	close_btn.pressed.connect(_close_dm_modal)
	top.add_child(close_btn)

	_dm_scroll = ScrollContainer.new()
	_dm_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dm_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_dm_scroll)

	_dm_list = VBoxContainer.new()
	_dm_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dm_list.add_theme_constant_override("separation", 6)
	_dm_scroll.add_child(_dm_list)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	v.add_child(bar)

	_dm_input = LineEdit.new()
	_dm_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dm_input.max_length = 400
	_dm_input.placeholder_text = _t("dm_hint")
	_dm_input.text_submitted.connect(func(_s: String) -> void: _on_send_dm())
	_style_input(_dm_input)
	bar.add_child(_dm_input)

	_dm_send_btn = Button.new()
	_dm_send_btn.text = _t("chat_send")
	_dm_send_btn.custom_minimum_size = Vector2(96, 36)
	_style_accent_button(_dm_send_btn, Color(0.14, 0.38, 0.68, 0.98), Color(0.20, 0.48, 0.82, 1.0), DialogTheme.GOLD)
	_dm_send_btn.pressed.connect(_on_send_dm)
	bar.add_child(_dm_send_btn)


func _open_dm_modal(pid: String, pname: String, is_on: bool, in_match := false) -> void:
	_dm_friend_id = pid
	_dm_friend_name = pname
	_dm_friend_online = is_on
	Online.active_dm_friend_id = pid
	Online.mark_dm_read(pid)
	_refresh_hub_header()
	_dm_title_lbl.text = "%s %s" % ["●" if is_on else "○", _t("dm_title") % [pname, pid]]
	if in_match:
		_dm_title_lbl.text += "  ·  " + _t("in_match")
	_dm_challenge_btn.visible = is_on
	_dm_challenge_btn.text = "%s (%s)" % [_t("challenge"), _game_short(_selected_game)]
	_dm_challenge_btn.disabled = in_match
	if in_match:
		_dm_challenge_btn.text = _t("in_match")
	for c in _dm_list.get_children():
		c.queue_free()
	var loading := Label.new()
	loading.text = _t("connecting")
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dm_list.add_child(loading)
	var vp: Rect2 = get_viewport().get_visible_rect()
	_dm_panel.show()
	_dm_panel.position = vp.get_center() - _dm_panel.size * 0.5
	var res: Dictionary = await Online.fetch_dm_history(pid)
	if not _dm_panel.visible or _dm_friend_id != pid:
		return
	for c in _dm_list.get_children():
		c.queue_free()
	if not bool(res.get("ok", false)):
		var err_l := Label.new()
		err_l.text = _t("err_net")
		err_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_dm_list.add_child(err_l)
		return
	var msgs_val: Variant = res.get("messages", [])
	var msgs: Array = msgs_val if msgs_val is Array else []
	if msgs.is_empty():
		var emp := Label.new()
		emp.text = _t("dm_empty")
		emp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		emp.add_theme_color_override("font_color", Color(0.75, 0.70, 0.62))
		_dm_list.add_child(emp)
	else:
		for m_val: Variant in msgs:
			if m_val is Dictionary:
				_dm_list.add_child(_make_chat_bubble(m_val as Dictionary, false, "dm"))
		_scroll_to_bottom.call_deferred(_dm_scroll)
	_dm_input.grab_focus()


func _close_dm_modal() -> void:
	_dm_friend_id = ""
	Online.active_dm_friend_id = ""
	if is_instance_valid(_dm_panel):
		_dm_panel.hide()


func _on_send_dm() -> void:
	if _dm_friend_id == "" or not is_instance_valid(_dm_input):
		return
	var text: String = _dm_input.text.strip_edges()
	if text == "":
		return
	if not Online.send_dm(_dm_friend_id, text):
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_dm_input.text = ""


func _on_dm_received(msg: Dictionary) -> void:
	var from_id: String = str(msg.get("fromId", ""))
	var to_id: String = str(msg.get("toId", ""))
	_refresh_hub_header()
	if _mode == "pick_game":
		_refresh_picker_cards()
	if _dm_panel.visible and (from_id == _dm_friend_id or to_id == _dm_friend_id):
		for c in _dm_list.get_children():
			if c is Label:
				c.queue_free()
		_dm_list.add_child(_make_chat_bubble(msg, false, "dm"))
		Online.mark_dm_read(_dm_friend_id)
		_refresh_hub_header()
		_scroll_to_bottom.call_deferred(_dm_scroll)
	elif _mode == "hub" and _hub_tab == "friends":
		_load_friends()


func _on_chat_error_received(code: String) -> void:
	if code == "banned":
		_set_hub_status(_moderation_ban_text(), Color(1.0, 0.52, 0.45))
		return
	var msg: String = _t("rate_limited") if code == "rate_limited" else _t("err_net")
	_set_hub_status(msg, Color(1.0, 0.58, 0.45))


## What a player banned FROM A REPORT is told, in one line: how long, and nothing about who decided
## it. Kept apart from _ban_text() above, which is the relay's older account gate with a case id.
func _moderation_ban_text() -> String:
	var ar: bool = is_instance_valid(Assets) and Assets.lang == "a"
	var info: Dictionary = Online.ban if is_instance_valid(Online) else {}
	if bool(info.get("permanent", false)):
		return "أنت محظور دائمًا" if ar else "You are banned permanently"
	var until: int = int(info.get("until", 0))
	if until > 0:
		var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(until / 1000))
		var stamp: String = "%02d/%02d %02d:%02d" % [int(d.get("day", 0)), int(d.get("month", 0)), int(d.get("hour", 0)), int(d.get("minute", 0))]
		return ("أنت محظور حتى %s" % stamp) if ar else ("You are banned until %s" % stamp)
	return "أنت محظور" if ar else "You are banned"


# --- 4. Direct Challenge & Live Invite Modal ---

func _build_invite_panel() -> void:
	_invite_panel.theme = DialogTheme.theme()
	_invite_panel.add_theme_stylebox_override("panel", _make_box(DialogTheme.BACKGROUND, DialogTheme.GOLD, 12, 2, 16))
	_invite_panel.custom_minimum_size = Vector2(460, 180)
	_invite_panel.hide()
	add_child(_invite_panel)

	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(424, 0)
	v.add_theme_constant_override("separation", 12)
	_invite_panel.add_child(v)

	var t := Label.new()
	t.text = _t("invite_title")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", Assets.ui_font(700))
	t.add_theme_font_size_override("font_size", 19)
	t.add_theme_color_override("font_color", DialogTheme.GOLD)
	v.add_child(t)

	_invite_text = Label.new()
	_invite_text.custom_minimum_size = Vector2(420, 52)
	_invite_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_invite_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_invite_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_invite_text)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	v.add_child(btns)

	var acc := Button.new()
	acc.text = _t("invite_accept")
	acc.custom_minimum_size = Vector2(180, 40)
	_style_accent_button(acc, Color(0.11, 0.42, 0.25, 0.98), Color(0.16, 0.52, 0.32, 1.0), DialogTheme.GOLD)
	acc.pressed.connect(_on_accept_invite)
	btns.add_child(acc)

	var dec := Button.new()
	dec.text = _t("invite_decline")
	dec.custom_minimum_size = Vector2(110, 40)
	dec.pressed.connect(_on_decline_invite)
	btns.add_child(dec)


func _start_challenge(target_id: String, target_name: String) -> void:
	if not Paths.has_game(_selected_game):
		_set_hub_status(_t("need_game") % _game_name(_selected_game), Color(1.0, 0.52, 0.45))
		return
	# A challenge opens a room too, so it takes the same Joey password gate.
	OnlineRoomGate.ask(self, _selected_game, func(ok: bool, message: String) -> void:
		if ok:
			_do_start_challenge(target_id, target_name)
		else:
			_set_hub_status(message, Color(1.0, 0.52, 0.45)))


func _do_start_challenge(target_id: String, target_name: String) -> void:
	_stop_active_room_wait()
	var err: int = Online.challenge_player(target_id, _selected_game)
	if err != OK:
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_waiting_challenge = true
	_challenge_target_name = target_name
	_challenge_game = _selected_game
	_joining_game = _selected_game
	_challenge_label.text = _t("challenge_wait") % [target_name, _game_short(_challenge_game), "..."]
	_challenge_banner.show()


func _cancel_challenge() -> void:
	_waiting_challenge = false
	_challenge_banner.hide()
	Online.cancel_challenge()


func _center_invite_panel() -> void:
	if not is_instance_valid(_invite_panel) or not _invite_panel.visible:
		return
	var vp: Rect2 = get_viewport().get_visible_rect()
	var w: float = minf(460.0, vp.size.x - 24.0)
	_invite_text.custom_minimum_size = Vector2(maxf(240.0, w - 40.0), 52.0)
	_invite_panel.custom_minimum_size = Vector2(w, 180.0)
	_invite_panel.reset_size()
	var sz: Vector2 = _invite_panel.get_combined_minimum_size()
	sz.x = clampf(sz.x, 300.0, vp.size.x - 24.0)
	sz.y = clampf(sz.y, 170.0, vp.size.y - 24.0)
	_invite_panel.size = sz
	_invite_panel.position = Vector2(
		maxf(12.0, vp.get_center().x - sz.x * 0.5),
		maxf(12.0, vp.get_center().y - sz.y * 0.5)
	).floor()


func _on_duel_invite_received(from_id: String, from_name: String, room_code: String, game_id: String, pool := "competitive") -> void:
	Online.hide_global_invite_toast()
	var g: String = game_id if game_id in ONLINE_GAMES else ""
	if g == "":
		# Joey (or any other non-online edition) is not offered online: refuse the invite rather than open it.
		Online.decline_duel_invite(from_id, room_code)
		return
	var inv_pool: String = "sandbox" if pool == "sandbox" else "competitive"
	var clean_name: String = from_name.strip_edges() if from_name.strip_edges() != "" else "Duelist"
	_incoming_invite = {"from_id": from_id, "from_name": clean_name, "room_code": room_code, "game_id": g, "pool": inv_pool}
	_invite_text.text = "%s\n%s" % [_t("invite_body") % [clean_name, from_id, _game_name(g)], Online.pool_label(inv_pool)]
	_invite_panel.show()
	_center_invite_panel()
	_center_invite_panel.call_deferred()


func _on_accept_invite() -> void:
	Online.hide_global_invite_toast()
	var inv: Dictionary = _incoming_invite
	_incoming_invite = {}
	_invite_panel.hide()
	var game_id: String = str(inv.get("game_id", "yugi"))
	var inv_pool: String = str(inv.get("pool", "competitive"))
	if game_id not in ONLINE_GAMES:
		_set_hub_status(_t("need_game") % _game_name(game_id), Color(1.0, 0.52, 0.45))
		return
	if not Paths.has_game(game_id):
		if _mode == "hub":
			_set_hub_status(_t("need_game") % _game_name(game_id), Color(1.0, 0.52, 0.45))
		elif _mode == "pick_game":
			_picker_status.text = _t("need_game") % _game_name(game_id)
		return
	var code: String = str(inv.get("room_code", ""))
	_close_dm_modal()
	_stop_active_room_wait()
	if not Online.all_cards_unlocked and inv_pool in ["competitive", "sandbox"]:
		Online.set_online_pool(inv_pool)
	open_hub("duel", game_id)
	# Accepting an invite enters a room, so Joey asks for the password here. Refused: tell the inviter no.
	# The challenger's id rides along so a friend's challenge stays a friendly duel (no points).
	OnlineRoomGate.ask(self, game_id, func(ok: bool, message: String) -> void:
		if ok:
			_do_accept_invite(code, game_id, inv_pool, str(inv.get("from_id", "")))
		else:
			Online.decline_duel_invite(str(inv.get("from_id", "")), code)
			_set_hub_status(message, Color(1.0, 0.52, 0.45)), true)


func _do_accept_invite(code: String, game_id: String, inv_pool: String, from_id := "") -> void:
	if Online.accept_duel_invite(code, game_id, inv_pool, from_id) != OK:
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))
		return
	_duel_joining = true
	_joining_game = game_id
	_set_hub_status(_t("connecting"))
	if is_instance_valid(_duel_room_status):
		_duel_room_status.text = _t("connecting")


func _on_decline_invite() -> void:
	Online.hide_global_invite_toast()
	if not _incoming_invite.is_empty():
		var from_id: String = str(_incoming_invite.get("from_id", ""))
		var code: String = str(_incoming_invite.get("room_code", ""))
		Online.decline_duel_invite(from_id, code)
		# THIS panel is a prompt he actually saw, and the hub is open, so this is his own decline and it
		# must reach the ladder exactly as the toast's decline does. It did not: this handler sent the
		# decline and stopped, so a decline made here never counted and the warning could never appear -
		# which is the defect he reported from his phone on 2026-12-14.
		Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true, code)
	_incoming_invite = {}
	_invite_panel.hide()


func _on_invite_declined_received(_by_id: String, by_name: String, _room_code: String) -> void:
	if _waiting_challenge:
		_waiting_challenge = false
		_challenge_banner.hide()
		_set_hub_status(_t("invite_declined") % by_name, Color(1.0, 0.65, 0.45))


func _on_invite_status_received(_target_id: String, room_code: String, delivered: bool) -> void:
	if not _waiting_challenge:
		return
	if delivered:
		_challenge_label.text = _t("challenge_wait") % [_challenge_target_name, _game_short(_challenge_game), room_code]
	else:
		_set_hub_status(_t("invite_offline") % room_code, Color(1.0, 0.85, 0.45))


func _on_invite_error_received(code: String, _target_id: String) -> void:
	if _waiting_challenge:
		_waiting_challenge = false
		_challenge_banner.hide()
	_refresh_hub_header()
	_refresh_pool_selector_ui()
	if code == "target_in_match":
		_set_hub_status(_t("err_target_in_match"), Color(1.0, 0.65, 0.40))
	elif code == "target_not_accepting":
		_set_hub_status(_t("err_target_not_accepting"), Color(1.0, 0.65, 0.40))
	elif code == "target_sandbox_only":
		_set_hub_status(_t("err_target_sandbox_only"), Color(1.0, 0.65, 0.40))
	elif code == "unlocked_account_sandbox_only":
		_set_hub_status(_t("err_sandbox_only"), Color(1.0, 0.65, 0.40))
	elif code == "account_required":
		_set_hub_status(_t("err_account_required"), Color(1.0, 0.65, 0.40))
	elif code == "target_account_required":
		_set_hub_status(_t("err_target_account_required"), Color(1.0, 0.65, 0.40))
	elif code == "account_banned":
		_set_hub_status(_ban_text(), Color(1.0, 0.45, 0.40))
	else:
		_set_hub_status(_t("err_net"), Color(1.0, 0.52, 0.45))


func _on_session_changed() -> void:
	if _mode == "hub":
		_refresh_hub_header()
		if _hub_tab == "duel":
			_refresh_pool_selector_ui()
	elif _mode == "pick_game":
		_refresh_picker_cards()


func _on_friend_request_received(_from_id: String, from_name: String) -> void:
	_refresh_hub_header()
	if _mode == "pick_game":
		_refresh_picker_cards()
	elif _mode == "hub":
		_set_hub_status("%s: %s" % [_t("incoming_title"), from_name], Color(0.65, 0.95, 0.65))
		if _hub_tab == "friends":
			_load_friends()


func _on_friend_accepted_received(_pid: String, dname: String) -> void:
	_refresh_hub_header()
	if _mode == "hub":
		_set_hub_status("%s (%s)" % [_t("now_friends"), dname], Color(0.65, 0.95, 0.65))
		if _hub_tab == "friends":
			_load_friends()


func _lan_error_text(code: String) -> String:
	# The words for every code the funnel in Game.open_lan_online() can also see live in ONE place,
	# Online.lan_failure_text(), so a message cannot drift between the hub and the funnel. The rows kept
	# here are the ones only the relay's room handshake produces and that carry a side effect or a
	# detail of their own.
	match code:
		"not_found", "not_your_room", "room_full", "expired", "timeout", "version_mismatch", "sender_banned", "target_banned":
			return Online.lan_failure_text(code, Lan.status_detail)
		"game_mismatch":
			if Lan.status_detail == "":
				return Online.lan_failure_text("not_found", "")
			return Online.lan_failure_text(code, Lan.status_detail, _game_name(Lan.status_detail))
		"unlocked_account_sandbox_only":
			Online.mark_all_cards_unlocked()
			_refresh_hub_header()
			_refresh_pool_selector_ui()
			return _t("err_sandbox_only")
		"pool_mismatch":
			if Lan.status_detail == "sandbox":
				return _t("err_pool_mismatch_sandbox")
			return _t("err_pool_mismatch_comp")
		"account_required": return _t("err_account_required")
		"account_banned":
			if Lan.status_detail != "":
				return _t("err_account_banned") + "\n[%s]" % Lan.status_detail
			return _t("err_account_banned")
		_: return _t("err_net")


func _launch_matched_duel(game_id: String) -> void:
	_waiting_challenge = false
	_duel_hosting = false
	_duel_joining = false
	_matchmaking = false
	_matchmaking_elapsed = 0.0
	_challenge_banner.hide()
	_close_dm_modal()
	_mode = ""
	_backdrop.hide()
	_picker_panel.hide()
	_hub_panel.hide()
	_login_panel.hide()
	launch_online_duel.emit(game_id)


func _process(delta: float) -> void:
	if _dm_panel.visible:
		var vp2: Rect2 = get_viewport().get_visible_rect()
		var dsz: Vector2 = _dm_panel.size
		_dm_panel.position = Vector2(
			maxf(12.0, vp2.get_center().x - dsz.x * 0.5),
			maxf(12.0, vp2.get_center().y - dsz.y * 0.5)
		).floor()
	if _matchmaking:
		_matchmaking_elapsed += delta
		var secs: int = int(_matchmaking_elapsed)
		if is_instance_valid(_matchmaking_timer_lbl):
			_matchmaking_timer_lbl.show()
			_matchmaking_timer_lbl.text = "%02d:%02d" % [secs / 60, secs % 60]
	if _waiting_challenge:
		if Lan.room_code != "" and _challenge_banner.visible:
			_challenge_label.text = _t("challenge_wait") % [_challenge_target_name, _game_short(_challenge_game), Lan.room_code]
		if Lan.players() == 2:
			_launch_matched_duel(_challenge_game)
		elif Lan.terminated:
			_waiting_challenge = false
			_challenge_banner.hide()
			_set_hub_status(_lan_error_text(Lan.status_error), Color(1.0, 0.52, 0.45))
		return
	if _duel_hosting or _duel_joining:
		if _duel_hosting and Lan.room_code != "" and is_instance_valid(_duel_room_code_label):
			if _duel_room_code_label.text != Lan.room_code:
				_duel_room_code_label.text = Lan.room_code
				_duel_copy_code_btn.disabled = false
				_duel_room_status.text = _t("waiting_room") % Lan.room_code
				_set_hub_status(_t("waiting_room") % Lan.room_code, Color(0.65, 0.95, 0.65))
		if Lan.players() == 2:
			_launch_matched_duel(_joining_game)
		elif Lan.terminated:
			var err_msg: String = _lan_error_text(Lan.status_error)
			_on_duel_cancel_pressed()
			_set_hub_status(err_msg, Color(1.0, 0.52, 0.45))
			if is_instance_valid(_duel_room_status):
				_duel_room_status.text = err_msg


func _input(event: InputEvent) -> void:
	if is_open() and event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _dm_panel.visible:
			_close_dm_modal()
		else:
			close_all()

# --- Full-screen hub shell: mode strip, seven tabs, live list, settings ---

const HUB_TABS := ["profile", "chat", "friends", "ranked", "players", "duel", "live", "settings"]

var _tab_btns := {}
## Tab ink: the active label is the brightest thing on the row and the rest stay legible. Measured
## against the tab fill (0.157, 0.169, 0.247) these are 12.9:1 and 7.2:1, both clear of the 4.5:1 floor.
const TAB_INK_ON := Color(1.0, 0.97, 0.82)
const TAB_INK_OFF := Color(0.72, 0.74, 0.70)
var _tab_box_on: StyleBox = null
var _tab_box_off: StyleBox = null
var _tabs_box: VBoxContainer = null
var _tabs_two_rows := false
var _live_list: VBoxContainer
var _live_note: Label
var _live_asked_at := 0
var _live_got_reply := false
## The screen the watch button opens. It is the same viewer that can be launched by hand
## (`godot --path game res://scenes/duel/spectate_view.tscn -- --url= --code=`), so a live match looks
## the same whether it was reached from the hub or from a terminal.
const SPECTATE_VIEW_SCENE := "res://scenes/duel/spectate_view.tscn"
## The viewer that is on screen right now, if any. One at a time: a second press while a board is open
## would stack a second socket on the same room.
var _spectator_view: Control = null


func _tab_label(tab: String) -> String:
	# His names, not build-135's: "النشاط العام" and "الممارسة الأولية" are the words on his
	# screen today. Seven tabs in one 800 px row leave about 110 px each, so the row runs at
	# font 13 and keeps the full words instead of shortening them.
	if Assets.lang == "a":
		match tab:
			"profile": return "ملف شخصي"
			"chat": return "الشات العام"
			"friends": return "الأصدقاء"
			"ranked": return "التصنيف"
			"players": return "اللاعبين"
			"duel": return "المبارزة"
			"live": return "بث مباشر"
			"settings": return "الإعدادات"
	match tab:
		"profile": return _t("tab_profile")
		"chat": return _t("tab_activity")
		"friends": return _t("tab_friends")
		"ranked": return RankedTab.tab_label()
		"players": return _t("tab_players")
		"duel": return _t("tab_duel")
		"live": return _t("tab_live")
		"settings": return _t("tab_settings")
	return tab


func _make_tab_btn(tab: String, font_px := 22) -> Button:
	var b := Button.new()
	b.text = _tab_label(tab)
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", font_px)
	b.pressed.connect(func() -> void:
		if _hub_tab != tab:
			_switch_tab(tab))
	_tab_btns[tab] = b
	return b


## How many rows of tabs the canvas can afford, and how big the labels can be.
##
## Eight Arabic names in one row on the phone's 800 px canvas leave about 95 px each, which caps the
## label at font 15 (10 px on the glass, measured) and that is not readable. Two rows leave about
## 190 px each and carry font 22 (15 px on the glass) with the longest name using 62% of its button.
## A short canvas cannot afford two rows: on the 800x600 desktop canvas the block would take 16% of
## the height instead of 7%, and the draw scale there is 1.5, so font 13 is already 19.5 px on the
## glass and needs no help. Hence one row at font 13 when the canvas is not tall, two at font 22
## when it is, split at 1.2:1. The rows read right to left, so the first tab sits at the right edge.
func _layout_tab_rows() -> void:
	if not is_instance_valid(_tabs_box):
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var two_rows: bool = vp.y >= vp.x * 1.2 and HUB_TABS.size() > 4
	if two_rows == _tabs_two_rows and _tab_btns.size() == HUB_TABS.size():
		return
	_tabs_two_rows = two_rows
	for c: Node in _tabs_box.get_children():
		_tabs_box.remove_child(c)
		c.queue_free()
	_tab_btns.clear()
	var font: int = 22 if two_rows else 13
	var per_row: int = int(ceil(float(HUB_TABS.size()) / (2.0 if two_rows else 1.0)))
	var row: HBoxContainer = null
	for i in HUB_TABS.size():
		if row == null or i % per_row == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 3)
			row.layout_direction = Control.LAYOUT_DIRECTION_RTL
			_tabs_box.add_child(row)
		row.add_child(_make_tab_btn(HUB_TABS[i], font))
	# One box for the tab block, reused by every state of every tab. The theme's button box eats about
	# 32 px of inner padding per tab, which at eight tabs on an 800 px canvas is the difference
	# between a label that fits and one that does not, so the row keeps 4 px of side padding instead.
	var plain: StyleBox = null
	for t: String in _tab_btns.keys():
		var tb0: Button = _tab_btns[t]
		for st0: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb0: StyleBox = tb0.get_theme_stylebox(st0)
			if sb0 == null:
				continue
			var dup0: StyleBox = sb0.duplicate()
			if dup0 is StyleBoxFlat:
				var fl0: StyleBoxFlat = dup0
				fl0.content_margin_left = 4
				fl0.content_margin_right = 4
				if st0 == "normal":
					plain = dup0
			tb0.add_theme_stylebox_override(st0, dup0)
	_tab_box_off = plain
	if _tab_box_off is StyleBoxFlat:
		var on_box: StyleBoxFlat = (_tab_box_off as StyleBoxFlat).duplicate()
		on_box.bg_color = Color(0.17, 0.21, 0.31, 1.0)
		on_box.border_color = DialogTheme.GOLD
		on_box.set_border_width_all(2)
		_tab_box_on = on_box
	if _hub_tab != "":
		_refresh_hub_header()


## One readable font scale for the whole hub: the phone canvas is 800 wide scaled to
## 540 px, so a 12 px label lands at 8 px on his screen. Everything inside the content
## box goes up once, here, instead of in forty literals.
func _ui_scale(node: Node, factor: float) -> void:
	for c: Node in node.get_children():
		if c is Control:
			var ctl := c as Control
			var fs: int = ctl.get_theme_font_size("font_size")
			if fs > 0:
				ctl.add_theme_font_size_override("font_size", int(round(float(fs) * factor)))
		if c.get_child_count() > 0:
			_ui_scale(c, factor)


func _section_head(title: String, sub: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var t := Label.new()
	t.text = title
	t.add_theme_font_override("font", Assets.ui_font(700))
	t.add_theme_font_size_override("font_size", 19)
	t.add_theme_color_override("font_color", DialogTheme.GOLD)
	v.add_child(t)
	if sub != "":
		var s := Label.new()
		s.text = sub
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.add_theme_font_size_override("font_size", 13)
		s.add_theme_color_override("font_color", Color(0.80, 0.82, 0.78))
		v.add_child(s)
	return v


func _build_activity_view() -> void:
	_global_chat_scroll = _add_page_scroll()
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	_global_chat_scroll.add_child(body)

	var feed := PanelContainer.new()
	feed.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.075, 0.17, 0.96), Color(DialogTheme.CYAN, 0.35), 10, 1, 10))
	body.add_child(feed)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 6)
	feed.add_child(fv)
	fv.add_child(_section_head(_t("activity_title"), _t("activity_sub")))
	fv.add_child(_empty_line("chat_empty"))
	_build_chat_into(body)


func _feed_row(r: Variant) -> Control:
	var d: Dictionary = r
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.06, 0.13, 0.92), Color(0.18, 0.26, 0.40, 0.9), 6, 1, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var txt := Label.new()
	txt.text = "%s — %s" % [str(d.get("who", "")), str(d.get("what", ""))]
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.add_theme_font_size_override("font_size", 14)
	txt.add_theme_color_override("font_color", Color(0.90, 0.90, 0.84))
	row.add_child(txt)
	var when := Label.new()
	when.text = str(d.get("when", ""))
	when.add_theme_font_size_override("font_size", 12)
	when.add_theme_color_override("font_color", Color(0.66, 0.72, 0.76))
	row.add_child(when)
	return box


# --- Tab: live matches (stub until the spectator relay lands) ------------


## Live matches come from the relay: the presence socket answers {"type":"watch_list"} with one entry per
## match both players allow watching (code, game, pool, host, guest, watchers, startedAt in ms). There is
## no invented row anywhere in this section - if the socket is down the list says so.
func _append_live_section(body: VBoxContainer) -> void:
	body.add_child(_section_head(_t("live_title"), _t("live_sub")))
	_live_list = VBoxContainer.new()
	_live_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_live_list.add_theme_constant_override("separation", 8)
	body.add_child(_live_list)
	_live_note = Label.new()
	_live_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_live_note.add_theme_font_size_override("font_size", 13)
	_live_note.add_theme_color_override("font_color", Color(0.75, 0.78, 0.74))
	body.add_child(_live_note)
	_refresh_live_list()


func _refresh_live_list() -> void:
	if not is_instance_valid(_live_list):
		return
	_clear_children(_live_list)
	_live_asked_at = Time.get_ticks_msec()
	_live_got_reply = false
	if not Online.request_watch_list():
		_set_live_note(_t("live_offline"))


func _on_watch_list(matches: Array) -> void:
	if _hub_tab != "live" or not is_instance_valid(_live_list):
		return
	_live_got_reply = true
	_clear_children(_live_list)
	if matches.is_empty():
		_set_live_note(_t("live_empty"))
		return
	_set_live_note("")
	for m: Variant in matches:
		if m is Dictionary:
			_live_list.add_child(_live_row(m))


func _set_live_note(text: String) -> void:
	if is_instance_valid(_live_note):
		_live_note.text = text


func _clear_children(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _live_row(m: Variant) -> Control:
	var d: Dictionary = m
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.09, 0.19, 0.96), Color(DialogTheme.CYAN, 0.35), 8, 1, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	var names := Label.new()
	names.text = "%s  ×  %s" % [str(d.get("host", "")), str(d.get("guest", ""))]
	names.add_theme_font_override("font", Assets.ui_font(600))
	names.add_theme_font_size_override("font_size", 16)
	names.add_theme_color_override("font_color", Color(0.95, 0.90, 0.72))
	v.add_child(names)
	var meta := Label.new()
	# The pool is a wire word ("competitive" / "sandbox"). Printing it raw put an English word inside
	# an otherwise Arabic line; Online.pool_label is the same translation the rest of the hub uses.
	meta.text = "%s · %s · %s" % [_game_name(str(d.get("game", ""))), Online.pool_label(str(d.get("pool", ""))), _format_match_time(int(d.get("startedAt", 0)) / 1000)]
	meta.add_theme_font_size_override("font_size", 12)
	meta.add_theme_color_override("font_color", Color(0.72, 0.78, 0.80))
	v.add_child(meta)
	var wl := Label.new()
	wl.text = _t("live_watchers") % int(d.get("watchers", 0))
	wl.add_theme_font_size_override("font_size", 13)
	wl.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	row.add_child(wl)
	var b := Button.new()
	b.text = _t("live_watch")
	b.custom_minimum_size = Vector2(112, 40)
	b.add_theme_font_size_override("font_size", 14)
	# The code is the relay's own, taken from the row and not rebuilt here: pressing the button
	# attaches this client to that room as an observer and shows the board.
	b.pressed.connect(_on_watch_pressed.bind(str(d.get("code", ""))))
	row.add_child(b)
	return box


## Watching a match is the relay's own spectator path, not a second list: the code comes from the
## watch_list row, the url is the relay this client already talks to, and the screen that follows is the
## viewer in scenes/duel/spectate_view.gd. Until now the button was disabled with no handler, so the row
## promised "watch" and nothing could happen.
func _on_watch_pressed(code: String) -> void:
	var clean: String = code.strip_edges()
	if clean == "":
		_set_hub_status(_t("live_offline"))
		return
	if is_instance_valid(_spectator_view):
		# One board at a time. A second press would open a second socket on the same room and leave the
		# first one attached with nobody looking at it.
		return
	var url: String = Lan.normalize_relay_url(Online.server_url)
	if url == "":
		_set_hub_status(_t("live_offline"))
		return
	var view: Control = load(SPECTATE_VIEW_SCENE).instantiate()
	# Called before the node enters the tree, so _ready() builds the client with the room already set
	# instead of reading a command line that is not there.
	view.call("open_match", url, clean, Online.display_name)
	view.connect("exit_requested", _close_spectator_view)
	_spectator_view = view
	add_child(view)
	# The viewer draws in this layer, so the hub has to get out of the way rather than sit underneath it.
	_hub_panel.hide()
	_backdrop.hide()


## Back from the board. The hub was hidden, not rebuilt, so it comes back on the tab it was left on. The
## viewer is freed, which closes its socket: a spectator that keeps its seat after leaving the screen
## keeps the host's emitter running for nobody.
func _close_spectator_view() -> void:
	if is_instance_valid(_spectator_view):
		_spectator_view.queue_free()
	_spectator_view = null
	_backdrop.show()
	_hub_panel.show()
	_refresh_live_list()


# --- Tab: settings, two permissions -------------------------------------

func _privacy_path() -> String:
	var dir: String = Paths.storage_dir
	if dir == "":
		return "user://online_privacy.cfg"
	return dir.path_join("online_privacy.cfg")


## "allow_watch" is not a hub-private preference: the host enforces it when it emits a room
## (autoload/lan.gd:673) and sends it to the relay with every room (lan.gd:990), so this switch has to
## read the value the game actually enforces. It used to read the local file below, which nothing in
## the tree reads: a player turned watching off and lan.gd kept admitting spectators.
## "allow_copy" does have a real source on this line - the relay holds it per account and withholds the
## collection from other players when it is off - so it keeps the local file and the push.
func _privacy_get(key: String) -> bool:
	if key == "allow_watch":
		return LauncherSettings.allow_watch
	# Copying another player's deck starts OPEN (his ruling, 18:20). The switch stays, so a player
	# who wants it closed still can. The relay's column default moved with it (db.js), and the
	# migration that closed every account is reversed there in the same change.
	var def := true
	var cf := ConfigFile.new()
	if cf.load(_privacy_path()) != OK:
		return def
	return bool(cf.get_value("privacy", key, def))


func _privacy_set(key: String, value: bool) -> void:
	if key == "allow_watch":
		LauncherSettings.set_allow_watch(value)
		_set_hub_status("%s: %s" % [_t("set_watch"), _t("set_on") if value else _t("set_off")])
		return
	var cf := ConfigFile.new()
	cf.load(_privacy_path())
	cf.set_value("privacy", key, value)
	var err: int = cf.save(_privacy_path())
	if err != OK:
		_set_hub_status("save failed: %d" % err, Color(1.0, 0.6, 0.5))
		return
	_set_hub_status("%s: %s" % [_t("set_copy"), _t("set_on") if value else _t("set_off")])


## La cuenta manda cuando ya hay sesion: si el interruptor se apago en otro telefono, esta pantalla
## no puede ensenar "encendido". Se escribe en el archivo local sin empujarlo de vuelta al relevo.
func _adopt_account_privacy() -> void:
	if not is_instance_valid(Online) or Online.profile.is_empty():
		return
	if not Online.profile.has("allowCopy"):
		return
	var allow: bool = bool(Online.profile.get("allowCopy", true))
	if _privacy_get("allow_copy") != allow:
		var cf := ConfigFile.new()
		cf.load(_privacy_path())
		cf.set_value("privacy", "allow_copy", allow)
		cf.save(_privacy_path())


## El interruptor se empuja al relevo al cambiarlo. Si falla, la casilla no puede quedarse diciendo
## "apagado" mientras el servidor sigue sirviendo la coleccion.
func _push_allow_copy(on: bool) -> void:
	if not is_instance_valid(Online) or not Online.is_logged_in():
		return
	var res: Dictionary = await Online.set_allow_copy(on)
	if not bool(res.get("ok", false)):
		_set_hub_status("copy switch not saved: %s" % str(res.get("error", "error")), Color(1.0, 0.6, 0.5))


func _build_settings_view() -> void:
	_adopt_account_privacy()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hub_content.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	body.add_child(_section_head(_t("settings_title"), _t("settings_sub")))
	body.add_child(_online_answer_row())
	body.add_child(_switch_row("allow_watch", _t("set_watch"), _t("set_watch_desc")))
	body.add_child(_switch_row("allow_copy", _t("set_copy"), _t("set_copy_desc")))


## The answer to "do you play online", in the settings of the online section itself, because that is
## where he looks for it (owner, 2026-12-14). One setter, Online.set_online_available(), shared with the
## launch prompt, the top-bar chip and the profile panel's row, so all four cannot disagree.
func _online_answer_row() -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.09, 0.19, 0.96), Color(DialogTheme.CYAN, 0.35), 8, 1, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	var t := Label.new()
	t.text = _t("set_online")
	t.add_theme_font_override("font", Assets.ui_font(700))
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Color(0.95, 0.90, 0.72))
	v.add_child(t)
	var d := Label.new()
	d.text = _t("set_online_desc")
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 12)
	d.add_theme_color_override("font_color", Color(0.76, 0.80, 0.78))
	v.add_child(d)
	var state := Button.new()
	state.custom_minimum_size = Vector2(104, 46)
	state.add_theme_font_override("font", Assets.ui_font(700))
	state.add_theme_font_size_override("font_size", 17)
	_style_switch_btn(state, is_instance_valid(Online) and Online.play_online_this_session)
	state.pressed.connect(func() -> void:
		Online.set_online_available(not Online.play_online_this_session)
		if is_instance_valid(state):
			_style_switch_btn(state, Online.play_online_this_session))
	row.add_child(state)
	return box


func _switch_row(key: String, title: String, desc: String) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.09, 0.19, 0.96), Color(DialogTheme.CYAN, 0.35), 8, 1, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	var t := Label.new()
	t.text = title
	t.add_theme_font_override("font", Assets.ui_font(700))
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Color(0.95, 0.90, 0.72))
	v.add_child(t)
	var d := Label.new()
	d.text = desc
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 12)
	d.add_theme_color_override("font_color", Color(0.76, 0.80, 0.78))
	v.add_child(d)
	# One control, and the word on it is the state. No knob that can be read the other way.
	var state := Button.new()
	state.custom_minimum_size = Vector2(104, 46)
	state.add_theme_font_override("font", Assets.ui_font(700))
	state.add_theme_font_size_override("font_size", 17)
	_style_switch_btn(state, _privacy_get(key))
	state.pressed.connect(func() -> void:
		var on: bool = not _privacy_get(key)
		_privacy_set(key, on)
		if key == "allow_copy":
			_push_allow_copy(on)
		_style_switch_btn(state, on))
	row.add_child(state)
	return box


func _style_switch_btn(btn: Button, on: bool) -> void:
	var fill: Color = Color(0.42, 0.88, 0.52) if on else Color(0.98, 0.58, 0.30)
	var ink: Color = Color(0.05, 0.12, 0.07) if on else Color(0.14, 0.07, 0.02)
	btn.text = _t("set_on") if on else _t("set_off")
	btn.add_theme_color_override("font_color", ink)
	btn.add_theme_color_override("font_hover_color", ink)
	btn.add_theme_color_override("font_pressed_color", ink)
	btn.add_theme_stylebox_override("normal", _make_box(fill, fill, 9, 0, 8))
	btn.add_theme_stylebox_override("hover", _make_box(fill.lightened(0.12), fill.lightened(0.12), 9, 0, 8))
	btn.add_theme_stylebox_override("pressed", _make_box(fill.darkened(0.12), fill.darkened(0.12), 9, 0, 8))


# --- Profile: record, online deck, copy gate -----------------------------

## One finished match. The name and the picture both open the opponent's profile. The picture is the
## opponent's own avatar when it can be fetched, and the neutral silhouette until then: an empty ring
## is the one thing this row may not show, because it reads as a broken image rather than as "no
## picture", and a player with no avatar is the common case, not the exception.
func _match_row(row: Dictionary) -> Control:
	var opp_id: String = str(row.get("opp", ""))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	var av := Button.new()
	av.custom_minimum_size = Vector2(44, 44)
	av.expand_icon = true
	av.add_theme_stylebox_override("normal", _make_box(Color(0.13, 0.17, 0.28), Color(DialogTheme.CYAN, 0.35), 22, 1, 0))
	av.add_theme_stylebox_override("hover", _make_box(Color(0.17, 0.22, 0.34), Color(DialogTheme.CYAN, 0.55), 22, 1, 0))
	av.add_theme_stylebox_override("pressed", _make_box(Color(0.11, 0.14, 0.24), Color(DialogTheme.CYAN, 0.55), 22, 1, 0))
	# Drawn before any fetch, so the row is never an empty ring: the fetch replaces it only when it
	# really has a picture, and a failed fetch leaves the silhouette in place.
	av.icon = NeutralAvatar.texture()
	av.pressed.connect(func() -> void: _open_profile_by_id(opp_id))
	line.add_child(av)
	var name_btn := Button.new()
	var shown: String = str(row.get("name", ""))
	name_btn.text = shown if shown != "" else "#" + opp_id
	name_btn.flat = true
	name_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_btn.add_theme_font_size_override("font_size", 15)
	name_btn.pressed.connect(func() -> void: _open_profile_by_id(opp_id))
	line.add_child(name_btn)
	var res_lbl := Label.new()
	var outcome: int = int(row.get("result", 0))
	res_lbl.text = _t("record_wins") if outcome == 1 else (_t("record_losses") if outcome == 2 else _t("record_draws"))
	res_lbl.add_theme_font_size_override("font_size", 14)
	res_lbl.add_theme_color_override("font_color",
		Color(0.70, 0.95, 0.72) if outcome == 1 else (Color(0.98, 0.72, 0.62) if outcome == 2 else Color(0.88, 0.88, 0.72)))
	line.add_child(res_lbl)
	var when := Label.new()
	when.text = _format_match_time(int(row.get("endedAt", 0)))
	when.add_theme_font_size_override("font_size", 13)
	when.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	line.add_child(when)
	var cached: String = str(row.get("avatar", ""))
	if cached != "":
		_load_avatar(av, cached)
	else:
		_fetch_avatar(av, opp_id)
	return line


## The avatar comes from the opponent's own profile, asked for once per row. A failed fetch is not an
## error the player sees: the circle stays empty and the row still works.
func _fetch_avatar(btn: Button, opp_id: String) -> void:
	var res: Dictionary = await Online.fetch_player_profile(opp_id)
	if not bool(res.get("ok", false)):
		return
	var p_val: Variant = res.get("player", {})
	if not (p_val is Dictionary):
		return
	var url: String = str((p_val as Dictionary).get("avatarUrl", ""))
	if url == "":
		return
	_load_avatar(btn, url)


func _load_avatar(btn: Button, url: String) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if code != 200 or body.is_empty() or not is_instance_valid(btn):
			return
		var img := Image.new()
		var ok: bool = img.load_png_from_buffer(body) == OK
		if not ok:
			ok = img.load_jpg_from_buffer(body) == OK
		if not ok:
			return
		btn.icon = ImageTexture.create_from_image(img))
	http.request(url)


## The copy lands as a named deck in the copier's own list, named after whose deck it is. The deck they
## are playing is not touched: making this one their online deck is one tap in the editor, and it is
## theirs to take, not ours to take for them.
func _copy_peer_deck(owner_name: String, deck: Dictionary) -> void:
	var dir: String = Paths.save_dir.path_join("decks")
	var base: String = "%s %s" % [_t("copy_deck_name"), owner_name]
	var name: String = base.strip_edges()
	var n: int = 2
	while FileAccess.file_exists(dir.path_join(name + ".ydc")):
		name = "%s %d" % [base.strip_edges(), n]
		n += 1
	if not Ydc.save(dir.path_join(name + ".ydc"), deck, SaveData.deck_file_header(true)):
		_set_hub_status(_t("copy_deck_failed"), Color(1.0, 0.6, 0.5))
		return
	var mine: Dictionary = SaveData.data.get_or_add("user_imported_decks", {})
	mine[name] = true
	SaveData.save()
	_set_hub_status(_t("copy_deck_saved") % name, Color(0.65, 0.95, 0.65))


func _format_match_time(ts: int) -> String:
	if ts <= 0:
		return ""
	# get_datetime_dict_from_unix_time answers in UTC while the "today" comparison below is local, so
	# a match played at 07:26 read 05:26. Both sides are local now.
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(ts + bias)
	var now: Dictionary = Time.get_datetime_dict_from_system()
	var hm: String = "%02d:%02d" % [int(d["hour"]), int(d["minute"])]
	var same_year: bool = int(d["year"]) == int(now["year"])
	if same_year and int(d["month"]) == int(now["month"]) and int(d["day"]) == int(now["day"]):
		return hm
	var y: Dictionary = Time.get_datetime_dict_from_unix_time(ts - 86400 + bias)
	if same_year and int(y["month"]) == int(now["month"]) and int(y["day"]) == int(now["day"]):
		match Assets.lang:
			"a": return "أمس " + hm
			"s": return "Ayer " + hm
		return "Yesterday " + hm
	return "%02d/%02d %s" % [int(d["day"]), int(d["month"]), hm]


## Moves the parked device cards into the signed-in account, then redraws the tab. Same call the
## launcher's profile panel makes; the count it returns is what the status line reports.
func _on_move_device_cards() -> void:
	if not is_instance_valid(Online) or not Online.is_logged_in():
		return
	var added: int = AccountSwitcher.merge_device_into_current()
	if added <= 0:
		_set_hub_status(_t("parked_none"))
		return
	# The deck follows the collection, on the rule the cloud merge already uses for an arriving deck:
	# only into an EMPTY account deck, never over one, and never merged with one. If the account has a
	# deck of its own it stays his, and the line says the collection moved and the deck did not.
	var carried := false
	if SaveData.online_deck_main_count() == 0:
		var parked_deck: Dictionary = AccountSwitcher.device_online_deck()
		var main_val: Variant = parked_deck.get("main", [])
		if main_val is Array and (main_val as Array).size() > 0:
			SaveData.set_online_deck(parked_deck)
			carried = true
	SaveData.save()
	_device_cards_adopted = true
	var moved_copies: int = AccountSwitcher.last_adopt_copies
	_set_hub_status((_t("parked_moved_deck") if carried else _t("parked_moved")) % moved_copies)
	Online.sync_collection_now()
	_switch_tab("profile")


func _record_section(parent: VBoxContainer, p: Dictionary, is_self: bool) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.075, 0.17, 0.96), Color(DialogTheme.GOLD, 0.45), 10, 1, 10))
	parent.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var t := Label.new()
	# A window onto the record, labelled as one: the counters above count every stored match, so a list
	# that silently stops at five would read as the whole record.
	var log_count: int = 0
	if is_self and is_instance_valid(Online):
		log_count = Online.match_log().size()
	t.text = _t("record_title")
	if log_count > 5:
		t.text = "%s · %s" % [_t("record_title"), _t("record_latest_n") % [5, log_count]]
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_override("font", Assets.ui_font(700))
	t.add_theme_font_size_override("font_size", 17)
	t.add_theme_color_override("font_color", DialogTheme.GOLD)
	head.add_child(t)
	var st_val: Variant = p.get("stats", {})
	var st: Dictionary = st_val if st_val is Dictionary else {}
	var chips := Label.new()
	chips.text = "%s %d  ·  %s %d" % [_t("record_wins"), int(st.get("wins", 0)), _t("record_losses"), int(st.get("losses", 0))]
	chips.add_theme_font_size_override("font_size", 14)
	chips.add_theme_color_override("font_color", Color(0.80, 0.95, 0.80))
	head.add_child(chips)

	if is_self:
		var deck_row := HBoxContainer.new()
		deck_row.add_theme_constant_override("separation", 10)
		v.add_child(deck_row)
		var dl := Label.new()
		# The same line the duel tab prints: one string, one population (the main deck), one place to
		# change. The \u2066..\u2069 around the range live in that string: they are LRI/PDI, and without
		# them an RTL line prints the range backwards (80..40). Do not remove.
		dl.text = _t("online_deck_info") % [_online_deck_card_count(), SaveData.online_deck_range_text()]
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dl.add_theme_font_size_override("font_size", 15)
		dl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.84))
		deck_row.add_child(dl)
		var eb := Button.new()
		eb.text = _t("edit_deck")
		eb.custom_minimum_size = Vector2(160, 42)
		eb.add_theme_font_size_override("font_size", 14)
		eb.pressed.connect(func() -> void:
			var g: String = _selected_game
			close_all()
			open_online_deck_editor_requested.emit(g))
		deck_row.add_child(eb)

	# A first sign-in parks the device save instead of merging it (core/account_switcher.gd), so the
	# cards a player had before signing in are off this screen. They are not gone, and this row is
	# where he learns that and moves them across. The move is AccountSwitcher.merge_device_into_current,
	# the same call the launcher's profile panel uses: one implementation, two doors.
	# The row is absent when the device holds nothing, so a player with no parked profile never sees it.
	if is_self and is_instance_valid(Online) and Online.is_logged_in() and not _device_cards_adopted:
		var parked: int = AccountSwitcher.device_card_count()
		if parked > 0:
			var parked_row := HBoxContainer.new()
			parked_row.add_theme_constant_override("separation", 10)
			v.add_child(parked_row)
			var parked_lbl := Label.new()
			parked_lbl.text = _t("parked_cards") % parked
			parked_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			parked_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			parked_lbl.add_theme_font_size_override("font_size", 13)
			parked_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.64))
			parked_row.add_child(parked_lbl)
			var move_btn := Button.new()
			move_btn.text = _t("parked_move")
			move_btn.custom_minimum_size = Vector2(0, 40)
			move_btn.focus_mode = Control.FOCUS_NONE
			move_btn.add_theme_font_override("font", Assets.ui_font(700))
			move_btn.add_theme_font_size_override("font_size", 13)
			move_btn.pressed.connect(_on_move_device_cards)
			parked_row.add_child(move_btn)

	# The log is written by the result screen from the opponent the relay named. No rows means no
	# matches have been played on this account yet, and the line says exactly that.
	# The log is the owner's own matches. Another player's profile has no log to show, and showing his
	# under their name would attribute his matches to them.
	var rows: Array = Online.match_log() if (is_self and is_instance_valid(Online)) else []
	# Another player's log never arrives here, so "nothing recorded yet" is only true on the owner's
	# own profile: on a peer's it printed under a header that read 12 wins, 7 losses.
	if rows.is_empty() and is_self:
		var empty := Label.new()
		empty.text = _t("record_empty")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 13)
		empty.add_theme_color_override("font_color", Color(0.74, 0.78, 0.74))
		v.add_child(empty)
	else:
		for row_val: Variant in rows.slice(0, 5):
			if row_val is Dictionary:
				v.add_child(_match_row(row_val as Dictionary))

