import 'package:int_admob/int_admob.dart';

/// Configuração de IDs de anúncios de teste para o aplicativo example
/// Baseado na documentação oficial do Google AdMob
class TestAdConfig {
  static const Map<AdUnitType, String> androidUnits = {
    AdUnitType.banner: 'ca-app-pub-3940256099942544/6300978111',
    AdUnitType.interstitial: 'ca-app-pub-3940256099942544/1033173712',
    AdUnitType.rewarded: 'ca-app-pub-3940256099942544/5224354917',
    AdUnitType.rewardedInterstitial: 'ca-app-pub-3940256099942544/5354046379',
    AdUnitType.appOpen: 'ca-app-pub-3940256099942544/9257395921',
  };

  static const Map<AdUnitType, String> iosUnits = {
    AdUnitType.banner: 'ca-app-pub-3940256099942544/2934735716',
    AdUnitType.interstitial: 'ca-app-pub-3940256099942544/4411468910',
    AdUnitType.rewarded: 'ca-app-pub-3940256099942544/1712485313',
    AdUnitType.rewardedInterstitial: 'ca-app-pub-3940256099942544/6978759866',
    AdUnitType.appOpen: 'ca-app-pub-3940256099942544/5575463023',
  };

  // IDs de teste do App AdMob
  static const String androidAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String iosAppId = 'ca-app-pub-3940256099942544~1458002511';

  /// Obtém o ID correto baseado na plataforma e tipo de anúncio
  static String getAdUnitId(AdUnitType adType, {bool isAndroid = true}) {
    final units = isAndroid ? androidUnits : iosUnits;
    return units[adType] ?? '';
  }

  /// Mantém suporte para chamadas baseadas em string
  static String getAdUnitIdByIdentifier(String adType,
      {bool isAndroid = true}) {
    final type = AdUnitType.fromIdentifier(adType);
    if (type == null) {
      throw ArgumentError('Unknown ad type: $adType');
    }
    return getAdUnitId(type, isAndroid: isAndroid);
  }

  /// Obtém o ID do aplicativo baseado na plataforma
  static String getAppId({bool isAndroid = true}) {
    return isAndroid ? androidAppId : iosAppId;
  }

  /// Obtém todos os IDs de anúncios para uma plataforma
  static Map<AdUnitType, String> getAllAdUnitIds({bool isAndroid = true}) {
    final units = isAndroid ? androidUnits : iosUnits;
    return Map<AdUnitType, String>.from(units);
  }
}
