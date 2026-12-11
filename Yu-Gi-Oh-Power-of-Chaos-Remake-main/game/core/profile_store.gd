extends RefCounted
## Avatar choice and custom avatar pictures for the profile menu.
##
## Stored on disk under <PoC Data>/profile/, one entry per profile key: "local" while nobody is
## signed in, the server player id once an account is active. On disk is what makes the avatar
## survive a restart; nothing here lives only in memory.
##
## A picture picked from the device is copied in as PNG, cropped square and masked to a circle,
## so the drawing code never has to clip anything at run time.

const PRESET_COUNT := 8
const DIR_NAME := "profile"
const CFG_NAME := "profile.cfg"
const IMAGE_SIZE := 128

static var _cache := {}


## The key a profile is filed under. Signed out is the device profile.
static func key_for(player_id: String) -> String:
	var id := player_id.strip_edges()
	return id if id != "" else "local"


static func base_dir() -> String:
	if not is_instance_valid(Paths) or Paths.storage_error or Paths.storage_dir == "":
		return ""
	var dir: String = Paths.storage_dir.path_join(DIR_NAME)
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	return dir


static func cfg_path() -> String:
	var base := base_dir()
	return "" if base == "" else base.path_join(CFG_NAME)


static func image_path(player_id: String) -> String:
	var base := base_dir()
	return "" if base == "" else base.path_join(key_for(player_id) + ".png")


## Which built-in icon this profile has chosen. 0 when nothing was ever chosen.
static func preset(player_id: String) -> int:
	var path := cfg_path()
	if path == "":
		return 0
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return 0
	return clampi(int(cfg.get_value(key_for(player_id), "preset", 0)), 0, PRESET_COUNT - 1)


static func set_preset(player_id: String, index: int) -> void:
	var path := cfg_path()
	if path == "":
		return
	var cfg := ConfigFile.new()
	cfg.load(path)
	var key := key_for(player_id)
	cfg.set_value(key, "preset", clampi(index, 0, PRESET_COUNT - 1))
	cfg.set_value(key, "custom", false)
	cfg.save(path)
	# Picking an icon drops the picture, so the two choices cannot disagree.
	var picture := image_path(player_id)
	if picture != "" and FileAccess.file_exists(picture):
		DirAccess.remove_absolute(picture)
	_cache.erase(key)


static func has_custom(player_id: String) -> bool:
	var path := image_path(player_id)
	if path == "" or not FileAccess.file_exists(path):
		return false
	var cfg_file := cfg_path()
	if cfg_file == "":
		return false
	var cfg := ConfigFile.new()
	if cfg.load(cfg_file) != OK:
		return false
	return bool(cfg.get_value(key_for(player_id), "custom", false))


## Copies the picture at `source` in as this profile's avatar.
## Returns "" on success, otherwise the reason so the panel can tell the user.
##
## POR QUE BYTES Y NO LA RUTA: en Android el selector devuelve una URI content:// sin extension
## (SAF, Godot 4.6+, PR #112215) e Image.load elige el decodificador POR EL NOMBRE, asi que con esa
## ruta no abre nada; FileAccess si puede leer la URI, y de una corriente que no puede recorrer el
## tamano puede llegar como 0, que es por lo que _read_file_bytes lee por trozos cuando el tamano
## no es utilizable. No "simplificar" esto de vuelta a Image.load(source): rompe la importacion en
## el telefono y el mensaje que ve el jugador solo dice que la imagen no se pudo cargar.
##
## The picture is decoded from its BYTES, not from its name: the Android picker hands back whatever
## the gallery had (a .jfif, a name with no extension, a file whose extension does not match its
## content), and Image.load() refuses anything whose name does not look like a format it knows.
## Any size and any aspect are fine: the centre square is cropped and resized below.
static func save_custom(player_id: String, source: String) -> String:
	var image: Image = null
	var raw := PackedByteArray()
	if is_instance_valid(LauncherSettings):
		raw = LauncherSettings._read_file_bytes(source)
		image = LauncherSettings.decode_image_bytes(raw)
		if image == null or image.is_empty():
			image = LauncherSettings.load_image_from_any_path(source)
	else:
		image = Image.load_from_file(source)
	if image == null or image.is_empty():
		# HEIC/AVIF is what a phone camera writes by default and this engine has no decoder for it
		# (checked: the build exposes load_ png/jpg/webp/bmp/tga/svg/dds/exr/ktx only). Say that
		# instead of the generic "could not load", which reads to the player like a size problem.
		if is_instance_valid(LauncherSettings) and LauncherSettings._is_heif_or_avif(raw):
			return "heic"
		return "unreadable"
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var side := mini(image.get_width(), image.get_height())
	if side <= 0:
		return "unreadable"
	if image.get_width() != image.get_height():
		image = image.get_region(Rect2i((image.get_width() - side) / 2, (image.get_height() - side) / 2, side, side))
	image.resize(IMAGE_SIZE, IMAGE_SIZE, Image.INTERPOLATE_LANCZOS)
	_mask_circle(image)
	var target := image_path(player_id)
	if target == "" or image.save_png(target) != OK:
		return "unwritable"
	var path := cfg_path()
	if path != "":
		var cfg := ConfigFile.new()
		cfg.load(path)
		cfg.set_value(key_for(player_id), "custom", true)
		cfg.save(path)
	_cache.erase(key_for(player_id))
	return ""


static func _mask_circle(image: Image) -> void:
	var r := float(IMAGE_SIZE) * 0.5
	var centre := Vector2(r, r)
	for y in IMAGE_SIZE:
		for x in IMAGE_SIZE:
			var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(centre)
			if d <= r - 1.5:
				continue
			var col := image.get_pixel(x, y)
			col.a = 0.0 if d >= r else col.a * ((r - d) / 1.5)
			image.set_pixel(x, y, col)


## The picture the user picked, or null when the profile draws a built-in icon instead.
static func texture(player_id: String) -> Texture2D:
	var key := key_for(player_id)
	if _cache.has(key):
		return _cache[key]
	if not has_custom(key):
		return null
	var image := Image.new()
	if image.load(image_path(key)) != OK:
		return null
	var tex := ImageTexture.create_from_image(image)
	_cache[key] = tex
	return tex


static func forget(player_id: String) -> void:
	var path := image_path(player_id)
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var cfg_file := cfg_path()
	if cfg_file != "":
		var cfg := ConfigFile.new()
		if cfg.load(cfg_file) == OK:
			cfg.erase_section(key_for(player_id))
			cfg.save(cfg_file)
	_cache.erase(key_for(player_id))
