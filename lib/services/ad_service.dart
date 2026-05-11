import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  static final AdService _instance = AdService._internal();

  factory AdService() => _instance;

  AdService._internal();

  InterstitialAd? _interstitialAd;
  bool _isAdLoaded = false;
  
  // 正式廣告 ID
  // iOS: ca-app-pub-5936164848570883/1632672443
  // Android 測試 ID（尚未設定正式 ID）: ca-app-pub-3940256099942544/1033173712
  final String _adUnitId = Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/1033173712' // TODO: 替換成 Android 正式廣告 ID
      : 'ca-app-pub-5936164848570883/1632672443';

  Future<void> init() async {
    await MobileAds.instance.initialize();
    _loadInterstitial();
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
      await _interstitialAd!.show();
      _isAdLoaded = false; // Reset until next load
      _interstitialAd = null;
    } else {
      debugPrint('Interstitial ad not ready yet.');
      // Optionally try to load one for next time if it failed before
      if (!_isAdLoaded) _loadInterstitial(); 
    }
  }
}
