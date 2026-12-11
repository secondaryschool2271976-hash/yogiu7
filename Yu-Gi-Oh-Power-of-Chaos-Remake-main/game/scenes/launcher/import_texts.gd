extends RefCounted
## Import, Android-pack and import-error texts in the launcher languages (Assets.LANGUAGES).
## Python importer messages live in tools/pocx/messages.py; the launcher passes --lang.

const TEXT := {
	"reimport": {
		"a": "إعادة الاستيراد",
		"s": "Volver a importar", "e": "Reimport", "g": "Erneut importieren",
		"f": "Réimporter", "i": "Reimporta", "j": "再インポート"},
	"resources_tooltip": {
		"a": "استيراد حزم الأصوات أو المجموعات أو الإعادات أو ملف حفظ.",
		"s": "Importa voces, mazos, repeticiones o una partida guardada.",
		"e": "Import voice packs, decks, replays, or a saved game.",
		"g": "Stimmen, Decks, Wiederholungen oder einen Spielstand importieren.",
		"f": "Importe des voix, decks, rediffusions ou une sauvegarde.",
		"i": "Importa voci, mazzi, replay o un salvataggio.",
		"j": "音声、デッキ、リプレイ、セーブデータをインポートします。"},
	"android_tooltip": {
		"a": "إنشاء حزمة .pck أو تنزيل تطبيق APK لأندرويد.",
		"s": "Crea un paquete .pck o descarga el APK de Android.",
		"e": "Create a .pck pack or download the Android APK.",
		"g": "Erstelle ein .pck-Paket oder lade die Android-APK herunter.",
		"f": "Crée un paquet .pck ou télécharge l’APK Android.",
		"i": "Crea un pacchetto .pck o scarica l’APK Android.",
		"j": ".pck を作成するか、Android APK をダウンロードします。"},
	"apk_tooltip": {
		"a": "إنشاء حزمة مواردك الخاصة (.pck) لاستيرادها مرة واحدة في تطبيق أندرويد.",
		"s": "Crea tus recursos privados (.pck) para importarlos una vez en el APK público.",
		"e": "Creates your private content (.pck) to import once into the public APK.",
		"g": "Erstellt deine privaten Ressourcen (.pck), die du einmal in die öffentliche APK importierst.",
		"f": "Crée tes ressources privées (.pck) à importer une seule fois dans l’APK public.",
		"i": "Crea le tue risorse private (.pck) da importare una sola volta nell'APK pubblico.",
		"j": "公開 APK に 1 回だけ取り込む非公開リソース (.pck) を作成します。"},
	"download_tooltip": {
		"a": "تنزيل حزمة APK لهذا الإصدار من GitHub.",
		"s": "Descarga el APK público de esta versión desde GitHub.",
		"e": "Downloads this version's public APK from GitHub.",
		"g": "Lädt die öffentliche APK dieser Version von GitHub herunter.",
		"f": "Télécharge l’APK public de cette version depuis GitHub.",
		"i": "Scarica da GitHub l'APK pubblico di questa versione.",
		"j": "このバージョンの公開 APK を GitHub からダウンロードします。"},
	"apk_preparing": {
		"a": "جارٍ تجهيز موارد أندرويد (.pck)… قد يستغرق ذلك بضع دقائق.",
		"s": "Preparando tus recursos Android (.pck)… Puede tardar varios minutos.",
		"e": "Preparing your Android content (.pck)… This may take several minutes.",
		"g": "Deine Android-Ressourcen (.pck) werden vorbereitet… Das kann einige Minuten dauern.",
		"f": "Préparation de tes ressources Android (.pck)… Cela peut prendre plusieurs minutes.",
		"i": "Preparazione delle tue risorse Android (.pck)… Potrebbe richiedere alcuni minuti.",
		"j": "Android 用リソース (.pck) を準備しています… 数分かかることがあります。"},
	"apk_ready": {
		"a": "الموارد جاهزة في PoC Data/android/pck. ثبّت الـ APK واستورد ملف .pck.",
		"s": "Recursos listos en PoC Data/android/pck. Instala el APK público e importa el archivo .pck.",
		"e": "Content ready in PoC Data/android/pck. Install the public APK and import the .pck file.",
		"g": "Ressourcen bereit in PoC Data/android/pck. Installiere die öffentliche APK und importiere die .pck-Datei.",
		"f": "Ressources prêtes dans PoC Data/android/pck. Installe l’APK public et importe le fichier .pck.",
		"i": "Risorse pronte in PoC Data/android/pck. Installa l'APK pubblico e importa il file .pck.",
		"j": "PoC Data/android/pck にリソースを用意しました。公開 APK をインストールし、.pck ファイルを取り込んでください。"},
	"settings_failed": {
		"a": "تم تجهيز الموارد لكن تعذر حفظ الإعدادات: ",
		"s": "Los recursos se prepararon, pero no se pudieron guardar los ajustes: ",
		"e": "Resources were prepared, but settings could not be saved: ",
		"g": "Die Ressourcen wurden vorbereitet, aber die Einstellungen konnten nicht gespeichert werden: ",
		"f": "Les ressources sont prêtes, mais les paramètres n’ont pas pu être enregistrés : ",
		"i": "Le risorse sono pronte, ma non è stato possibile salvare le impostazioni: ",
		"j": "リソースは準備できましたが、設定を保存できませんでした: "},
	"title_apk_failed": {
		"a": "تعذر إنشاء موارد أندرويد",
		"s": "No se pudieron crear los recursos Android", "e": "Android content build failed",
		"g": "Android-Ressourcen konnten nicht erstellt werden", "f": "Échec de la création des ressources Android",
		"i": "Impossibile creare le risorse Android", "j": "Android 用リソースを作成できませんでした"},
	"title_import_failed": {
		"a": "فشل الاستيراد",
		"s": "No se pudo importar", "e": "Import failed", "g": "Import fehlgeschlagen",
		"f": "Échec de l’importation", "i": "Importazione non riuscita", "j": "インポートできませんでした"},
	"process_failed": {
		"a": "تعذر بدء العملية أو انتهت بالرمز \u200e%s\u200e.",
		"s": "El proceso no se pudo iniciar o terminó con código %s.",
		"e": "The process could not start or exited with code %s.",
		"g": "Der Vorgang konnte nicht starten oder endete mit Code %s.",
		"f": "Le processus n’a pas pu démarrer ou s’est terminé avec le code %s.",
		"i": "Il processo non è riuscito ad avviarsi o è terminato con codice %s.",
		"j": "処理を開始できなかったか、コード %s で終了しました。"},
	"source_label": {
		"a": "الملف أو المجلد: ",
		"s": "Archivo o carpeta: ", "e": "File or folder: ", "g": "Datei oder Ordner: ",
		"f": "Fichier ou dossier : ", "i": "File o cartella: ", "j": "ファイルまたはフォルダー: "},
	"details_label": {
		"a": "التفاصيل التقنية:",
		"s": "Detalle técnico:", "e": "Technical details:", "g": "Technische Details:",
		"f": "Détails techniques :", "i": "Dettagli tecnici:", "j": "技術的な詳細:"},
	"log_label": {
		"a": "السجل الكامل: ",
		"s": "Registro completo: ", "e": "Full log: ", "g": "Vollständiges Protokoll: ",
		"f": "Journal complet : ", "i": "Registro completo: ", "j": "完全なログ: "},
	"log_not_saved": {
		"a": "تعذر حفظ السجل. يمكنك نسخ هذه التفاصيل.",
		"s": "No se pudo guardar el registro. Puedes copiar estos detalles.",
		"e": "Could not save the log. You can copy these details.",
		"g": "Das Protokoll konnte nicht gespeichert werden. Du kannst diese Details kopieren.",
		"f": "Impossible d’enregistrer le journal. Tu peux copier ces détails.",
		"i": "Impossibile salvare il registro. Puoi copiare questi dettagli.",
		"j": "ログを保存できませんでした。この詳細をコピーできます。"},
	"close": {"a": "إغلاق", "s": "Cerrar", "e": "Close", "g": "Schließen", "f": "Fermer", "i": "Chiudi", "j": "閉じる"},
	"copy_details": {"a": "نسخ التفاصيل", "s": "Copiar detalles", "e": "Copy details", "g": "Details kopieren", "f": "Copier les détails", "i": "Copia dettagli", "j": "詳細をコピー"},
	"open_log": {"a": "فتح السجل", "s": "Abrir registro", "e": "Open log", "g": "Protokoll öffnen", "f": "Ouvrir le journal", "i": "Apri registro", "j": "ログを開く"},
	"view_error": {"a": "عرض الخطأ", "s": "Ver error", "e": "View error", "g": "Fehler anzeigen", "f": "Voir l’erreur", "i": "Vedi errore", "j": "エラーを表示"},
	"stage_iso": {"a": "ISO / استخراج", "s": "ISO / extracción", "e": "ISO / extraction", "g": "ISO / Entpacken", "f": "ISO / extraction", "i": "ISO / estrazione", "j": "ISO / 展開"},
	"stage_installation": {"a": "ملفات اللعبة", "s": "Archivos del juego", "e": "Game files", "g": "Spieldateien", "f": "Fichiers du jeu", "i": "File del gioco", "j": "ゲームファイル"},
	"stage_yugi_update": {"a": "تحديث يوغي", "s": "Actualización de Yugi", "e": "Yugi update", "g": "Yugi-Update", "f": "Mise à jour de Yugi", "i": "Aggiornamento di Yugi", "j": "Yugi のアップデート"},
	"kaiba_update_iso": {"a": "اختيار ISO كايبا", "s": "Elegir ISO de Kaiba", "e": "Choose Kaiba ISO", "g": "Kaiba-ISO wählen", "f": "Choisir l’ISO de Kaiba", "i": "Scegli ISO di Kaiba", "j": "Kaiba の ISO を選択"},
	"kaiba_update_disc": {"a": "اختيار قرص أو مجلد كايبا", "s": "Elegir disco o carpeta de Kaiba", "e": "Choose Kaiba disc or folder", "g": "Kaiba-CD oder Ordner wählen", "f": "Choisir le disque ou dossier de Kaiba", "i": "Scegli disco o cartella di Kaiba", "j": "Kaiba のディスクまたはフォルダーを選択"},
	"stage_write": {"a": "كتابة الملفات", "s": "Escritura de archivos", "e": "Writing files", "g": "Dateien schreiben", "f": "Écriture des fichiers", "i": "Scrittura dei file", "j": "ファイルの書き込み"},
	"stage_conversion": {"a": "تحويل", "s": "Conversión", "e": "Conversion", "g": "Konvertierung", "f": "Conversion", "i": "Conversione", "j": "変換"},
	"stage_audio": {"a": "تحويل الصوت", "s": "Conversión de audio", "e": "Audio conversion", "g": "Audiokonvertierung", "f": "Conversion audio", "i": "Conversione audio", "j": "音声の変換"},
	"stage_compact": {"a": "ضغط", "s": "Compresión", "e": "Compression", "g": "Komprimierung", "f": "Compression", "i": "Compressione", "j": "圧縮"},
	"stage_voices": {"a": "أصوات إضافية", "s": "Voces adicionales", "e": "Additional voices", "g": "Zusätzliche Stimmen", "f": "Voix supplémentaires", "i": "Voci aggiuntive", "j": "追加音声"},
	"stage_setup": {"a": "إعداد", "s": "Preparación", "e": "Setup", "g": "Vorbereitung", "f": "Préparation", "i": "Preparazione", "j": "準備"},
	"stage_process": {"a": "عملية", "s": "Proceso", "e": "Process", "g": "Vorgang", "f": "Processus", "i": "Processo", "j": "処理"},
	# Android pack import screen.
	"pack_title": {"a": "أضف ألعابك", "s": "Añade tus juegos", "e": "Add your games", "g": "Füge deine Spiele hinzu", "f": "Ajoute tes jeux", "i": "Aggiungi i tuoi giochi", "j": "ゲームを追加"},
	"pack_instructions": {
		"a": "يحتاج هذا التطبيق إلى موارد ألعابك.\n\nاستخدم مشغّل الكمبيوتر لإنشاء حزمة موارد أندرويد وانسخ ملف .pck إلى هذا الجهاز، ثم اختره هنا.\n\nيكفي استيراده مرة واحدة؛ تحفظ التحديثات اللاحقة موارد اللعبة وملفات الحفظ الخاصة بك.",
		"s": "Esta aplicación necesita los recursos de tus juegos.\n\nEn el launcher de PC, crea el paquete de recursos para Android y copia el archivo .pck a este dispositivo. Después, selecciónalo aquí.\n\nSólo hace falta importarlo una vez. Tus partidas y recursos se conservan al actualizar la aplicación.",
		"e": "This app needs the resources from your games.\n\nUse the PC launcher to create the Android resource pack and copy the .pck file to this device. Then select it here.\n\nImport it once. App updates keep your game resources and saved games.",
		"g": "Diese App braucht die Ressourcen deiner Spiele.\n\nErstelle im PC-Launcher das Ressourcenpaket für Android und kopiere die .pck-Datei auf dieses Gerät. Wähle sie dann hier aus.\n\nDu musst sie nur einmal importieren. App-Updates behalten deine Ressourcen und Spielstände.",
		"f": "Cette application a besoin des ressources de tes jeux.\n\nDans le lanceur PC, crée le pack de ressources pour Android et copie le fichier .pck sur cet appareil. Ensuite, sélectionne-le ici.\n\nUne seule importation suffit. Les mises à jour de l’application conservent tes ressources et sauvegardes.",
		"i": "Questa app ha bisogno delle risorse dei tuoi giochi.\n\nNel launcher per PC, crea il pacchetto di risorse per Android e copia il file .pck su questo dispositivo. Poi selezionalo qui.\n\nBasta importarlo una volta. Gli aggiornamenti dell'app conservano risorse e salvataggi.",
		"j": "このアプリにはゲームのリソースが必要です。\n\nPC のランチャーで Android 用リソースパックを作成し、.pck ファイルをこの端末にコピーしてから、ここで選んでください。\n\n取り込みは 1 回だけで済みます。アプリを更新してもリソースとセーブデータは保持されます。"},
	"pack_drag": {
		"a": "نزّل ملف البيانات: YU_GI_OH_DATA.pck",
		"s": "Descarga el archivo de datos: YU_GI_OH_DATA.pck",
		"e": "Download the data file: YU_GI_OH_DATA.pck",
		"g": "Lade die Datendatei herunter: YU_GI_OH_DATA.pck",
		"f": "Télécharge le fichier de données : YU_GI_OH_DATA.pck",
		"i": "Scarica il file dei dati: YU_GI_OH_DATA.pck",
		"j": "データファイルをダウンロード: YU_GI_OH_DATA.pck"},
	"pack_btn_tg": {
		"a": "تحميل من تليجرام", "s": "Descargar de Telegram", "e": "Download from Telegram",
		"g": "Von Telegram laden", "f": "Télécharger depuis Telegram",
		"i": "Scarica da Telegram", "j": "Telegram からダウンロード"},
	"pack_btn_mf": {
		"a": "تحميل من ميديا فاير", "s": "Descargar de MediaFire", "e": "Download from MediaFire",
		"g": "Von MediaFire laden", "f": "Télécharger depuis MediaFire",
		"i": "Scarica da MediaFire", "j": "MediaFire からダウンロード"},
	"pack_from_device": {"a": "تحميل من جهازك", "s": "Cargar desde tu dispositivo", "e": "Load from your device", "g": "Von deinem Gerät laden", "f": "Charger depuis ton appareil", "i": "Carica dal tuo dispositivo", "j": "端末から読み込む"},
	"pack_from_drive": {"a": "تحميل من جوجل درايف", "s": "Cargar desde Google Drive", "e": "Load from Google Drive", "g": "Von Google Drive laden", "f": "Charger depuis Google Drive", "i": "Carica da Google Drive", "j": "Google ドライブから読み込む"},
	"pack_btn_channel": {"a": "قناة تليجرام", "s": "Canal de Telegram", "e": "Telegram channel", "g": "Telegram-Kanal", "f": "Canal Telegram", "i": "Canale Telegram", "j": "Telegram チャンネル"},
	"pack_btn_how": {"a": "كيفية التشغيل", "s": "Cómo se usa", "e": "How to run it", "g": "So wird es ausgeführt", "f": "Comment l’utiliser", "i": "Come si usa", "j": "使い方"},
	"pack_how_steps": {
		"a": "١. نزّل الملف من قناة تيليجرام أو من أي موقع آخر مثل ميديا فاير\n٢. إذا نزّلته من تيليجرام فستجده في مجلد Download ثم مجلد Telegram\n٣. إذا نزّلته من ميديا فاير أو من أي موقع آخر فستجده في مجلد Download فقط\n٤. ارجع إلى هنا واضغط الزر بالأسفل، ثم اختر الملف من المجلد الذي نزل فيه",
		"s": "1. Descarga el archivo del canal de Telegram o de otro sitio como MediaFire.\n2. Si lo descargas de Telegram lo encontrarás en la carpeta Download y luego en la carpeta Telegram.\n3. Si lo descargas de MediaFire o de otro sitio lo encontrarás sólo en la carpeta Download.\n4. Vuelve aquí, pulsa el botón de abajo y elige el archivo de la carpeta en la que se descargó.",
		"e": "1. Download the file from the Telegram channel or from another site such as MediaFire.\n2. If you download it from Telegram you will find it in the Download folder, then the Telegram folder.\n3. If you download it from MediaFire or another site you will find it in the Download folder only.\n4. Come back here, press the button below and pick the file from the folder it was downloaded into.",
		"g": "1. Lade die Datei im Telegram-Kanal oder auf einer anderen Seite wie MediaFire herunter.\n2. Von Telegram geladen findest du sie im Ordner Download und darin im Ordner Telegram.\n3. Von MediaFire oder einer anderen Seite geladen findest du sie nur im Ordner Download.\n4. Komm hierher zurück, drücke die Schaltfläche unten und wähle die Datei aus dem Ordner, in den sie geladen wurde.",
		"f": "1. Télécharge le fichier depuis le canal Telegram ou depuis un autre site comme MediaFire.\n2. Téléchargé depuis Telegram, tu le trouveras dans le dossier Download puis le dossier Telegram.\n3. Téléchargé depuis MediaFire ou un autre site, tu le trouveras dans le dossier Download seulement.\n4. Reviens ici, appuie sur le bouton du bas et choisis le fichier dans le dossier où il a été téléchargé.",
		"i": "1. Scarica il file dal canale Telegram o da un altro sito come MediaFire.\n2. Se lo scarichi da Telegram lo trovi nella cartella Download e poi nella cartella Telegram.\n3. Se lo scarichi da MediaFire o da un altro sito lo trovi solo nella cartella Download.\n4. Torna qui, premi il pulsante in basso e scegli il file dalla cartella in cui è stato scaricato.",
		"j": "1. ファイルは Telegram チャンネルか MediaFire などのサイトからダウンロードします。\n2. Telegram からダウンロードした場合は Download フォルダー、次に Telegram フォルダーにあります。\n3. MediaFire などのサイトからダウンロードした場合は Download フォルダーにだけあります。\n4. ここに戻り、下のボタンを押して、ダウンロードしたフォルダーからファイルを選びます。"},
	"pack_choose": {"a": "اختيار حزمة الموارد (.pck)", "s": "Seleccionar paquete .pck", "e": "Select .pck resource pack", "g": ".pck-Ressourcenpaket auswählen", "f": "Sélectionner le pack .pck", "i": "Seleziona il pacchetto .pck", "j": ".pck リソースパックを選択"},
	"pack_filter": {"a": "موارد اللعبة", "s": "Recursos del juego", "e": "Game resources", "g": "Spielressourcen", "f": "Ressources du jeu", "i": "Risorse del gioco", "j": "ゲームリソース"},
	"pack_cancelled": {
		"a": "تم إلغاء الاختيار. يمكنك المحاولة مرة أخرى في أي وقت.",
		"s": "Selección cancelada. Puedes intentarlo cuando quieras.", "e": "Selection cancelled. You can try again whenever you want.",
		"g": "Auswahl abgebrochen. Du kannst es jederzeit erneut versuchen.", "f": "Sélection annulée. Tu peux réessayer quand tu veux.",
		"i": "Selezione annullata. Puoi riprovare quando vuoi.", "j": "選択をキャンセルしました。いつでもやり直せます。"},
	"pack_copying": {
		"a": "جارٍ نسخ الموارد والتحقق منها…",
		"s": "Copiando y comprobando tus recursos…", "e": "Copying and checking your resources…",
		"g": "Deine Ressourcen werden kopiert und geprüft…", "f": "Copie et vérification de tes ressources…",
		"i": "Copia e verifica delle tue risorse…", "j": "リソースをコピーして確認しています…"},
	"pack_ready": {"a": "الموارد جاهزة.", "s": "Recursos listos.", "e": "Resources ready.", "g": "Ressourcen bereit.", "f": "Ressources prêtes.", "i": "Risorse pronte.", "j": "リソースの準備ができました。"},
	"pack_engine": {
		"a": "الحزمة تفتقد بيانات محرك المبارزة للعبة \u200e%s\u200e. أنشئ ملف .pck جديداً من إصدار الكمبيوتر بعد استيراد اللعبة من ملف ISO أو التثبيت الأصلي.",
		"s": "El paquete no incluye los datos del motor de duelo de %s. Vuelve a crear el .pck con la versión actual del launcher de PC, importando ese juego desde su ISO o instalación original.",
		"e": "The pack is missing the %s duel engine data. Create the .pck again with the current PC launcher, importing that game from its original ISO or installation.",
		"g": "Dem Paket fehlen die Duell-Engine-Daten von %s. Erstelle die .pck erneut mit dem aktuellen PC-Launcher und importiere das Spiel aus seiner originalen ISO oder Installation.",
		"f": "Le pack ne contient pas les données du moteur de duel de %s. Recrée le .pck avec la version actuelle du lanceur PC, en important ce jeu depuis son ISO ou son installation d’origine.",
		"i": "Il pacchetto non include i dati del motore di duello di %s. Crea di nuovo il .pck con la versione attuale del launcher per PC, importando il gioco dalla sua ISO o installazione originale.",
		"j": "パックに %s のデュエルエンジンのデータがありません。現在の PC ランチャーで、そのゲームを元の ISO またはインストールから取り込み、.pck を作り直してください。"},
	"pack_invalid": {
		"a": "هذا الملف ليس حزمة موارد صالحة. أنشئ حزمة جديدة من مشغّل الكمبيوتر.",
		"s": "Ese archivo no es un paquete de recursos válido. Crea uno nuevo desde el launcher de PC.",
		"e": "That file is not a valid game resource pack. Create a new one with the PC launcher.",
		"g": "Diese Datei ist kein gültiges Ressourcenpaket. Erstelle ein neues mit dem PC-Launcher.",
		"f": "Ce fichier n’est pas un pack de ressources valide. Crée-en un nouveau avec le lanceur PC.",
		"i": "Questo file non è un pacchetto di risorse valido. Creane uno nuovo con il launcher per PC.",
		"j": "このファイルは有効なリソースパックではありません。PC のランチャーで新しく作成してください。"},
	"pack_installed": {
		"a": "يوجد بالفعل حزمة موارد محفوظة. أغلق التطبيق وأعد فتحه لتحميلها.",
		"s": "Ya hay un paquete de recursos guardado. Cierra y abre la aplicación para cargarlo.",
		"e": "A resource pack is already saved. Close and reopen the app to load it.",
		"g": "Ein Ressourcenpaket ist bereits gespeichert. Schließe die App und öffne sie erneut, um es zu laden.",
		"f": "Un pack de ressources est déjà enregistré. Ferme puis rouvre l’application pour le charger.",
		"i": "C'è già un pacchetto di risorse salvato. Chiudi e riapri l'app per caricarlo.",
		"j": "リソースパックは既に保存されています。読み込むにはアプリを閉じて開き直してください。"},
	"pack_replace_title": {"a": "استيراد ملف .pck آخر", "s": "Importar otro .pck", "e": "Import another .pck", "g": "Weitere .pck importieren", "f": "Importer un autre .pck", "i": "Importa un altro .pck", "j": "別の .pck を読み込む"},
	"pack_replace_instructions": {
		"a": "لإضافة ألعاب، أنشئ ملف .pck جديداً من مشغّل الكمبيوتر يحتوي على كل الألعاب المطلوبة (مثل يوغي وكايبا)، وانسخه إلى هذا الجهاز ثم اختره هنا.\n\nسيتم استبدال الموارد الحالية مع الاحتفاظ بملفات الحفظ والإعدادات.",
		"s": "Para añadir juegos, crea en el launcher de PC un .pck nuevo con todos los juegos que quieras (por ejemplo Yugi y Kaiba), cópialo a este dispositivo y selecciónalo aquí.\n\nSustituye a los recursos actuales. Tus partidas y ajustes se conservan.",
		"e": "To add games, use the PC launcher to create a new .pck with every game you want (for example Yugi and Kaiba), copy it to this device and select it here.\n\nIt replaces the current resources. Your saved games and settings are kept.",
		"g": "Um Spiele hinzuzufügen, erstelle im PC-Launcher eine neue .pck mit allen gewünschten Spielen (zum Beispiel Yugi und Kaiba), kopiere sie auf dieses Gerät und wähle sie hier aus.\n\nSie ersetzt die aktuellen Ressourcen. Spielstände und Einstellungen bleiben erhalten.",
		"f": "Pour ajouter des jeux, crée dans le lanceur PC un nouveau .pck avec tous les jeux voulus (par exemple Yugi et Kaiba), copie-le sur cet appareil et sélectionne-le ici.\n\nIl remplace les ressources actuelles. Tes sauvegardes et réglages sont conservés.",
		"i": "Per aggiungere giochi, crea nel launcher per PC un nuovo .pck con tutti i giochi che vuoi (per esempio Yugi e Kaiba), copialo su questo dispositivo e selezionalo qui.\n\nSostituisce le risorse attuali. Salvataggi e impostazioni vengono conservati.",
		"j": "ゲームを追加するには、PC ランチャーで追加したいゲームをすべて含む新しい .pck（例：遊戯と海馬）を作成し、この端末にコピーしてここで選択してください。\n\n現在のリソースと置き換わります。セーブデータと設定は保持されます。"},
	"pack_replaced": {
		"a": "تم استبدال الموارد. أغلق التطبيق بالكامل وأعد فتحه لتحميلها.",
		"s": "Recursos sustituidos. Cierra la aplicación por completo y vuelve a abrirla para cargarlos.",
		"e": "Resources replaced. Close the app completely and reopen it to load them.",
		"g": "Ressourcen ersetzt. Schließe die App vollständig und öffne sie erneut, um sie zu laden.",
		"f": "Ressources remplacées. Ferme complètement l’application puis rouvre-la pour les charger.",
		"i": "Risorse sostituite. Chiudi completamente l'app e riaprila per caricarle.",
		"j": "リソースを置き換えました。読み込むにはアプリを完全に閉じてから開き直してください。"},
	"pack_back": {"a": "رجوع", "s": "Volver", "e": "Back", "g": "Zurück", "f": "Retour", "i": "Indietro", "j": "戻る"},
	"pack_copy_failed": {
		"a": "تعذر نسخ الملف. تحقق من المساحة المتاحة وحاول اختياره مجدداً.",
		"s": "No se pudo copiar el archivo. Comprueba el espacio disponible y vuelve a seleccionarlo.",
		"e": "The file could not be copied. Check available storage and select it again.",
		"g": "Die Datei konnte nicht kopiert werden. Prüfe den freien Speicher und wähle sie erneut aus.",
		"f": "Impossible de copier le fichier. Vérifie l’espace disponible et sélectionne-le à nouveau.",
		"i": "Impossibile copiare il file. Controlla lo spazio disponibile e selezionalo di nuovo.",
		"j": "ファイルをコピーできませんでした。空き容量を確認して、もう一度選んでください。"},
}

## Android has no launcher selection yet when the pack is imported: follow the device locale.
const LOCALES := {"ar": "a", "es": "s", "en": "e", "de": "g", "fr": "f", "it": "i", "ja": "j"}


static func text(key: String, lang: String) -> String:
	var entry: Dictionary = TEXT[key]
	return str(entry.get(lang, entry["e"]))


static func device_language() -> String:
	if OS.has_feature("mobile"):
		return "a"
	return str(LOCALES.get(OS.get_locale_language(), "e"))
