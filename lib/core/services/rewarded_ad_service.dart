import 'dart:async';

import 'package:flutter/foundation.dart'
    show ChangeNotifier, VoidCallback, debugPrint, debugPrintStack;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:quibspace/core/services/ad_config.dart';
import 'package:quibspace/core/services/ad_consent_service.dart';

class RewardedAdService extends ChangeNotifier {
  RewardedAdService();

  static final instance = RewardedAdService();

  RewardedAd? _ad;
  bool _isLoading = false;
  bool _isShowing = false;
  bool _initialized = false;
  Future<void>? _initialization;

  bool get isReady => _ad != null;
  bool get isLoading => _isLoading;

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (!AdConfig.isRewardedEnabled || _initialized) return;
    _initialized = true;
    AdConsentService.instance.addListener(_onConsentChanged);
    await AdConsentService.instance.initialize();
    _loadIfNeeded();
  }

  void _onConsentChanged() {
    if (!AdConsentService.instance.canRequestAds) {
      _ad?.dispose();
      _ad = null;
      notifyListeners();
      return;
    }
    _loadIfNeeded();
  }

  void loadIfNeeded() {
    _loadIfNeeded();
  }

  Future<void> _loadIfNeeded() async {
    if (!AdConfig.isRewardedEnabled ||
        !AdConsentService.instance.canRequestAds ||
        _isLoading ||
        _isShowing ||
        _ad != null) {
      return;
    }

    _isLoading = true;
    notifyListeners();
    try {
      await RewardedAd.load(
        adUnitId: AdConfig.rewardedUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _isLoading = false;
            if (!AdConsentService.instance.canRequestAds) {
              ad.dispose();
              notifyListeners();
              return;
            }
            _ad = ad;
            notifyListeners();
          },
          onAdFailedToLoad: (error) {
            _isLoading = false;
            debugPrint('Rewarded ad failed to load: $error');
            notifyListeners();
          },
        ),
      );
    } catch (error, stackTrace) {
      _isLoading = false;
      debugPrint('Rewarded ad request could not be started: $error');
      debugPrintStack(stackTrace: stackTrace);
      notifyListeners();
    }
  }

  Future<void> show({required VoidCallback onRewarded}) async {
    final ad = _ad;
    if (ad == null) {
      throw StateError('A rewarded ad is not ready to show.');
    }

    _ad = null;
    _isShowing = true;
    var earnedReward = false;
    var completed = false;
    final completer = Completer<void>();

    void finish({Object? error, StackTrace? stackTrace}) {
      if (completed) return;
      completed = true;
      ad.dispose();
      _isShowing = false;
      if (error == null && earnedReward) {
        try {
          onRewarded();
        } catch (rewardError, rewardStackTrace) {
          debugPrint('Could not apply rewarded game continuation: $rewardError');
          debugPrintStack(stackTrace: rewardStackTrace);
        }
      }
      _loadIfNeeded();
      notifyListeners();
      if (error == null) {
        completer.complete();
      } else {
        completer.completeError(error, stackTrace);
      }
    }

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Rewarded ad failed to show: $error');
        finish(error: error);
      },
    );
    notifyListeners();

    try {
      await ad.show(
        onUserEarnedReward: (_, _) {
          if (earnedReward) return;
          earnedReward = true;
        },
      );
    } catch (error, stackTrace) {
      debugPrint('Rewarded ad could not be shown: $error');
      debugPrintStack(stackTrace: stackTrace);
      finish(error: error, stackTrace: stackTrace);
    }

    await completer.future;
  }
}
