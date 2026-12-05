# The shipping data pack, and how to get it

The harness needs the original game data. It is downloaded, not exported, and it is not in the repo.

- Source the repo points at: `README.md` line 10 on main - https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file
- File: `YU_GI_OH_DATA.pck`, 307,552,788 bytes (293 MiB).
- The check is a byte count: `public/assets/aistudio/embedded_manifest_4796b3ea.json` carries `"total_bytes": 307552788`. There is no published sha256.
- A pack of 76,630,507 bytes is NOT this pack. Different export; do not measure on it.

## Get it

```bash
cd /downloads
curl -sL -A 'Mozilla/5.0' 'https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file' -o mf.html
U=$(grep -o 'https://download[0-9]*\.mediafire\.com[^"]*' mf.html | head -1)
curl -sL -A 'Mozilla/5.0' -C - -o YU_GI_OH_DATA.pck "$U"
stat -c %s YU_GI_OH_DATA.pck   # must print 307552788
```

## Extract it into a --data folder

It is a Godot resource pack, so it is mounted rather than unzipped. Put this next to the game project as `_extract.gd` and run it:

```gdscript
extends SceneTree
func _copy(p: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f in DirAccess.get_files_at(p):
		var b := FileAccess.get_file_as_bytes(p.path_join(f))
		var out := FileAccess.open(dst.path_join(f), FileAccess.WRITE)
		if out == null: continue
		out.store_buffer(b); out.close()
	for d in DirAccess.get_directories_at(p):
		_copy(p.path_join(d), dst.path_join(d))
func _init() -> void:
	print("mount=", ProjectSettings.load_resource_pack("/downloads/YU_GI_OH_DATA.pck", true))
	_copy("res://data", "/tmp/pckdata")
	quit()
```

```bash
cd <game dir>
godot --headless --path . --script res://_extract.gd
```

Result: `/tmp/pckdata`, about 313 MB, containing `common/bin/card_id.bin`, `card_intid.bin`, `card_prop.bin`, `card_pack.bin`, `common/duel/yugi_image.bin` (86,016 B), `common/duel/kaiba_image.bin` (86,016 B), `common/duel/joey_image.bin` (4,734,976 B), plus `color_keys.json`, `inventory.json`, `joey/`, `kaiba/`.

## Run a cell against it

```bash
# once per fresh worktree, or every autoload fails and you get thousands of script errors
godot --headless --editor --quit --path .

# cells that declare answers/list_picks need a display; headless short-circuits the pump and they fail as PUMP GAP
xvfb-run -a godot --path . res://tests/duel_harness/duel_harness.tscn -- \
    --data=/tmp/pckdata --scenarios=res://tests/duel_harness/<cell>.json [--game=yugi|kaiba|joey]
```

The harness prints the md5 it loaded for the mode image at startup (`GAME` and `ENGINE` lines). If those two disagree, the pack and the engine are not the same data.
