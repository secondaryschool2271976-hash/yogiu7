# Third-party notices

## Audio conversion

The Windows converter uses SoundFile 0.13.1 (BSD-3-Clause), CFFI (MIT) and
libsndfile 1.2.2 (LGPL-2.1-or-later), including Vorbis/OGG codec components.
The packaged launcher's Licenses folder includes their notices, the matching
libsndfile 1.2.2 source archive and the Xiph codec copyright notices.

Sources: https://github.com/bastibe/python-soundfile/tree/0.13.1,
https://github.com/libsndfile/libsndfile/tree/1.2.2,
https://github.com/xiph/vorbis/tree/v1.3.7,
https://github.com/xiph/ogg/tree/v1.3.5.

## Android tools downloaded by the launcher

The optional APK builder prepares tools in `PoC Data/android/tools/`, separate
from game resources. Downloads are from the official upstream releases and
verified against pinned SHA-256 hashes. Tool archives are removed after extraction;
their bundled notices and license files remain with the installed tools.

- Godot 4.7.2 and matching export templates: MIT and upstream third-party notices.
  https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable
- Eclipse Temurin OpenJDK 21: GPLv2 with Classpath Exception and bundled notices.
  https://adoptium.net/about/ and https://openjdk.org/legal/gplv2+ce.html
- Google Android SDK Build Tools 35.0.1 and Platform Tools 37.0.1: Android SDK
  license and included notices. The launcher links the terms and requires acceptance
  before initial setup: https://developer.android.com/studio/terms

No developer signing key is distributed. A persistent debug key is generated
locally in `PoC Data/android/signing/` for the user's own builds.

## Feather icons

The SVG icons embedded in game/scenes/launcher/launcher_controls.gd are based on
Feather (volume-2, volume-x, settings, x, check).
Upstream: https://github.com/feathericons/feather
License source: https://github.com/feathericons/feather/blob/main/LICENSE

The following license applies only to those icons, not to the rest of this project.

The MIT License (MIT)

Copyright (c) 2013-2023 Cole Bemis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Field background photos (Wikimedia Commons photos, darkened and fitted into the Joey board)

- 2846 Necrovalley: https://commons.wikimedia.org/wiki/File:Thebes,_Luxor,_Egypt,_Valley_of_the_Kings_from_above.jpg | CC BY 4.0 | Vyacheslav Argenberg
- 2576 Fallen Paradise: https://commons.wikimedia.org/wiki/File:Sky_Forest_Clouds.jpg | CC0 | unknown author
- 2577 Fallen Paradise of the Sacred Beasts: https://commons.wikimedia.org/wiki/File:Sunset_sky_water.jpg | CC0 | unknown author
- 2645 Skyscraper: https://commons.wikimedia.org/wiki/File:Dubai_skyscrapers_at_night_2011.jpg | CC0 | Michaelbibin from Pixabay
- 2646 Skyscraper 2 - Hero City: https://commons.wikimedia.org/wiki/File:Skyscrapers_and_traffic_in_city_(Unsplash).jpg | CC0 | Alexander Pidgeon is400o
- 2680 Wedju Temple: https://commons.wikimedia.org/wiki/File:Temple_of_Edfu,_Columns,_Egypt.jpg | CC BY 4.0 | Vyacheslav Argenberg
- 2697 A Legendary Ocean: https://commons.wikimedia.org/wiki/File:Great_Barrier_Reef_011_(5441015088).jpg | CC BY 2.0 | Steve Evans from Citizen o
- 2760 Array of Revealing Light: https://commons.wikimedia.org/wiki/File:Light_rays_through_storm_clouds_(M%C3%A1laga,_Mar_2026).jpg | CC BY 4.0 | Alan Grant
- 3078 Pandemonium: https://commons.wikimedia.org/wiki/File:Lightning_in_Christmas_Valley_(48056367752).jpg | Public domain | BLM Oregon & Washington
- 2619 Mound of the Bound Creator: https://commons.wikimedia.org/wiki/File:Mysterious_ancient_mound,_Nangarhar_-g.jpg | CC BY 2.0 | Todd Huffman from Phoenix,

## Droid Sans Fallback, Japanese subset

`game/assets/fonts/DroidSansFallback-ja-subset.ttf` is a derived work of Droid Sans Fallback
(Apache License 2.0), subset to the Japanese codepoints listed in `game/assets/fonts/ja-corpus.txt`,
which the generator rebuilds from the project's own Japanese strings. It is used only as a fallback: DejaVu Sans draws every character it has, and this
file is consulted for kana and kanji that DejaVu lacks.

- Upstream: the Android Open Source Project,
  https://android.googlesource.com/platform/frameworks/base/+/master/data/fonts/
- The full face the subset is cut from is `DroidSansFallbackFull.ttf`; it is NOT distributed with
  this build and stays on the build machine, but the notice covers it too because the subset is a
  derived work of it. The earlier line here named `DroidSansFallback.ttf`, which is not the file the
  generator consumes.
- Copyright (C) 2006, 2007, 2008, 2009, 2010 Google Inc. Droid is a trademark of Google Inc.
- License: Apache License 2.0, https://www.apache.org/licenses/LICENSE-2.0 - the complete text is in
  `game/assets/fonts/DroidSansFallback-LICENSE.txt` and is also inlined in the in-build notices
  (`game/scenes/launcher/third_party_notices.gd`), which is the copy a player actually sees.
- Regenerate: `python3 tools/subset_ja_font.py --source <full DroidSansFallbackFull.ttf>`
  The selection rule lives in that script's header.


## Duel sticker sounds

- `sticker-14.ogg`: [13. Slow clap sfx.wav](https://freesound.org/people/RAMON850/sounds/661707/) by RAMON850, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- `sticker-27.ogg`: [comical bite and chew](https://freesound.org/people/watsnick/sounds/423479/) by watsnick, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The supplied Oggs are edited excerpts (trimmed, faded, mixed to mono, resampled and level-normalized); they are shipped as supplied.
