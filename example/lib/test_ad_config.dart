/// Configuração de IDs de anúncios de teste para o aplicativo example
/// Baseado na documentação oficial do Google AdMob
class TestAdConfig {
  // IDs de teste para Android
  static const String androidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String androidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const String androidRewardedInterstitial = 'ca-app-pub-3940256099942544/6978759866';
  static const String androidOpenAd = 'ca-app-pub-3940256099942544/9257395921';

  // IDs de teste para iOS
  static const String iosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String iosInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const String iosRewarded = 'ca-app-pub-3940256099942544/1712485313';
  static const String iosRewardedInterstitial = 'ca-app-pub-3940256099942544/6978759866';
  static const String iosOpenAd = 'ca-app-pub-3940256099942544/5575463023';

  // IDs de teste do App AdMob
  static const String androidAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String iosAppId = 'ca-app-pub-3940256099942544~1458002511';

  // Obtém o ID correto baseado na plataforma e tipo de anúncio
  static String getAdUnitId(String adType, {bool isAndroid = true}) {
    if (isAndroid) {
      switch (adType) {
        case 'banner':
          return androidBanner;
        case 'interstitial':
          return androidInterstitial;
        case 'rewarded':
          return androidRewarded;
        case 'rewarded_interstitial':
          return androidRewardedInterstitial;
        case 'open_ad':
          return androidOpenAd;
        default:
          throw ArgumentError('Unknown ad type: $adType');
      }
    } else {
      switch (adType) {
        case 'banner':
          return iosBanner;
        case 'interstitial':
          return iosInterstitial;
        case 'rewarded':
          return iosRewarded;
        case 'rewarded_interstitial':
          return iosRewardedInterstitial;
        case 'open_ad':
          return iosOpenAd;
        default:
          throw ArgumentError('Unknown ad type: $adType');
      }
    }
  }

  // Obtém o ID do aplicativo baseado na plataforma
  static String getAppId({bool isAndroid = true}) {
    return isAndroid ? androidAppId : iosAppId;
  }

  // Obtém todos os IDs de anúncios para uma plataforma
  static Map<String, String> getAllAdUnitIds({bool isAndroid = true}) {
    if (isAndroid) {
      return {
        'banner': androidBanner,
        'interstitial': androidInterstitial,
        'rewarded': androidRewarded,
        'rewarded_interstitial': androidRewardedInterstitial,
        'open_ad': androidOpenAd,
      };
    } else {
      return {
        'banner': iosBanner,
        'interstitial': iosInterstitial,
        'rewarded': iosRewarded,
        'rewarded_interstitial': iosRewardedInterstitial,
        'open_ad': iosOpenAd,
      };
    }
  }
}
