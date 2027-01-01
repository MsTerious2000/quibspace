import 'dart:async';

import 'package:flutter/foundation.dart'
    show ChangeNotifier, debugPrint, debugPrintStack;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:quibspace/core/services/ad_config.dart';

class AdConsentService extends ChangeNotifier {
  AdConsentService();

  static final instance = AdConsentService();

  bool _canRequestAds = false;
  bool _privacyOptionsRequired = false;
  Future<void>? _initialization;
  DateTime? _lastBannerRequestAt;

  bool get canRequestAds => _canRequestAds;
  bool get privacyOptionsRequired => _privacyOptionsRequired;

  Duration get bannerRequestDelay {
    final lastRequest = _lastBannerRequestAt;
    if (lastRequest == null) return Duration.zero;

    const minimumInterval = Duration(seconds: 60);
    final elapsed = DateTime.now().difference(lastRequest);
    return elapsed >= minimumInterval
        ? Duration.zero
        : minimumInterval - elapsed;
  }

  bool tryStartBannerRequest() {
    if (bannerRequestDelay > Duration.zero) return false;
    _lastBannerRequestAt = DateTime.now();
    return true;
  }

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (!AdConfig.hasAnyAdUnits) return;

    try {
      await MobileAds.instance.initialize();
      await _requestConsentInfo();
    } catch (error, stackTrace) {
      debugPrint('Ad initialization failed; ads are disabled: $error');
      debugPrintStack(stackTrace: stackTrace);
      _setState(canRequestAds: false, privacyOptionsRequired: false);
    }
  }

  Future<void> _requestConsentInfo() {
    final completer = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (error != null) {
              debugPrint('Consent form failed: ${error.message}');
            }
          });
        } catch (error, stackTrace) {
          debugPrint('Consent form could not be shown: $error');
          debugPrintStack(stackTrace: stackTrace);
        }

        await _refreshConsentState();
        if (!completer.isCompleted) completer.complete();
      },
      (error) async {
        debugPrint('Consent information update failed: ${error.message}');
        await _refreshConsentState();
        if (!completer.isCompleted) completer.complete();
      },
    );
    return completer.future;
  }

  Future<void> _refreshConsentState() async {
    try {
      final canRequestAds = await ConsentInformation.instance.canRequestAds();
      final privacyOptionsStatus = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      _setState(
        canRequestAds: canRequestAds,
        privacyOptionsRequired:
            privacyOptionsStatus == PrivacyOptionsRequirementStatus.required,
      );
    } catch (error, stackTrace) {
      debugPrint('Could not read ad consent status; ads are disabled: $error');
      debugPrintStack(stackTrace: stackTrace);
      _setState(canRequestAds: false, privacyOptionsRequired: false);
    }
  }

  void _setState({
    required bool canRequestAds,
    required bool privacyOptionsRequired,
  }) {
    if (_canRequestAds == canRequestAds &&
        _privacyOptionsRequired == privacyOptionsRequired) {
      return;
    }

    _canRequestAds = canRequestAds;
    _privacyOptionsRequired = privacyOptionsRequired;
    notifyListeners();
  }

  Future<void> showPrivacyOptions() async {
    if (!_privacyOptionsRequired) return;

    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) {
        debugPrint('Privacy options form failed: ${error.message}');
      }
    });
    await _refreshConsentState();
  }
}
