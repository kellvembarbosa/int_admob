import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Enum que define os tamanhos de banner suportados pelo AdMob
enum AdSize {
  /// Banner padrão (320x50)
  banner('BANNER', 320, 50),

  /// Banner grande (320x100)
  largeBanner('LARGE_BANNER', 320, 100),

  /// Retângulo médio (300x250)
  mediumRectangle('MEDIUM_RECTANGLE', 300, 250),

  /// Banner completo (468x60)
  fullBanner('FULL_BANNER', 468, 60),

  /// Leaderboard (728x90)
  leaderboard('LEADERBOARD', 728, 90),

  /// Banner adaptativo (ajusta automaticamente)
  adaptive('ADAPTIVE', null, null);

  const AdSize(this.name, this.width, this.height);

  /// Nome do tamanho do banner conforme documentação do AdMob
  final String name;

  /// Largura do banner em pixels (nulo para adaptativo)
  final double? width;

  /// Altura do banner em pixels (nulo para adaptativo)
  final double? height;

  /// Verifica se este é um banner adaptativo
  bool get isAdaptive => this == adaptive;

  /// Obtém a descrição do tamanho
  String get description {
    switch (this) {
      case AdSize.banner:
        return 'Banner (320x50)';
      case AdSize.largeBanner:
        return 'Large Banner (320x100)';
      case AdSize.mediumRectangle:
        return 'Medium Rectangle (300x250)';
      case AdSize.fullBanner:
        return 'Full Banner (468x60)';
      case AdSize.leaderboard:
        return 'Leaderboard (728x90)';
      case AdSize.adaptive:
        return 'Adaptive Banner';
    }
  }

  /// Converte para o formato do Google Mobile Ads
  AdSize? toGoogleAdSize() {
    switch (this) {
      case AdSize.banner:
        return AdSize.banner;
      case AdSize.largeBanner:
        return AdSize.largeBanner;
      case AdSize.mediumRectangle:
        return AdSize.mediumRectangle;
      case AdSize.fullBanner:
        return AdSize.fullBanner;
      case AdSize.leaderboard:
        return AdSize.leaderboard;
      case AdSize.adaptive:
        return null; // Deve ser tratado separadamente
    }
  }

  @override
  String toString() => name;
}
