import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';

import '../../providers/app_provider.dart';
import '../../services/ad_service.dart';
import '../../services/config_service.dart';

/// Adaptive banner ad. Hides itself for Pro users, when ads are globally
/// disabled via Remote Config, or while the first load is still in flight.
///
/// Place inside any layout — it picks its own height (adaptive size) and
/// fades in only once the ad has loaded. Disposes cleanly.
class BannerAdWidget extends StatefulWidget {
  /// Optional horizontal padding (useful inside ListView with horizontal padding).
  final EdgeInsetsGeometry padding;

  const BannerAdWidget({
    super.key,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
  });

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _isLoaded = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;

    // Respect remote-config kill switch.
    if (!ConfigService().adsEnabled) return;

    // No ads for Pro users.
    if (context.read<AppProvider>().isPro) return;

    final width = MediaQuery.of(context).size.width.truncate();
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !mounted) return;

    _ad = BannerAd(
      adUnitId: AdService().bannerAdUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (!mounted) return;
          setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted) return;
          setState(() {
            _failed = true;
            _ad = null;
          });
        },
      ),
    );
    await _ad!.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Re-check Pro status on rebuild so we hide instantly after purchase.
    final isPro = context.watch<AppProvider>().isPro;
    if (isPro || _failed || _ad == null || !_isLoaded) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: widget.padding,
      child: SizedBox(
        width: _ad!.size.width.toDouble(),
        height: _ad!.size.height.toDouble(),
        child: AdWidget(ad: _ad!),
      ),
    );
  }
}
