import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';

class AdService {
  static final AdService _instance = AdService._internal();

  factory AdService() => _instance;

  AdService._internal();

  InterstitialAd? _interstitialAd;
  bool _isAdLoaded = false;

  RewardedAd? _rewardedAd;
  bool _isRewardedLoaded = false;

  // 正式廣告 ID
  // iOS: ca-app-pub-5936164848570883/1632672443
  // Android 測試 ID（尚未設定正式 ID）: ca-app-pub-3940256099942544/1033173712
  final String _adUnitId = Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/1033173712' // TODO: 替換成 Android 正式廣告 ID
      : 'ca-app-pub-5936164848570883/1632672443';

  // Rewarded Ad ID
  // iOS 正式：ca-app-pub-5936164848570883/9458571700
  // Android 仍為 Google 測試 ID（待替換成正式）
  final String _rewardedAdUnitId = Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/5224354917' // Android test
      : 'ca-app-pub-5936164848570883/9458571700'; // iOS production

  // Banner Ad ID
  // iOS 正式：ca-app-pub-5936164848570883/9292821335
  // Android 仍為 Google 測試 ID（待替換成正式）
  String get bannerAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/6300978111' // Android test
      : 'ca-app-pub-5936164848570883/9292821335'; // iOS production

  Future<void> init() async {
    // iOS 14+ App Tracking Transparency — must run BEFORE MobileAds.initialize()
    // to get a usable IDFA. If we skip this, AdMob falls back to Limited Ad
    // Tracking and eCPM typically drops 30-50%.
    if (Platform.isIOS) {
      try {
        final status = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          // Tiny delay so the prompt shows AFTER the splash transition,
          // otherwise the OS swallows it.
          await Future.delayed(const Duration(milliseconds: 200));
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      } catch (e) {
        debugPrint('[AdService] ATT request failed: $e');
      }
    }

    await MobileAds.instance.initialize();
    _loadInterstitial();
    _loadRewarded();
  }

  void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (Ad ad) {
          debugPrint('$ad loaded.');
          _interstitialAd = ad as InterstitialAd;
          _isAdLoaded = true;
          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (Ad ad) {
              debugPrint('$ad onAdDismissedFullScreenContent.');
              ad.dispose();
              _loadInterstitial(); // Preload the next one
            },
            onAdFailedToShowFullScreenContent: (Ad ad, AdError error) {
              debugPrint('$ad onAdFailedToShowFullScreenContent: $error');
              ad.dispose();
              _loadInterstitial();
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('InterstitialAd failed to load: $error');
          _isAdLoaded = false;
        },
      ),
    );
  }

  Future<void> showInterstitial() async {
    if (_isAdLoaded && _interstitialAd != null) {
      // Capture & null the field BEFORE awaiting so that if show() throws,
      // we don't end up with a stale "loaded" flag pointing at a dead ad.
      final ad = _interstitialAd!;
      _isAdLoaded = false;
      _interstitialAd = null;
      try {
        await ad.show();
      } catch (e) {
        debugPrint('Interstitial show failed: $e');
        _loadInterstitial();
      }
    } else {
      debugPrint('Interstitial ad not ready yet.');
      if (!_isAdLoaded) _loadInterstitial();
    }
  }

  // ─── Rewarded Ad ───────────────────────────────────────────────────────────

  void _loadRewarded() {
    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          debugPrint('RewardedAd loaded.');
          _rewardedAd = ad;
          _isRewardedLoaded = true;
          _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (Ad ad) {
              ad.dispose();
              _loadRewarded();
            },
            onAdFailedToShowFullScreenContent: (Ad ad, AdError error) {
              debugPrint('RewardedAd failed to show: $error');
              ad.dispose();
              _loadRewarded();
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('RewardedAd failed to load: $error');
          _isRewardedLoaded = false;
          _rewardedAd = null;
        },
      ),
    );
  }

  bool get isRewardedReady => _isRewardedLoaded && _rewardedAd != null;

  /// Returns true if the user watched the full ad and earned the reward.
  /// Waits for the ad to be dismissed before returning — `show()` alone
  /// resolves once the ad is *presented*, not when the user closes it.
  Future<bool> showRewardedAd() async {
    if (!isRewardedReady) {
      debugPrint('RewardedAd not ready.');
      if (!_isRewardedLoaded) _loadRewarded();
      return false;
    }

    final completer = Completer<bool>();
    bool earned = false;

    // Override the callback set in _loadRewarded so we can signal completion.
    // Capture the ad reference locally — if show() throws or the callback
    // fires before _rewardedAd is nulled, we still dispose the correct ad.
    final ad = _rewardedAd!;
    _isRewardedLoaded = false;
    _rewardedAd = null;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (Ad ad) {
        ad.dispose();
        _loadRewarded();
        if (!completer.isCompleted) completer.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (Ad ad, AdError error) {
        debugPrint('RewardedAd failed to show: $error');
        ad.dispose();
        _loadRewarded();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (AdWithoutView _, RewardItem reward) {
          debugPrint('User earned reward: ${reward.amount} ${reward.type}');
          earned = true;
        },
      );
    } catch (e) {
      // show() itself failed — neither dismiss nor fail callback may fire,
      // and without a fallback we'd leave callers awaiting forever.
      debugPrint('Rewarded show threw: $e');
      try {
        ad.dispose();
      } catch (_) {}
      _loadRewarded();
      if (!completer.isCompleted) completer.complete(false);
    }

    // Defensive timeout: if AdMob never fires either callback (rare SDK
    // hangs reported in the wild), don't strand the caller's quota-grant UI.
    return completer.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () {
        debugPrint('RewardedAd completer timeout — defaulting to earned=$earned');
        return earned;
      },
    );
  }
}
