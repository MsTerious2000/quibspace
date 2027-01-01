import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kDebugMode, kIsWeb, kProfileMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';

abstract final class AdConfig {
  static const _testBannerAndroid =
      'ca-app-pub-3940256099942544/9214589741';
  static const _testBannerIos = 'ca-app-pub-3940256099942544/2435281174';
  static const _testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const _testRewardedIos = 'ca-app-pub-3940256099942544/1712485313';

  static String get _liveBannerAndroid => _env('ADMOB_AD_UNIT_ID');
  static String get _liveBannerIos => _env('ADMOB_BANNER_IOS');
  static String get _liveRewardedAndroid => _env('ADMOB_REWARDED_ANDROID');
  static String get _liveRewardedIos => _env('ADMOB_REWARDED_IOS');

  static String _env(String key) =>
      dotenv.isInitialized ? (dotenv.env[key] ?? '').trim() : '';

  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get bannerUnitId {
    if (!isSupported) return '';

    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    if (kDebugMode || kProfileMode) {
      return isAndroid ? _testBannerAndroid : _testBannerIos;
    }

    return isAndroid ? _liveBannerAndroid : _liveBannerIos;
  }

  static String get rewardedUnitId {
    if (!isSupported) return '';

    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    if (kDebugMode || kProfileMode) {
      return isAndroid ? _testRewardedAndroid : _testRewardedIos;
    }

    return isAndroid ? _liveRewardedAndroid : _liveRewardedIos;
  }

  static bool get isBannerEnabled => isSupported && bannerUnitId.isNotEmpty;
  static bool get isRewardedEnabled =>
      isSupported && rewardedUnitId.isNotEmpty;
  static bool get hasAnyAdUnits => isBannerEnabled || isRewardedEnabled;
}
