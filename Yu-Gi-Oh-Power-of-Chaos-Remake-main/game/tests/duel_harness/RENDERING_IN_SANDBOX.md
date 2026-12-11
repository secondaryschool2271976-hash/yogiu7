# Rendering this project in a sandbox (no physical display, fresh checkout)

Written 2026-12-11 by the Instinct UI/numbers task agent, after three lanes in one day either
could not render or rendered a blank frame. Every one of them was one import pass away from it.

## The one thing that makes the difference

    godot --headless --path game --import

Run it once on any fresh checkout, before any scene test. Without it the project has no
`.godot/global_script_class_cache.cfg`, so every `class_name` global (`BuildInfo`, `Layout`,
`ArabicDialogs`, ...) fails to resolve, the autoloads that use them fail to instantiate, and the
cascade takes `Game` with it. The window then never paints, and the log fills with

    SCRIPT ERROR: Invalid access to property or key '_screen_host' on a base object of type 'Nil'
        at: _process (res://autoload/platform_input.gd:155)

That message reads like a `_screen_host` bug. It is not: the base object in the exception is
`Game`, which does not exist. `_screen_host` itself is null by design on every non-duel screen and
is guarded at all eight read sites. 15,155 of those lines in 25 seconds is the symptom, not the cause.

## Rendering a frame

1. Import (above).
2. Xvfb IS a display. A scene renders under it with no `--headless` flag, which is the difference:

        Xvfb :99 -screen 0 540x960x24 &
        DISPLAY=:99 godot --path game --rendering-driver opengl3 --resolution 540x960 \
            res://tests/launcher_layout_shot.tscn -- \
            --shot=/tmp/out.png --size=540x960 --lang=a --wait=4

   At 540x960 this takes about 11 seconds and writes a clean frame with zero script errors.
   `--lang=a` is Arabic, which is what the launcher has to be judged in for this user.
3. The game itself also takes a data directory on the command line, which is the cheapest way to
   point a launcher, a duel and a harness cell at one unpacked pack:

        godot --path game ... -- --data=/tmp/data

   `Paths._resolve_data_dir()` returns `cmdline_value("data")` before it looks anywhere else
   (`autoload/paths.gd:48-51`). Without it, `has_data()` is false unless
   `<exe dir>/PoC Data/inventory.json` exists (`paths.gd:34-35`, `:23-27`), and a symlink into
   `res://` is ignored.

## The screenshot is not taken by the test scene

`autoload/debug.gd:146` prints `captura: <path>` and does the capture itself, on its own `--wait`
timer. A scene test that also has a `--shot=` argument can look like it owns the picture; it does
not. Anything a test does in `_process` after its own wait runs after or independently of the
capture, so a change there appears to have no effect at all.

Measured, four ways: dismissing a first-run dialog from `_process` before the report, from
`_process` immediately before `RenderingServer.frame_post_draw`, by forcing the layer invisible,
and by pressing the dialog's own button - all four left it in the frame. Doing the same call once
in `_ready`, right after `add_child(_menu)`, removed it. If a shot keeps showing something you
removed, check whether your removal runs before `debug.gd` fires.

## Screen capture: what works and what does not

- `xwd -root -silent -out /tmp/shot.xwd` works. This ImageMagick is built without the X11 and xwd
  delegates, so `convert shot.xwd out.png` fails; a 40-line pure-Python xwd-to-PNG converter handles
  it (24-bit ZPixmap, 4 bytes per pixel BGRX, `bytes_per_line` padding per row).
- `import -window root` does NOT work (no X11 delegate).
- `ffmpeg -f x11grab` does NOT work (x11grab not compiled in).
- Godot's own `--headless` cannot produce a frame: the dummy renderer has nothing to capture.

## Measuring a crop

    magick frame.png -crop WxH+X+Y +repage -resize 300% crop.png

Nearest-neighbour upscales are enough to settle glyph questions. Two of this project's own rows were
false defects because a string was read at 1x: a stylised version string read as a doubled label, a
subtitle covered by an opaque dialog read as truncated, and (2026-12-11) «عجلة الحظ» read as
«حجلة الحفظ» in a 2x crop. Crop, then read the SOURCE string before calling anything a typo.

## Diffing a before and after: measure the noise floor first

The launcher animates - the three game cards pulse on `sin(_time * 3.0)` - so two renders of the
SAME code are not identical. Measured here at 540x960, two consecutive runs of the unchanged tree:
8,146 pixels differ out of 518,400 (1.6%), and in the text band under the cards (y 460-520) 1,085 of
18,000.

That number is the floor. Anything at or below it is no change at all; anything meaningfully above it
in the band you care about is a real difference. Concretely, from the same session:

- a `clip_text = true` constraint that should change nothing: 7,952 full frame, 1,063 in the text band
  - below the floor, so it changed nothing visible.
- moving a status line 24 px down: 19,488 full frame with a pack loaded (3.8%), well above it.

Count pixels with something exact:

    python3 -c "from PIL import Image, ImageChops; import numpy as np; \
      a=Image.open('before.png').convert('RGB'); b=Image.open('after.png').convert('RGB'); \
      print(int((np.array(ImageChops.difference(a,b)).sum(axis=2)>0).sum()))"

`magick compare -metric AE` prints a normalised figure in this build, not a pixel count: 23.8 on a
frame was not 23.8 pixels. Use it only for a yes/no, and get the count from PIL.
