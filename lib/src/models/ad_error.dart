import '../enums/ad_size.dart';

/// Enum que define os tipos de anúncio suportados
enum AdType { banner, interstitial, rewardedInterstitial, openAd }

/// Classe que representa um erro ocorrido durante operações com anúncios
class AdError {
  /// Código do erro
  final String code;

  /// Mensagem descritiva do erro
  final String message;

  /// Domínio do erro (geralmente "google.mobileads")
  final String domain;

  /// Tipo de anúncio onde ocorreu o erro
  final AdType? adType;

  /// Timestamp de quando o erro ocorreu
  final DateTime timestamp;

  /// Stack trace do erro (se disponível)
  final StackTrace? stackTrace;

  AdError({
    required this.code,
    required this.message,
    required this.domain,
    this.adType,
    DateTime? timestamp,
    this.stackTrace,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Cria um AdError a partir de uma exceção genérica
  factory AdError.fromException(
    Exception exception, {
    AdType? adType,
    StackTrace? stackTrace,
  }) {
    return AdError(
      code: 'EXCEPTION',
      message: exception.toString(),
      domain: 'int_admob',
      adType: adType,
      stackTrace: stackTrace,
    );
  }

  /// Cria um AdError a partir de um LoadAdError do Google Mobile Ads
  factory AdError.fromLoadAdError(dynamic loadAdError, {AdType? adType}) {
    return AdError(
      code: loadAdError.code.toString(),
      message: loadAdError.message,
      domain: loadAdError.domain,
      adType: adType,
    );
  }

  /// Verifica se é um erro de rede
  bool get isNetworkError {
    return code.contains('network') ||
        code.contains('connection') ||
        message.toLowerCase().contains('network');
  }

  /// Verifica se é um erro de configuração
  bool get isConfigurationError {
    return code.contains('configuration') ||
        code.contains('invalid') ||
        message.toLowerCase().contains('configuration');
  }

  /// Verifica se é um erro de sem anúncio disponível
  bool get isNoAdAvailableError {
    return code.contains('no_fill') ||
        code.contains('no_ad') ||
        message.toLowerCase().contains('no ad');
  }

  /// Obtém uma descrição formatada do erro
  String get description {
    final buffer = StringBuffer();
    buffer.writeln('AdError:');
    buffer.writeln('  Code: $code');
    buffer.writeln('  Message: $message');
    buffer.writeln('  Domain: $domain');
    if (adType != null) {
      buffer.writeln('  Ad Type: ${adType!.name}');
    }
    buffer.writeln('  Timestamp: $timestamp');
    return buffer.toString();
  }

  @override
  String toString() => 'AdError($code): $message';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdError &&
        other.code == code &&
        other.message == message &&
        other.domain == domain &&
        other.adType == adType;
  }

  @override
  int get hashCode {
    return code.hashCode ^ message.hashCode ^ domain.hashCode ^ adType.hashCode;
  }
}
