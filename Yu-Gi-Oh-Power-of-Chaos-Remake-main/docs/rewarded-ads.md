# Rewarded video ads (AdMob)

Rewarded ads only: a player chooses to watch a short video and gets one extra spin of the packs
wheel (عجلة المجموعات). There is no banner, no interstitial and no ad between duels, and nothing
plays an ad the player did not ask for.

**The build currently serves Google's TEST ads.** Both ids in the tree are Google's official demo
ids, not an account's. They cannot serve a live ad, cannot be charged to an advertiser and cannot
flag an AdMob account. The offer screen says so on its face ("إعلان تجريبي / Test Ad").

## What is where

| Piece | File |
| --- | --- |
| Plugin (Java, Godot plugin API v2): consent, SDK init, load/show, signals | `game/android/ads/java/com/powerofchaos/ads/RewardedAdsPlugin.java` |
| AdMob app id + the plugin's `org.godotengine.plugin.v2.*` meta-data | `game/android/ads/manifest_ads.xml` |
| SDK dependencies (`play-services-ads`, `user-messaging-platform`) | `game/android/ads/build_gradle_ads.gradle` |
| Godot side: finds the plugin, keeps one ad loaded, hands a paid-out ad to the reward | `game/autoload/rewarded_ads.gd` |
| **What an ad pays** - the only place it is decided | `game/core/rewarded_ad_reward.gd` |
| The offer screen | `game/scenes/launcher/rewarded_ad_offer.gd` |
| The menu button, in both launchers | `launcher.gd`, `launcher_android.gd` (`_open_rewarded_ad`) |
| How the spin is actually granted | `RewardModals.grant_sets_extra_spin()` in `game/scenes/launcher/reward_modals.gd` |
| Build wiring | `tools/android/build_apk.py` (`install_ads_plugin`), `tools/build_android.py`, `tools/build_windows.py`, `tools/prepare_public.py` |

## Going live: what the owner has to create

1. An AdMob account on his Google account.
2. The app registered in AdMob: platform **Android**, package **`com.powerofchaos.arabic.edition`**,
   and "not listed on a store" - the APK ships from GitHub, not from Play.
3. One ad unit of type **Rewarded**.
4. **Privacy & messaging → create a consent message.** The default is enough. Without it AdMob
   withholds ads in the EEA, the UK and Switzerland; other regions serve regardless. The plugin
   already runs Google's User Messaging Platform consent flow, so nothing else is needed.
5. Paste the two ids and build:
   - **app id** → `game/android/ads/manifest_ads.xml`, the `com.google.android.gms.ads.APPLICATION_ID` value.
   - **rewarded unit id** → `game/autoload/rewarded_ads.gd`, `REWARDED_UNIT_ID`.

**The app id needs a new build, not a patch.** The SDK reads it from the manifest before any game
code runs, and a patch only replaces `.pck` content. The unit id is game code and can ship either way.

## Why the Android export runs a gradle build

A Godot 4 Android plugin is native code (Java/Kotlin). The prebuilt-template export path ships a
finished APK and has nowhere to put a class, so `gradle_build/use_gradle_build=true` is set in the
Android preset. `build_apk.py` unpacks Godot's own `android_source.zip` - what the editor's
"Install Android Build Template" would copy into `res://android/build` - from the same SHA-512
verified export-templates archive the engine comes from, then adds the plugin class, the two
manifest entries and the two dependencies to it. The template is **not** committed: it is 214 MB,
most of it the two godot-lib `.aar` files, and a copy in git would be a second thing to keep in
step with the engine.

## How a spin is granted (measured, not guessed)

The packs wheel has no server and no "spins left" counter. The relay server has no wheel endpoint.
A spin is gated by one cooldown stamp: `_on_spin_pressed` refuses while
`sets_remaining_cooldown_sec() > 0`, and a spin writes `SaveData["sets_wheel"]["last_spin"]` and
mirrors it into the settings ConfigFile (`launcher/sets_wheel_last_spin`). The gate reads the larger
of the two.

So an extra spin goes through that same door: `grant_sets_extra_spin()` clears both stamps and the
existing gate then says ready. No second counter exists, so nothing can disagree about how many
spins are left, and the next real spin stamps the 2-hour cooldown again exactly as before.

`AD_SPINS_PER_DAY` (3) caps how many spins ads can buy per day. That number is ours, not his: the
wheel hands out whole ready-made decks, so an uncapped door is an economy hole. Set it to `0` for
no cap.

## Consent and audience

- Consent is Google's own UMP SDK (`user-messaging-platform`), which is the certified CMP AdMob
  requires. Order: consent information → form if required → SDK init → ad request. If the consent
  step fails (no message configured yet, no network), the SDK still initialises and ads are
  requested: outside the EEA/UK that is correct, and inside them AdMob withholds fill until a
  message exists. The failure mode is "no ad", never a crash or an ad served to someone who was
  never asked.
- `setMaxAdContentRating(G)` and no child-directed treatment are set in `startSdk`. If the app is
  ever marked child-directed in AdMob, that decision lives in the AdMob console.
- The APK is distributed outside Play, so Play's Families policy does not apply to it; AdMob's own
  policies do.

## Testing it on a phone

1. Install the build, open the menu, tap **شاهد إعلاناً** (Watch Ad).
2. The offer screen shows a "Test Ad" badge; tap **شاهد الإعلان**.
3. A test rewarded video plays. On completion the reward lands: the packs wheel is off cooldown, and
   the offer screen offers **اذهب إلى العجلة**.
4. If the ad fails to load, the offer screen says so and the reason is printed to logcat under the
   tag `PoCRewardedAds`.
