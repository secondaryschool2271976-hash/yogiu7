# Rendering this project in a sandbox (no display, fresh checkout)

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
2. Xvfb at the target size, then run the scene with the project's own screenshot args:

        Xvfb :99 -screen 0 540x960x24 &
        DISPLAY=:99 godot --path game --rendering-driver opengl3 --resolution 540x960 \
            res://tests/launcher_layout_shot.tscn -- \
            --shot=/tmp/out.png --size=540x960 --lang=a --wait=4

   The scene saves the PNG itself and exits. At 540x960 this takes about 11 seconds and writes a
   clean frame with zero script errors. Other size/lang combinations work the same way; `--lang=a`
   is Arabic, which is what the launcher needs to be judged in for this user.

3. For the real boot path instead of a test scene, run the project with no scene argument and grab
   the screen with `xwd` (see below). That frame carries the first-run dialog, which the test scene
   suppresses.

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
false defects because a string was read at 1x: a stylised version string read as a doubled label, and
a subtitle covered by an opaque dialog read as truncated. Crop before concluding.

## Diffing a before and after: measure the noise floor first

The launcher animates - the three game cards pulse on `sin(_time * 3.0)` - so two renders of the
SAME code are not identical. Measured here at 540x960, two consecutive runs of the unchanged tree:
8,146 pixels differ out of 518,400 (1.6%), and in the text band under the cards (y 460-520) 1,085 of
18,000.

That number is the floor. Anything at or below it is no change at all; anything meaningfully above it
in the band you care about is a real difference. Concretely, from the same session:

- a `clip_text = true` constraint that should change nothing: 7,952 full frame, 1,063 in the text band
  - below the floor, so it changed nothing visible.
- moving a status line 24 px down: 7,045 full frame but 1,516 in the text band - above the floor in
  the band, and the crop shows the two lines separated.

So count pixels with something exact and crop the band you changed:

    python3 -c "from PIL import Image, ImageChops; import numpy as np; \
      a=Image.open('before.png').convert('RGB'); b=Image.open('after.png').convert('RGB'); \
      print(int((np.array(ImageChops.difference(a,b)).sum(axis=2)>0).sum()))"

`magick compare -metric AE` prints a normalised figure in this build, not a pixel count: 23.8 on the
frame above was not 23.8 pixels. Use it only for a yes/no, and get the count from PIL.
