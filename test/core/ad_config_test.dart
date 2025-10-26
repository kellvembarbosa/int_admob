import 'package:flutter_test/flutter_test.dart';
import 'package:int_admob/int_admob.dart';
import 'package:int_admob/src/core/ad_unit_resolver.dart';

void main() {
  group('AdConfig', () {
    test('withDefaults builds complete maps and applies overrides', () {
      final config = AdConfig.withDefaults(
        environment: AdEnvironment.production,
        androidOverrides: {AdUnitType.banner: 'android-banner-id'},
        iosOverrides: {AdUnitType.banner: 'ios-banner-id'},
      );

      expect(config.androidIds.length, AdUnitType.values.length);
      expect(config.iosIds.length, AdUnitType.values.length);
      expect(config.androidIds[AdUnitType.banner], 'android-banner-id');
      expect(config.iosIds[AdUnitType.banner], 'ios-banner-id');
    });

    test('withDefaults test environment passes validation', () {
      final config = AdConfig.withDefaults(environment: AdEnvironment.test);

      expect(config.isValid, isTrue);
    });

    test('getAdUnitIdByType returns production IDs per platform', () {
      final config = AdConfig(
        environment: AdEnvironment.production,
        androidIds: {
          AdUnitType.banner: 'android-banner-id',
          AdUnitType.interstitial: 'android-interstitial-id',
          AdUnitType.rewarded: 'android-rewarded-id',
          AdUnitType.appOpen: 'android-open-id',
          AdUnitType.rewardedInterstitial: 'android-rewarded-interstitial-id',
        },
        iosIds: {
          AdUnitType.banner: 'ios-banner-id',
          AdUnitType.interstitial: 'ios-interstitial-id',
          AdUnitType.rewarded: 'ios-rewarded-id',
          AdUnitType.appOpen: 'ios-open-id',
          AdUnitType.rewardedInterstitial: 'ios-rewarded-interstitial-id',
        },
      );

      expect(
        config.getAdUnitIdByType(
          AdUnitType.banner,
          platform: AdPlatform.android,
        ),
        'android-banner-id',
      );
      expect(
        config.getAdUnitIdByType(AdUnitType.banner, platform: AdPlatform.ios),
        'ios-banner-id',
      );
      expect(
        config.getAdUnitId('rewarded_interstitial'),
        'android-rewarded-interstitial-id',
      );
    });

    test('test environment returns official AdMob test IDs', () {
      final config = AdConfig.withDefaults(environment: AdEnvironment.test);

      expect(
        config.getAdUnitIdByType(
          AdUnitType.rewardedInterstitial,
          platform: AdPlatform.android,
        ),
        TestAdIds.androidRewardedInterstitial,
      );
      expect(
        config.getAdUnitIdByType(
          AdUnitType.rewardedInterstitial,
          platform: AdPlatform.ios,
        ),
        TestAdIds.iosRewardedInterstitial,
      );
      expect(
        config.getAdUnitIdByType(
          AdUnitType.appOpen,
          platform: AdPlatform.android,
        ),
        TestAdIds.androidOpenAd,
      );
    });
  });
}
