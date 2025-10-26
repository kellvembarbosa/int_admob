/// Tipos suportados de unidades de anúncio no pacote.
enum AdUnitType {
  banner('banner'),
  interstitial('interstitial'),
  rewarded('rewarded'),
  rewardedInterstitial('rewarded_interstitial'),
  appOpen('open_ad');

  const AdUnitType(this.identifier);

  /// Identificador canônico usado em configurações externas e persistência.
  final String identifier;

  /// Converte uma string canônica no respectivo [AdUnitType].
  static AdUnitType? fromIdentifier(String value) {
    final normalized = value.trim().toLowerCase();
    return _lookup[normalized];
  }

  /// Conversão tolerante a case das chaves suportadas.
  static const Map<String, AdUnitType> _lookup = {
    'banner': AdUnitType.banner,
    'interstitial': AdUnitType.interstitial,
    'rewarded': AdUnitType.rewarded,
    'rewarded_interstitial': AdUnitType.rewardedInterstitial,
    'rewardedinterstitial': AdUnitType.rewardedInterstitial,
    'open_ad': AdUnitType.appOpen,
    'app_open': AdUnitType.appOpen,
  };
}
