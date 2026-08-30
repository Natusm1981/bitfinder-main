import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:unity_levelplay_mediation/unity_levelplay_mediation.dart';

import '../constants.dart';

class IronSourceAdService
    with LevelPlayInitListener, LevelPlayRewardedAdListener {
  IronSourceAdService._();

  static final IronSourceAdService instance = IronSourceAdService._();

  static const _loadTimeout = Duration(seconds: 12);
  static const _startupPlacementName = 'DevelopmentStartup';

  final Completer<void> _initialization = Completer<void>();
  Completer<void>? _rewardedLoad;
  LevelPlayRewardedAd? _startupRewardedAd;
  bool _initializationStarted = false;
  bool _isRewardedShowing = false;

  Future<void> initialize() async {
    if (_initializationStarted) {
      return _initialization.future;
    }
    _initializationStarted = true;

    try {
      if (kDebugMode) {
        await LevelPlay.setAdaptersDebug(true);
      }

      final initRequest =
          LevelPlayInitRequest.builder(ironSourceAppId).build();
      await LevelPlay.init(initRequest: initRequest, initListener: this);
    } on PlatformException catch (error) {
      debugPrint('LevelPlay init platform error: $error');
      _completeInitialization();
    } catch (error) {
      debugPrint('LevelPlay init error: $error');
      _completeInitialization();
    }

    return _initialization.future;
  }

  Future<void> showDevelopmentStartupRewarded() async {
    if (!kDebugMode || _isRewardedShowing) {
      return;
    }

    await initialize();

    final rewardedAd = LevelPlayRewardedAd(
      adUnitId: ironSourceRewardedAdUnitId,
    );
    _startupRewardedAd = rewardedAd;
    rewardedAd.setListener(this);

    final loaded = Completer<void>();
    _rewardedLoad = loaded;
    try {
      await rewardedAd.loadAd();
      await loaded.future.timeout(_loadTimeout);
    } on TimeoutException {
      debugPrint('LevelPlay rewarded ad load timed out.');
      await rewardedAd.dispose();
      _clearRewardedAd();
      return;
    } catch (error) {
      debugPrint('LevelPlay rewarded ad load error: $error');
      await rewardedAd.dispose();
      _clearRewardedAd();
      return;
    } finally {
      _rewardedLoad = null;
    }

    if (!await rewardedAd.isAdReady()) {
      await rewardedAd.dispose();
      _clearRewardedAd();
      return;
    }

    _isRewardedShowing = true;
    try {
      await rewardedAd.showAd(placementName: _startupPlacementName);
    } catch (error) {
      debugPrint('LevelPlay rewarded ad show error: $error');
      await rewardedAd.dispose();
      _clearRewardedAd();
    }
  }

  @override
  void onInitSuccess(LevelPlayConfiguration configuration) {
    debugPrint('LevelPlay initialized: $configuration');
    _completeInitialization();
  }

  @override
  void onInitFailed(LevelPlayInitError error) {
    debugPrint('LevelPlay init failed: $error');
    _completeInitialization();
  }

  @override
  void onAdLoaded(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay rewarded loaded: $adInfo');
    _completeRewardedLoad();
  }

  @override
  void onAdLoadFailed(LevelPlayAdError error) {
    debugPrint('LevelPlay rewarded failed to load: $error');
    _completeRewardedLoad();
  }

  @override
  void onAdDisplayed(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay rewarded displayed: $adInfo');
  }

  @override
  void onAdDisplayFailed(LevelPlayAdError error, LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay rewarded failed to display: $error | $adInfo');
    _disposeStartupRewardedAd();
  }

  @override
  void onAdClicked(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay rewarded clicked: $adInfo');
  }

  @override
  void onAdClosed(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay rewarded closed: $adInfo');
    _disposeStartupRewardedAd();
  }

  @override
  void onAdInfoChanged(LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay rewarded info changed: $adInfo');
  }

  @override
  void onAdRewarded(LevelPlayReward reward, LevelPlayAdInfo adInfo) {
    debugPrint('LevelPlay rewarded completed: $reward | $adInfo');
  }

  void _completeInitialization() {
    if (!_initialization.isCompleted) {
      _initialization.complete();
    }
  }

  void _completeRewardedLoad() {
    final rewardedLoad = _rewardedLoad;
    if (rewardedLoad != null && !rewardedLoad.isCompleted) {
      rewardedLoad.complete();
    }
  }

  void _disposeStartupRewardedAd() {
    unawaited(_startupRewardedAd?.dispose());
    _clearRewardedAd();
  }

  void _clearRewardedAd() {
    _startupRewardedAd = null;
    _isRewardedShowing = false;
  }
}
