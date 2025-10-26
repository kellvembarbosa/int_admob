import 'dart:io';
import '../enums/ad_environment.dart';
import '../enums/ad_unit_type.dart';
import 'ad_unit_resolver.dart';

/// Classe de configuração para IDs de anúncios por plataforma e ambiente
class AdConfig {
  /// Mapa de IDs de anúncios para Android
  final Map<AdUnitType, String> androidIds;

  /// Mapa de IDs de anúncios para iOS
  final Map<AdUnitType, String> iosIds;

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

  late final AdUnitResolver _resolver = AdUnitResolver(
    environment: environment,
    androidUnits: androidIds,
    iosUnits: iosIds,
  );

  AdConfig({
    required Map<AdUnitType, String> androidIds,
    required Map<AdUnitType, String> iosIds,
    this.environment = AdEnvironment.production,
    this.cacheTimeout = const Duration(hours: 1),
    this.maxRetries = 3,
    this.retryDelay = const Duration(seconds: 5),
    this.frequencyControl = const FrequencyControlConfig(),
    this.enableAutoPreload = true,
    this.interstitialShowInterval = const Duration(seconds: 30),
  }) : androidIds = Map<AdUnitType, String>.unmodifiable(androidIds),
       iosIds = Map<AdUnitType, String>.unmodifiable(iosIds);

  /// Factory que aplica IDs padrão vazios e permite overrides por plataforma.
  factory AdConfig.withDefaults({
    required AdEnvironment environment,
    Map<AdUnitType, String>? androidOverrides,
    Map<AdUnitType, String>? iosOverrides,
    Duration cacheTimeout = const Duration(hours: 1),
    int maxRetries = 3,
    Duration retryDelay = const Duration(seconds: 5),
    FrequencyControlConfig frequencyControl = const FrequencyControlConfig(),
    bool enableAutoPreload = true,
    Duration interstitialShowInterval = const Duration(seconds: 30),
  }) {
    return AdConfig(
      androidIds: _buildUnitMap(
        environment,
        AdPlatform.android,
        androidOverrides,
      ),
      iosIds: _buildUnitMap(environment, AdPlatform.ios, iosOverrides),
      environment: environment,
      cacheTimeout: cacheTimeout,
      maxRetries: maxRetries,
      retryDelay: retryDelay,
      frequencyControl: frequencyControl,
      enableAutoPreload: enableAutoPreload,
      interstitialShowInterval: interstitialShowInterval,
    );
  }

  /// Obtém o ID do anúncio para a plataforma atual
  String getAdUnitIdByType(AdUnitType adType, {AdPlatform? platform}) {
    return _resolver.resolve(adType, platformOverride: platform);
  }

  /// Mantido para compatibilidade com código legado baseado em string.
  @Deprecated('Use getAdUnitIdByType com AdUnitType para maior segurança.')
  String getAdUnitId(String adType) {
    return _resolver.resolveByIdentifier(adType);
  }

  /// Verifica se a configuração é válida
  bool get isValid {
    final platformIds = Platform.isIOS ? iosIds : androidIds;
    final requiredTypes = {
      AdUnitType.banner,
      AdUnitType.interstitial,
      AdUnitType.rewarded,
      AdUnitType.appOpen,
    };

    for (final type in requiredTypes) {
      final id = platformIds[type];
      if (id == null || id.isEmpty) {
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
    Map<AdUnitType, String>? androidIds,
    Map<AdUnitType, String>? iosIds,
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

  /// Constrói um mapa com todos os tipos conhecidos preenchidos e overrides opcionais.
  static Map<AdUnitType, String> _buildUnitMap(
    AdEnvironment environment,
    AdPlatform platform,
    Map<AdUnitType, String>? overrides,
  ) {
    final units = <AdUnitType, String>{
      for (final type in AdUnitType.values)
        type: environment.isTest ? TestAdIds.forPlatform(platform, type) : '',
    };
    if (overrides != null && overrides.isNotEmpty) {
      units.addAll(overrides);
    }
    return units;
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
