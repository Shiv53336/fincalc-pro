import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/ad_service.dart';
import '../services/premium_manager.dart';

/// A banner ad as wide as the space it is given. Takes no room until an ad has
/// loaded, and goes away as soon as Premium is bought.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({Key? key}) : super(key: key);

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;
  int _askedWidth = 0;

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  Future<void> _load(int width) async {
    final AdSize size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width) ??
        (width >= AdSize.banner.width ? AdSize.banner : AdSize(width: width, height: 50));
    if (!mounted || width != _askedWidth) return;
    _ad?.dispose();
    _loaded = false;
    _ad = BannerAd(
      adUnitId: AdService.bannerAdUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (identical(ad, _ad)) _ad = null;
        },
      ),
    );
    await _ad!.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AdService.ready, PremiumManager.notifier]),
      builder: (context, _) {
        if (!AdService.shouldShowAds) return const SizedBox.shrink();
        return LayoutBuilder(builder: (context, box) {
          final int width = box.maxWidth.floor();
          if (width != _askedWidth && width > 0) {
            _askedWidth = width;
            WidgetsBinding.instance.addPostFrameCallback((_) => _load(width));
          }
          final ad = _ad;
          if (ad == null || !_loaded) return const SizedBox.shrink();
          return Center(
            child: SizedBox(
              width: ad.size.width.toDouble(),
              height: ad.size.height.toDouble(),
              child: AdWidget(ad: ad),
            ),
          );
        });
      },
    );
  }
}
