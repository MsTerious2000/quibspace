import 'package:flutter_test/flutter_test.dart';
import 'package:quibspace/core/services/ad_consent_service.dart';

void main() {
  test('banner requests are spaced at least 60 seconds apart', () {
    final service = AdConsentService();
    addTearDown(service.dispose);

    expect(service.tryStartBannerRequest(), isTrue);
    expect(service.bannerRequestDelay, greaterThan(Duration.zero));
    expect(service.tryStartBannerRequest(), isFalse);
  });
}
