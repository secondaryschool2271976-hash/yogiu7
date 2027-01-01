package com.powerofchaos.ads;

import android.app.Activity;
import android.util.Log;

import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.OnUserEarnedRewardListener;
import com.google.android.gms.ads.RequestConfiguration;
import com.google.android.gms.ads.initialization.InitializationStatus;
import com.google.android.gms.ads.initialization.OnInitializationCompleteListener;
import com.google.android.gms.ads.rewarded.RewardItem;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;
import com.google.android.ump.ConsentForm;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.FormError;
import com.google.android.ump.UserMessagingPlatform;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;

import java.util.Arrays;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Rewarded video ads for the Android build, as a Godot 4 Android plugin (plugin API v2).
 *
 * REWARDED ONLY. This class loads and shows one rewarded ad and nothing else: no banner, no
 * interstitial, no ad between duels. A player taps something, chooses to watch, and the reward
 * arrives through the {@code ad_earned} signal. Nothing here plays an ad on its own.
 *
 * TEST ADS, NOT REAL ONES. The unit id is passed in from GDScript, and the game passes Google's
 * official rewarded demo unit (see autoload/rewarded_ads.gd). The AdMob app id in the manifest is
 * Google's demo app id too (game/android/ads/manifest_ads.xml). Until the owner creates his own
 * AdMob app and unit, this serves test ads only - which is exactly what a first build wants,
 * because tapping a test ad cannot be charged to an advertiser and cannot flag the account.
 *
 * CONSENT. Google requires a consent step before ads in the EEA, the UK and Switzerland, and its
 * own certified CMP for AdMob is the User Messaging Platform SDK used below. The order is the one
 * Google documents: ask for consent information, show the form if one is required, and only then
 * initialise the SDK and request an ad. If the consent step fails (no message configured in the
 * AdMob console yet, no network, an older device) the plugin still initialises the SDK and serves
 * ads: outside those regions consent is not required, and inside them AdMob itself withholds fill
 * until a consent message exists. That is the honest failure mode - no ad - rather than a crash or
 * an ad served to someone who was never asked.
 *
 * THREADS. Every public method runs on the UI thread; the SDK callbacks arrive there too; the
 * signals are emitted with GodotPlugin.emitSignal, which defers onto the main loop, so GDScript
 * handlers never run on an SDK thread.
 */
public class RewardedAdsPlugin extends GodotPlugin {
    private static final String TAG = "PoCRewardedAds";

    /** Must match the suffix of the meta-data name in manifest_ads.xml ("org.godotengine.plugin.v2.RewardedAds"). */
    public static final String PLUGIN_NAME = "RewardedAds";

    private final Object lock = new Object();
    private RewardedAd rewardedAd;
    private String unitId = "";
    private boolean initializing;
    private boolean sdkReady;
    private boolean loading;

    public RewardedAdsPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return PLUGIN_NAME;
    }

    @Override
    public List<String> getPluginMethods() {
        return Arrays.asList("initialize", "load_ad", "show_ad", "is_ready", "is_sdk_ready");
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("sdk_ready"));
        signals.add(new SignalInfo("consent_finished", Boolean.class));
        signals.add(new SignalInfo("ad_loaded"));
        signals.add(new SignalInfo("ad_failed", String.class));
        signals.add(new SignalInfo("ad_shown"));
        signals.add(new SignalInfo("ad_dismissed"));
        signals.add(new SignalInfo("ad_earned", Integer.class, String.class));
        return signals;
    }

    /** Start consent + SDK initialisation. Safe to call more than once; only the first call does work. */
    public void initialize() {
        runOnUiThread(() -> {
            synchronized (lock) {
                if (initializing || sdkReady) {
                    return;
                }
                initializing = true;
            }
            Activity activity = getActivity();
            if (activity == null) {
                initializing = false;
                emitSignal("ad_failed", "no activity");
                return;
            }
            ConsentRequestParameters params = new ConsentRequestParameters.Builder()
                    .setTagForUnderAgeOfConsent(false)
                    .build();
            ConsentInformation consent = UserMessagingPlatform.getConsentInformation(activity);
            consent.requestConsentInfoUpdate(activity, params,
                    () -> showConsentFormIfRequired(activity),
                    (FormError error) -> {
                        Log.w(TAG, "consent info update failed: " + describe(error));
                        startSdk(activity);
                    });
        });
    }

    private void showConsentFormIfRequired(Activity activity) {
        UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity, (FormError error) -> {
            if (error != null) {
                Log.w(TAG, "consent form not shown: " + describe(error));
            }
            boolean canRequestAds = UserMessagingPlatform.getConsentInformation(activity).canRequestAds();
            emitSignal("consent_finished", canRequestAds);
            startSdk(activity);
        });
    }

    private void startSdk(Activity activity) {
        MobileAds.setRequestConfiguration(new RequestConfiguration.Builder()
                // A general-audience card game: nothing above a G rating, and no child-directed
                // treatment is claimed here. If the owner ever marks the app child-directed in the
                // AdMob console, that decision lives there, not in this line.
                .setMaxAdContentRating(RequestConfiguration.MAX_AD_CONTENT_RATING_G)
                .setTagForUnderAgeOfConsent(RequestConfiguration.TAG_FOR_UNDER_AGE_OF_CONSENT_UNSPECIFIED)
                .setTagForChildDirectedTreatment(RequestConfiguration.TAG_FOR_CHILD_DIRECTED_TREATMENT_UNSPECIFIED)
                .build());
        MobileAds.initialize(activity, new OnInitializationCompleteListener() {
            @Override
            public void onInitializationComplete(InitializationStatus status) {
                synchronized (lock) {
                    sdkReady = true;
                    initializing = false;
                }
                Log.i(TAG, "Mobile Ads SDK ready");
                emitSignal("sdk_ready");
                String pending;
                synchronized (lock) {
                    pending = unitId;
                }
                if (!pending.isEmpty()) {
                    loadInternal(pending);
                }
            }
        });
    }

    /** Load one rewarded ad for `adUnitId`. Called by GDScript; remembers the id until the SDK is ready. */
    public void load_ad(String adUnitId) {
        if (adUnitId == null || adUnitId.trim().isEmpty()) {
            emitSignal("ad_failed", "empty ad unit id");
            return;
        }
        synchronized (lock) {
            unitId = adUnitId.trim();
        }
        runOnUiThread(() -> {
            boolean ready;
            synchronized (lock) {
                ready = sdkReady;
            }
            if (!ready) {
                initialize();
                return;
            }
            loadInternal(adUnitId.trim());
        });
    }

    private void loadInternal(String adUnitId) {
        synchronized (lock) {
            if (loading || rewardedAd != null) {
                return;
            }
            loading = true;
        }
        Activity activity = getActivity();
        if (activity == null) {
            synchronized (lock) {
                loading = false;
            }
            emitSignal("ad_failed", "no activity");
            return;
        }
        RewardedAd.load(activity, adUnitId, new AdRequest.Builder().build(),
                new RewardedAdLoadCallback() {
                    @Override
                    public void onAdLoaded(RewardedAd ad) {
                        synchronized (lock) {
                            rewardedAd = ad;
                            loading = false;
                        }
                        ad.setFullScreenContentCallback(fullScreenCallback());
                        Log.i(TAG, "rewarded ad loaded");
                        emitSignal("ad_loaded");
                    }

                    @Override
                    public void onAdFailedToLoad(LoadAdError error) {
                        synchronized (lock) {
                            rewardedAd = null;
                            loading = false;
                        }
                        Log.w(TAG, "rewarded ad failed to load: " + error);
                        emitSignal("ad_failed", error.getMessage() == null ? "load failed" : error.getMessage());
                    }
                });
    }

    /** Show the loaded ad. Returns false (and emits ad_failed) when nothing is loaded. */
    public boolean show_ad() {
        RewardedAd ad;
        synchronized (lock) {
            ad = rewardedAd;
        }
        Activity activity = getActivity();
        if (ad == null) {
            emitSignal("ad_failed", "not loaded");
            return false;
        }
        if (activity == null) {
            emitSignal("ad_failed", "no activity");
            return false;
        }
        final RewardedAd toShow = ad;
        runOnUiThread(() -> {
            synchronized (lock) {
                // One ad, one show: the reference is cleared before the call so a second tap
                // cannot show the same instance twice.
                if (rewardedAd != toShow) {
                    return;
                }
                rewardedAd = null;
            }
            toShow.show(activity, new OnUserEarnedRewardListener() {
                @Override
                public void onUserEarnedReward(RewardItem rewardItem) {
                    int amount = rewardItem == null ? 1 : rewardItem.getAmount();
                    String type = rewardItem == null ? "" : rewardItem.getType();
                    Log.i(TAG, "reward earned: " + amount + " " + type);
                    emitSignal("ad_earned", amount, type);
                }
            });
        });
        return true;
    }

    /** True when an ad is loaded and can be shown right now. */
    public boolean is_ready() {
        synchronized (lock) {
            return rewardedAd != null;
        }
    }

    public boolean is_sdk_ready() {
        synchronized (lock) {
            return sdkReady;
        }
    }

    private FullScreenContentCallback fullScreenCallback() {
        return new FullScreenContentCallback() {
            @Override
            public void onAdShowedFullScreenContent() {
                emitSignal("ad_shown");
            }

            @Override
            public void onAdDismissedFullScreenContent() {
                emitSignal("ad_dismissed");
                reloadLastUnit();
            }

            @Override
            public void onAdFailedToShowFullScreenContent(AdError error) {
                emitSignal("ad_failed", error == null ? "show failed" : error.getMessage());
                reloadLastUnit();
            }
        };
    }

    /** The next ad is fetched straight away, so the second tap does not wait for a download. */
    private void reloadLastUnit() {
        String last;
        synchronized (lock) {
            last = unitId;
        }
        if (!last.isEmpty()) {
            loadInternal(last);
        }
    }

    private static String describe(FormError error) {
        return error == null ? "unknown" : (error.getErrorCode() + ": " + error.getMessage());
    }
}
