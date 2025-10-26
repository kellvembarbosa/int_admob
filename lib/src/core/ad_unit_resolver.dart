import 'dart:io';

import '../enums/ad_environment.dart';
import '../enums/ad_unit_type.dart';

/// Plataforma suportada para resolução de IDs de anúncio.
enum AdPlatform { android, ios }

/// Resolve IDs de anúncio com base na plataforma e ambiente.
class AdUnitResolver {
  AdUnitResolver({
    required AdEnvironment environment,
    required Map<AdUnitType, String> androidUnits,
    required Map<AdUnitType, String> iosUnits,
  }) : _environment = environment,
       _androidUnits = Map<AdUnitType, String>.unmodifiable(androidUnits),
       _iosUnits = Map<AdUnitType, String>.unmodifiable(iosUnits);

  final AdEnvironment _environment;
  final Map<AdUnitType, String> _androidUnits;
  final Map<AdUnitType, String> _iosUnits;

  /// Resolve o ID para o [adType] considerando o ambiente atual.
  String resolve(AdUnitType adType, {AdPlatform? platformOverride}) {
    final platform = platformOverride ?? _currentPlatform;

    if (_environment.isTest) {
      return TestAdIds.forPlatform(platform, adType);
    }

    final unitsByPlatform =
        platform == AdPlatform.ios ? _iosUnits : _androidUnits;
    return unitsByPlatform[adType] ?? '';
  }

  /// Resolve um ID a partir de seu identificador string legada.
  String resolveByIdentifier(
    String identifier, {
    AdPlatform? platformOverride,
  }) {
    final type = AdUnitType.fromIdentifier(identifier);
    if (type == null) return '';
    return resolve(type, platformOverride: platformOverride);
  }

  AdPlatform get _currentPlatform =>
      Platform.isIOS ? AdPlatform.ios : AdPlatform.android;
}

/// IDs de teste oficiais do AdMob para cada plataforma e tipo.
class TestAdIds {
  static const String _androidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _androidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _androidRewarded =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _androidRewardedInterstitial =
      'ca-app-pub-3940256099942544/5354046379';
  static const String _androidOpenAd = 'ca-app-pub-3940256099942544/9257395921';

  static const String _iosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String _iosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _iosRewarded = 'ca-app-pub-3940256099942544/1712485313';
  static const String _iosRewardedInterstitial =
      'ca-app-pub-3940256099942544/6978759866';
  static const String _iosOpenAd = 'ca-app-pub-3940256099942544/5575463023';

  static const Map<AdPlatform, Map<AdUnitType, String>> _ids = {
    AdPlatform.android: {
      AdUnitType.banner: _androidBanner,
      AdUnitType.interstitial: _androidInterstitial,
      AdUnitType.rewarded: _androidRewarded,
      AdUnitType.rewardedInterstitial: _androidRewardedInterstitial,
      AdUnitType.appOpen: _androidOpenAd,
    },
    AdPlatform.ios: {
      AdUnitType.banner: _iosBanner,
      AdUnitType.interstitial: _iosInterstitial,
      AdUnitType.rewarded: _iosRewarded,
      AdUnitType.rewardedInterstitial: _iosRewardedInterstitial,
      AdUnitType.appOpen: _iosOpenAd,
    },
  };

  /// Retorna o ID de teste para plataforma e tipo especificados.
  static String forPlatform(AdPlatform platform, AdUnitType type) {
    return _ids[platform]?[type] ?? '';
  }

  // Constantes expostas para compatibilidade com documentação existente.
  static const String androidBanner = _androidBanner;
  static const String androidInterstitial = _androidInterstitial;
  static const String androidRewarded = _androidRewarded;
  static const String androidRewardedInterstitial =
      _androidRewardedInterstitial;
  static const String androidOpenAd = _androidOpenAd;

  static const String iosBanner = _iosBanner;
  static const String iosInterstitial = _iosInterstitial;
  static const String iosRewarded = _iosRewarded;
  static const String iosRewardedInterstitial = _iosRewardedInterstitial;
  static const String iosOpenAd = _iosOpenAd;
}
