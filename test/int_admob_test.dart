import 'package:flutter_test/flutter_test.dart';

import 'package:int_admob/int_admob.dart';

void main() {
  group('IntAdmob Tests', () {
    test('AdConfig validation', () {
      final config = AdConfig(
        androidIds: {
          AdUnitType.banner: 'ca-app-pub-test/123',
          AdUnitType.interstitial: 'ca-app-pub-test/456',
          AdUnitType.rewarded: 'ca-app-pub-test/789',
          AdUnitType.appOpen: 'ca-app-pub-test/012',
        },
        iosIds: {
          AdUnitType.banner: 'ca-app-pub-test/321',
          AdUnitType.interstitial: 'ca-app-pub-test/654',
          AdUnitType.rewarded: 'ca-app-pub-test/987',
          AdUnitType.appOpen: 'ca-app-pub-test/210',
        },
      );

      expect(config.isValid, true);
      expect(config.environment, AdEnvironment.production);
    });

    test('AdSize enum values', () {
      expect(AdSize.banner.name, 'BANNER');
      expect(AdSize.banner.width, 320);
      expect(AdSize.banner.height, 50);
      expect(AdSize.adaptive.isAdaptive, true);
    });

    test('AdStatus transitions', () {
      var status = AdStatus.uninitialized;
      expect(status.isActive, false);
      expect(status.canShow, false);

      status = AdStatus.ready;
      expect(status.isActive, true);
      expect(status.canShow, true);
    });

    test('FrequencyControlConfig validation', () {
      const config = FrequencyControlConfig(
        maxRequestsPerMinute: 5,
        maxRequestsPerHour: 50,
        maxRequestsPerDay: 500,
      );

      expect(config.isValid, true);
      expect(config.maxRequestsPerMinute, 5);
    });

    test('AdError creation', () {
      final error = AdError(
        code: 'TEST_ERROR',
        message: 'Test error message',
        domain: 'test.domain',
      );

      expect(error.code, 'TEST_ERROR');
      expect(error.message, 'Test error message');
      expect(error.domain, 'test.domain');
      expect(error.toString(), 'AdError(TEST_ERROR): Test error message');
    });

    test('RewardItem validation', () {
      const reward = RewardItem(amount: 100, type: 'coins');

      expect(reward.isValid, true);
      expect(reward.description, '100 coins');
      expect(reward.friendlyDescription, '100 coins');
    });
  });
}
