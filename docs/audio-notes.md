# Audio notes (volume sliders)

Status at build-line-94: music, character voices and effects are three buses
(Duel Music, Duel Voice, Effects, all under Master; Launcher Music feeds Duel Music)
with three launcher sliders, added in 6028ce1. See game/autoload/audio.gd.

- Card draw plays card_move.wav (duel_presentation.gd, mode "draw" becomes "move",
  sound table at ~line 1899). It is not a character voice, so it is on Effects.
- A slider can only lower a sound. Each file also has a native gain
  (common/audio_native.json, applied by Audio._db: v = own*level/127,
  dB = (v*10000/127 - 10000)/100, so 127 is 0 dB and the native path never goes above 0).
  The sliders never touch it. "A bit low" for one sound cannot be fixed by a slider;
  it needs a gain change for that file or a boost on the Effects bus.
- Two settings stores: LauncherSettings (bg_music_percent, voice_percent, sfx_percent)
  and Audio (launcher/music_volume, voice_volume, sfx_volume, 0..1). Audio wins at load
  (launcher_settings.gd reload_preferences). Duplicated state, left as is.
- Fixed: launcher music was attenuated twice (player volume_db from the slider
  amplitude, plus the bus). Now only the bus applies it.
