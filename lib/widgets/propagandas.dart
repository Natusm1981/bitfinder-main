// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:bit_finder/constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:unity_levelplay_mediation/unity_levelplay_mediation.dart';

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _IronSourceBannerAdWidgetState();
}

class _IronSourceBannerAdWidgetState extends State<BannerAdWidget>
    with LevelPlayBannerAdViewListener {
  final GlobalKey<LevelPlayBannerAdViewState> _bannerKey =
      GlobalKey<LevelPlayBannerAdViewState>();
  final LevelPlayAdSize _adSize = LevelPlayAdSize.BANNER;
  bool _isBannerReady = false;

  @override
  void dispose() {
    _bannerKey.currentState?.destroy();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _adSize.width.toDouble(),
      height: _adSize.height.toDouble(),
      child: Opacity(
        opacity: _isBannerReady ? 1 : 0,
        child: LevelPlayBannerAdView(
          key: _bannerKey,
          adUnitId: ironSourceBannerAdUnitId,
          adSize: _adSize,
          listener: this,
          placementName: 'DefaultBanner',
          onPlatformViewCreated: () {
            _bannerKey.currentState?.loadAd();
          },
        ),
      ),
    );
  }

  @override
  void onAdLoaded(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay banner loaded: $adInfo');
    if (!mounted) return;
    setState(() {
      _isBannerReady = true;
    });
  }

  @override
  void onAdLoadFailed(LevelPlayAdError error) {
    debugPrint('LevelPlay banner failed to load: $error');
    if (!mounted) return;
    setState(() {
      _isBannerReady = false;
    });
  }

  @override
  void onAdDisplayed(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay banner displayed: $adInfo');
  }

  @override
  void onAdDisplayFailed(LevelPlayAdInfo adInfo, LevelPlayAdError error) {
    debugPrint('LevelPlay banner failed to display: $error | $adInfo');
    if (!mounted) return;
    setState(() {
      _isBannerReady = false;
    });
  }

  @override
  void onAdClicked(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay banner clicked: $adInfo');
  }

  @override
  void onAdExpanded(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay banner expanded: $adInfo');
  }

  @override
  void onAdCollapsed(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay banner collapsed: $adInfo');
  }

  @override
  void onAdLeftApplication(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay banner left application: $adInfo');
  }
}

class AdMobBannerAdWidget extends StatefulWidget {
  const AdMobBannerAdWidget({super.key});

  @override
  State<AdMobBannerAdWidget> createState() => _AdMobBannerAdWidgetState();
}

class _AdMobBannerAdWidgetState extends State<AdMobBannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isBannerReady = false;

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  Future<void> _loadBanner() async {
    if (!mounted) {
      return;
    }
    _bannerAd = BannerAd(
      adUnitId: kDebugMode ? bannerAdUnitIdTEST : bannerAdUnitIdPROD,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          setState(() {
            _isBannerReady = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          debugPrint('Failed to load a banner ad: ${error.message}');
          setState(() {
            _isBannerReady = false;
          });
        },
      ),
    );

    await _bannerAd!.load();
    debugPrint('Banner ad carregado');
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isBannerReady || _bannerAd == null) {
      return const SizedBox(height: 50);
    }

    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      color: Colors.transparent,
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
