import 'dart:io';
import '../enums/ad_environment.dart';

/// Classe de configuração para IDs de anúncios por plataforma e ambiente
class AdConfig {
  /// Mapa de IDs de anúncios para Android
  final Map<String, String> androidIds;

  /// Mapa de IDs de anúncios para iOS
  final Map<String, String> iosIds;

  /// Ambiente de execução (teste ou produção)
  final AdEnvironment environment;

  /// Timeout para cache de anúncios
  final Duration cacheTimeout;

  /// Número máximo de tentativas de retry
  final int maxRetries;

  /// Delay entre tentativas de retry
  final Duration retryDelay;

  /// Configuração de controle de frequência
  final FrequencyControlConfig frequencyControl;

  /// Habilita pré-carregamento automático
  final bool enableAutoPreload;

  /// Tempo mínimo entre exibições de anúncios interstitial
  final Duration interstitialShowInterval;

  const AdConfig({
    required this.androidIds,
    required this.iosIds,
    this.environment = AdEnvironment.production,
    this.cacheTimeout = const Duration(hours: 1),
    this.maxRetries = 3,
    this.retryDelay = const Duration(seconds: 5),
    this.frequencyControl = const FrequencyControlConfig(),
    this.enableAutoPreload = true,
    this.interstitialShowInterval = const Duration(seconds: 30),
  });

  /// Obtém o ID do anúncio para a plataforma atual
  String getAdUnitId(String adType) {
    final ids = Platform.isIOS ? iosIds : androidIds;

    if (environment.isTest) {
      return _getTestAdId(adType);
    }

    return ids[adType] ?? '';
  }

  /// Obtém ID de anúncio de teste baseado no tipo
  String _getTestAdId(String adType) {
    final isIOS = Platform.isIOS;

    switch (adType.toLowerCase()) {
      case 'banner':
        return isIOS ? TestAdIds.iosBanner : TestAdIds.androidBanner;
      case 'interstitial':
        return isIOS ? TestAdIds.iosInterstitial : TestAdIds.androidInterstitial;
      case 'rewarded':
      case 'rewarded_interstitial':
        return isIOS ? TestAdIds.iosRewarded : TestAdIds.androidRewarded;
      case 'open_ad':
      case 'app_open':
        return isIOS ? TestAdIds.iosOpenAd : TestAdIds.androidOpenAd;
      default:
        return isIOS ? TestAdIds.iosBanner : TestAdIds.androidBanner;
    }
  }

  /// Verifica se a configuração é válida
  bool get isValid {
    // Verificar se tem IDs para a plataforma atual
    final ids = Platform.isIOS ? iosIds : androidIds;

    // Verificar IDs obrigatórios
    final requiredTypes = ['banner', 'interstitial', 'rewarded', 'open_ad'];

    for (final type in requiredTypes) {
      if (!ids.containsKey(type) || ids[type]!.isEmpty) {
        return false;
      }
    }

    return true;
  }

  /// Obtém a descrição da configuração
  String get description {
    final buffer = StringBuffer();
    buffer.writeln('AdConfig:');
    buffer.writeln('  Platform: ${Platform.isIOS ? 'iOS' : 'Android'}');
    buffer.writeln('  Environment: ${environment.description}');
    buffer.writeln('  Cache Timeout: ${cacheTimeout.inMinutes} minutes');
    buffer.writeln('  Max Retries: $maxRetries');
    buffer.writeln('  Retry Delay: ${retryDelay.inSeconds} seconds');
    buffer.writeln('  Auto Preload: $enableAutoPreload');
    buffer.writeln('  Frequency Control: ${frequencyControl.description}');
    return buffer.toString();
  }

  /// Cria uma cópia desta configuração com alguns valores alterados
  AdConfig copyWith({
    Map<String, String>? androidIds,
    Map<String, String>? iosIds,
    AdEnvironment? environment,
    Duration? cacheTimeout,
    int? maxRetries,
    Duration? retryDelay,
    FrequencyControlConfig? frequencyControl,
    bool? enableAutoPreload,
  }) {
    return AdConfig(
      androidIds: androidIds ?? this.androidIds,
      iosIds: iosIds ?? this.iosIds,
      environment: environment ?? this.environment,
      cacheTimeout: cacheTimeout ?? this.cacheTimeout,
      maxRetries: maxRetries ?? this.maxRetries,
      retryDelay: retryDelay ?? this.retryDelay,
      frequencyControl: frequencyControl ?? this.frequencyControl,
      enableAutoPreload: enableAutoPreload ?? this.enableAutoPreload,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdConfig &&
        other.androidIds == androidIds &&
        other.iosIds == iosIds &&
        other.environment == environment &&
        other.cacheTimeout == cacheTimeout &&
        other.maxRetries == maxRetries &&
        other.retryDelay == retryDelay &&
        other.frequencyControl == frequencyControl &&
        other.enableAutoPreload == enableAutoPreload;
  }

  @override
  int get hashCode {
    return androidIds.hashCode ^
        iosIds.hashCode ^
        environment.hashCode ^
        cacheTimeout.hashCode ^
        maxRetries.hashCode ^
        retryDelay.hashCode ^
        frequencyControl.hashCode ^
        enableAutoPreload.hashCode;
  }
}

/// Configuração para controle de frequência de requisições
class FrequencyControlConfig {
  /// Número máximo de requisições por minuto
  final int maxRequestsPerMinute;

  /// Número máximo de requisições por hora
  final int maxRequestsPerHour;

  /// Número máximo de requisições por dia
  final int maxRequestsPerDay;

  /// Delay base para backoff exponencial
  final Duration backoffBaseDelay;

  /// Multiplicador para backoff exponencial
  final double backoffMultiplier;

  /// Delay máximo para backoff
  final Duration maxBackoffDelay;

  const FrequencyControlConfig({
    this.maxRequestsPerMinute = 5,
    this.maxRequestsPerHour = 50,
    this.maxRequestsPerDay = 500,
    this.backoffBaseDelay = const Duration(seconds: 1),
    this.backoffMultiplier = 2.0,
    this.maxBackoffDelay = const Duration(minutes: 5),
  });

  /// Verifica se a configuração é válida
  bool get isValid {
    return maxRequestsPerMinute > 0 &&
        maxRequestsPerHour > maxRequestsPerMinute &&
        maxRequestsPerDay > maxRequestsPerHour &&
        backoffBaseDelay.inMilliseconds > 0 &&
        backoffMultiplier > 1.0 &&
        maxBackoffDelay.inMilliseconds > backoffBaseDelay.inMilliseconds;
  }

  /// Obtém a descrição da configuração
  String get description {
    return 'FrequencyControl('
        'max/min: $maxRequestsPerMinute, '
        'max/hour: $maxRequestsPerHour, '
        'max/day: $maxRequestsPerDay, '
        'backoff: ${backoffBaseDelay.inSeconds}s x$backoffMultiplier)';
  }

  /// Cria uma cópia desta configuração com alguns valores alterados
  FrequencyControlConfig copyWith({
    int? maxRequestsPerMinute,
    int? maxRequestsPerHour,
    int? maxRequestsPerDay,
    Duration? backoffBaseDelay,
    double? backoffMultiplier,
    Duration? maxBackoffDelay,
  }) {
    return FrequencyControlConfig(
      maxRequestsPerMinute: maxRequestsPerMinute ?? this.maxRequestsPerMinute,
      maxRequestsPerHour: maxRequestsPerHour ?? this.maxRequestsPerHour,
      maxRequestsPerDay: maxRequestsPerDay ?? this.maxRequestsPerDay,
      backoffBaseDelay: backoffBaseDelay ?? this.backoffBaseDelay,
      backoffMultiplier: backoffMultiplier ?? this.backoffMultiplier,
      maxBackoffDelay: maxBackoffDelay ?? this.maxBackoffDelay,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FrequencyControlConfig &&
        other.maxRequestsPerMinute == maxRequestsPerMinute &&
        other.maxRequestsPerHour == maxRequestsPerHour &&
        other.maxRequestsPerDay == maxRequestsPerDay &&
        other.backoffBaseDelay == backoffBaseDelay &&
        other.backoffMultiplier == backoffMultiplier &&
        other.maxBackoffDelay == maxBackoffDelay;
  }

  @override
  int get hashCode {
    return maxRequestsPerMinute.hashCode ^
        maxRequestsPerHour.hashCode ^
        maxRequestsPerDay.hashCode ^
        backoffBaseDelay.hashCode ^
        backoffMultiplier.hashCode ^
        maxBackoffDelay.hashCode;
  }
}

/// IDs de anúncios de teste do AdMob
class TestAdIds {
  // IDs para Android
  static const String androidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String androidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const String androidRewardedInterstitial = 'ca-app-pub-3940256099942544/6978759866';
  static const String androidOpenAd = 'ca-app-pub-3940256099942544/9257395921';

  // IDs para iOS
  static const String iosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String iosInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const String iosRewarded = 'ca-app-pub-3940256099942544/1712485313';
  static const String iosRewardedInterstitial = 'ca-app-pub-3940256099942544/6978759866';
  static const String iosOpenAd = 'ca-app-pub-3940256099942544/5575463023';
}
