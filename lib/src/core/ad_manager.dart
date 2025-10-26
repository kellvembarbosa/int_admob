import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;
import '../core/ad_config.dart';
import '../core/ad_logger.dart';
import '../enums/ad_environment.dart';
import '../enums/ad_status.dart';
import '../enums/ad_unit_type.dart';
import '../enums/log_level.dart';
import '../models/ad_callback.dart';
import '../models/ad_error.dart';
import '../models/ad_response.dart';
import '../models/reward_item.dart';
import '../services/interstitial_service.dart';
import '../services/rewarded_service.dart';
import '../utils/ad_cache.dart';
import '../utils/frequency_controller.dart';
import '../utils/interstitial_frequency_limiter.dart';

/// Gerenciador centralizado de anúncios (Singleton)
class AdManager {
  static AdManager? _instance;
  static AdManager get instance => _instance ??= AdManager._internal();

  AdManager._internal();

  final AdLogger _logger = AdLogger.instance;
  final AdCache _cache = AdCache.instance;
  final FrequencyController _frequencyController = FrequencyController.instance;
  final InterstitialFrequencyLimiter _frequencyLimiter =
      InterstitialFrequencyLimiter.instance;
  final InterstitialService _interstitialService = InterstitialService.instance;
  final RewardedService _rewardedService = RewardedService.instance;

  /// Configuração atual dos anúncios
  AdConfig? _config;

  /// Indica se o AdManager foi inicializado
  bool _isInitialized = false;

  /// Estados dos anúncios por tipo
  final Map<AdUnitType, AdStatus> _adStatus = {};

  /// Anúncios carregados por tipo
  final Map<AdUnitType, dynamic> _loadedAds = {};

  /// Controllers para streams de estado
  final Map<AdUnitType, StreamController<AdStatus>> _statusControllers = {};

  /// Inicializa o AdManager com configuração
  Future<void> initialize({
    required AdConfig config,
    bool enableLogging = true,
    LogLevel logLevel = LogLevel.info,
  }) async {
    if (_isInitialized) {
      _logger.warning('AdManager already initialized');
      return;
    }

    try {
      // Inicializa o logger
      _logger.initialize(level: logLevel, enabled: enableLogging);

      // Valida configuração
      if (!config.isValid) {
        throw Exception('Invalid AdConfig: missing required ad unit IDs');
      }

      _config = config;

      // Inicializa o Google Mobile Ads
      await gma.MobileAds.instance.initialize();

      // Configura ambiente de teste se necessário
      if (config.environment.isTest) {
        await _configureTestEnvironment();
      }

      // Inicializa estados
      _initializeAdStatus();

      // Pré-carrega anúncios se habilitado
      if (config.enableAutoPreload) {
        await preloadAllAds();
      }

      _isInitialized = true;
      _logger.logInitialization('AdManager', true);
      _logger.info('AdManager initialized successfully');
      _logger.logConfiguration('AdManager', {
        'environment': config.environment.description,
        'platform': defaultTargetPlatform.toString(),
        'autoPreload': config.enableAutoPreload,
        'cacheTimeout': '${config.cacheTimeout.inMinutes} minutes',
      });
    } catch (e, stackTrace) {
      _logger.logInitialization('AdManager', false, e.toString());
      _logger.logException(
        'AdManager.initialize',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
      rethrow;
    }
  }

  /// Atualiza a configuração
  void updateConfig(AdConfig config) {
    if (!_isInitialized) {
      _logger.warning('AdManager not initialized. Call initialize() first.');
      return;
    }

    if (!config.isValid) {
      _logger.error('Invalid AdConfig provided');
      return;
    }

    _config = config;
    _logger.info('AdConfig updated');
  }

  /// Obtém a configuração atual
  AdConfig get config {
    if (!_isInitialized) {
      throw StateError('AdManager not initialized. Call initialize() first.');
    }
    return _config!;
  }

  /// Pré-carrega todos os tipos de anúncios
  Future<void> preloadAllAds() async {
    if (!_isInitialized) {
      _logger.warning('AdManager not initialized');
      return;
    }

    await _logger.logAsyncOperation('preloadAllAds', () async {
      await Future.wait([
        preloadBanner(),
        preloadInterstitial(),
        preloadRewardedInterstitial(),
        preloadOpenAd(),
      ]);
    });
  }

  /// Pré-carrega anúncio banner
  Future<void> preloadBanner() async {
    await _preloadAd(AdUnitType.banner);
  }

  /// Pré-carrega anúncio interstitial
  Future<void> preloadInterstitial() async {
    await _preloadAd(AdUnitType.interstitial);
  }

  /// Pré-carrega anúncio interstitial premiado
  Future<void> preloadRewardedInterstitial() async {
    await _preloadAd(AdUnitType.rewardedInterstitial);
  }

  /// Pré-carrega app open ad
  Future<void> preloadOpenAd() async {
    await _preloadAd(AdUnitType.appOpen);
  }

  /// Exibe anúncio interstitial
  Future<bool> showInterstitial({
    void Function()? onDismissed,
    void Function(AdError error)? onFailed,
    bool forceShow = false,
  }) async {
    if (!_isInitialized) {
      _logger.warning('AdManager not initialized');
      return false;
    }

    // Verifica limite de frequência
    if (!_frequencyLimiter.canShowInterstitial(forceShow: forceShow)) {
      _logger.info('Interstitial display blocked by frequency limit');
      onFailed?.call(
        AdError(
          code: 'FREQUENCY_LIMIT',
          message: 'Interstitial display blocked by frequency limit',
          domain: 'int_admob',
        ),
      );
      return false;
    }

    try {
      final callback = AdCallback(
        onAdDismissed: () {
          _frequencyLimiter.registerInterstitialShow();
          onDismissed?.call();
        },
        onAdFailedToLoad: onFailed,
      );

      final success = await _interstitialService.showInterstitial(
        callback: callback,
      );

      if (success) {
        _frequencyLimiter.registerInterstitialShow();
      }

      return success;
    } catch (e, stackTrace) {
      _logger.logException(
        'showInterstitial',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
      onFailed?.call(
        AdError.fromException(
          e is Exception ? e as Exception : Exception(e.toString()),
        ),
      );
      return false;
    }
  }

  /// Exibe anúncio interstitial premiado
  Future<bool> showRewardedInterstitial({
    void Function(RewardItem reward)? onRewarded,
    void Function()? onDismissed,
    void Function(AdError error)? onFailed,
    bool forceShow = false,
  }) async {
    if (!_isInitialized) {
      _logger.warning('AdManager not initialized');
      return false;
    }

    // Verifica limite de frequência
    if (!_frequencyLimiter.canShowRewarded(forceShow: forceShow)) {
      _logger.info('Rewarded interstitial display blocked by frequency limit');
      onFailed?.call(
        AdError(
          code: 'FREQUENCY_LIMIT',
          message: 'Rewarded interstitial display blocked by frequency limit',
          domain: 'int_admob',
        ),
      );
      return false;
    }

    try {
      final callback = AdCallback(
        onRewarded: (reward) {
          _frequencyLimiter.registerRewardedShow();
          onRewarded?.call(reward);
        },
        onAdDismissed: () {
          _frequencyLimiter.registerRewardedShow();
          onDismissed?.call();
        },
        onAdFailedToLoad: onFailed,
      );

      final success = await _rewardedService.showRewardedAd(callback: callback);

      if (success) {
        _frequencyLimiter.registerRewardedShow();
      }

      return success;
    } catch (e, stackTrace) {
      _logger.logException(
        'showRewardedInterstitial',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
      onFailed?.call(
        AdError.fromException(
          e is Exception ? e as Exception : Exception(e.toString()),
        ),
      );
      return false;
    }
  }

  /// Exibe app open ad
  Future<bool> showOpenAd({
    void Function()? onDismissed,
    void Function(AdError error)? onFailed,
  }) async {
    return await _showAd(
      AdUnitType.appOpen,
      AdCallback(onAdDismissed: onDismissed, onAdFailedToLoad: onFailed),
    );
  }

  /// Obtém o status de um tipo de anúncio
  AdStatus getBannerStatus() => _getAdStatus(AdUnitType.banner);
  AdStatus getInterstitialStatus() => _getAdStatus(AdUnitType.interstitial);
  AdStatus getRewardedInterstitialStatus() =>
      _getAdStatus(AdUnitType.rewardedInterstitial);
  AdStatus getOpenAdStatus() => _getAdStatus(AdUnitType.appOpen);

  /// Obtém stream de status para um tipo de anúncio
  Stream<AdStatus> getStatusStream(AdUnitType adType) {
    final controller = _statusControllers.putIfAbsent(
      adType,
      () => StreamController<AdStatus>.broadcast(),
    );
    return controller.stream;
  }

  /// Limpa o cache
  Future<void> clearCache() async {
    await _cache.clearCache();
    _loadedAds.clear();
    _resetAllAdStatus();
    _logger.info('Cache cleared');
  }

  /// Libera recursos
  Future<void> dispose() async {
    if (!_isInitialized) return;

    // Descarta anúncios carregados
    for (final ad in _loadedAds.values) {
      // Verifica se o anúncio tem método dispose
      if (ad.runtimeType.toString().contains('Ad')) {
        try {
          (ad as dynamic).dispose();
        } catch (e) {
          _logger.debug('Failed to dispose ad: $e');
        }
      }
    }
    _loadedAds.clear();

    // Descarta controllers de stream
    for (final controller in _statusControllers.values) {
      controller.close();
    }
    _statusControllers.clear();

    // Libera recursos dos serviços e utilitários
    _cache.dispose();
    _frequencyController.dispose();
    _frequencyLimiter.dispose();
    _interstitialService.dispose();
    _rewardedService.dispose();

    _isInitialized = false;
    _logger.info('AdManager disposed');
  }

  /// Métodos privados

  /// Configura ambiente de teste
  Future<void> _configureTestEnvironment() async {
    // Configura dispositivos de teste
    final requestConfiguration = gma.RequestConfiguration(
      testDeviceIds: <String>[], // Adicionar IDs de dispositivos de teste aqui
    );
    await gma.MobileAds.instance.updateRequestConfiguration(
      requestConfiguration,
    );

    _logger.info('Test environment configured');
  }

  /// Inicializa estados dos anúncios
  void _initializeAdStatus() {
    for (final adType in AdUnitType.values) {
      _adStatus[adType] = AdStatus.uninitialized;
    }
  }

  /// Pré-carrega um tipo específico de anúncio
  Future<void> _preloadAd(AdUnitType adType) async {
    if (!_isInitialized || _config == null) return;

    final typeKey = adType.identifier;

    try {
      _setAdStatus(adType, AdStatus.loading);

      // Verifica controle de frequência
      final canRequest = await _frequencyController.canMakeRequest(
        adType,
        config: _config!.frequencyControl,
      );

      if (!canRequest) {
        _setAdStatus(adType, AdStatus.failed);
        _logger.debug('Request blocked by frequency control: $typeKey');
        return;
      }

      // Para interstitial e premiado, usa os serviços diretamente
      if (adType == AdUnitType.interstitial) {
        final adUnitId = _config!.getAdUnitIdByType(adType);
        if (adUnitId.isEmpty) {
          _setAdStatus(adType, AdStatus.failed);
          _logger.error('No ad unit ID for interstitial');
          return;
        }

        final response = await _interstitialService.loadInterstitial(
          adUnitId: adUnitId,
        );
        if (response.isSuccess) {
          _setAdStatus(adType, AdStatus.ready);
          await _frequencyController.recordRequest(adType, true);
          _logger.logAdEvent(typeKey, 'loaded');
        } else {
          _setAdStatus(adType, AdStatus.failed);
          await _frequencyController.recordRequest(adType, false);
          if (response.error != null) {
            _logger.logAdError(response.error!);
          }
        }
        return;
      }

      if (adType == AdUnitType.rewardedInterstitial) {
        final adUnitId = _config!.getAdUnitIdByType(adType);
        if (adUnitId.isEmpty) {
          _setAdStatus(adType, AdStatus.failed);
          _logger.error('No ad unit ID for rewarded_interstitial');
          return;
        }

        final response = await _rewardedService.loadRewardedAd(
          adUnitId: adUnitId,
        );
        if (response.isSuccess) {
          _setAdStatus(adType, AdStatus.ready);
          await _frequencyController.recordRequest(adType, true);
          _logger.logAdEvent(typeKey, 'loaded');
        } else {
          _setAdStatus(adType, AdStatus.failed);
          await _frequencyController.recordRequest(adType, false);
          if (response.error != null) {
            _logger.logAdError(response.error!);
          }
        }
        return;
      }

      // Para outros tipos de anúncio, usa o cache e a rede
      // Tenta obter do cache primeiro
      final cachedAd = await _cache.getAd(typeKey);
      if (cachedAd != null) {
        _loadedAds[adType] = cachedAd;
        _setAdStatus(adType, AdStatus.ready);
        _logger.debug('Ad loaded from cache: $typeKey');
        return;
      }

      // Carrega novo anúncio
      final adResponse = await _loadAdFromNetwork(adType);

      if (adResponse.isSuccess && adResponse.ad != null) {
        _loadedAds[adType] = adResponse.ad;
        await _cache.storeAd(
          typeKey,
          adResponse.ad,
          _config!.cacheTimeout,
          adType: typeKey,
        );
        _setAdStatus(adType, AdStatus.ready);

        await _frequencyController.recordRequest(adType, true);
        _logger.logAdEvent(typeKey, 'loaded');
      } else {
        _setAdStatus(adType, AdStatus.failed);

        if (adResponse.error != null) {
          await _frequencyController.recordRequest(adType, false);
          _logger.logAdError(adResponse.error!);
        }
      }
    } catch (e, stackTrace) {
      _setAdStatus(adType, AdStatus.failed);
      await _frequencyController.recordRequest(adType, false);
      _logger.logException(
        '_preloadAd($typeKey)',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
    }
  }

  /// Carrega anúncio da rede
  Future<AdResponse> _loadAdFromNetwork(AdUnitType adType) async {
    if (_config == null) {
      return AdResponse.failure(
        AdError(
          code: 'NO_CONFIG',
          message: 'No configuration available',
          domain: 'int_admob',
        ),
      );
    }

    try {
      final adUnitId = _config!.getAdUnitIdByType(adType);
      if (adUnitId.isEmpty) {
        return AdResponse.failure(
          AdError(
            code: 'NO_AD_UNIT_ID',
            message: 'No ad unit ID for ${adType.identifier}',
            domain: 'int_admob',
          ),
        );
      }

      switch (adType) {
        case AdUnitType.interstitial:
          return await _interstitialService.loadInterstitial(
            adUnitId: adUnitId,
          );
        case AdUnitType.rewardedInterstitial:
          return await _rewardedService.loadRewardedAd(adUnitId: adUnitId);
        default:
          return AdResponse.failure(
            AdError(
              code: 'UNSUPPORTED_TYPE',
              message: 'Ad type ${adType.identifier} not supported',
              domain: 'int_admob',
            ),
          );
      }
    } catch (e, stackTrace) {
      _logger.logException(
        '_loadAdFromNetwork(${adType.identifier})',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
      return AdResponse.failure(
        AdError.fromException(
          e is Exception ? e as Exception : Exception(e.toString()),
        ),
      );
    }
  }

  /// Exibe um anúncio
  Future<bool> _showAd(AdUnitType adType, AdCallback callbacks) async {
    if (!_isInitialized) {
      _logger.warning('AdManager not initialized');
      callbacks.callOnFallback();
      return false;
    }

    try {
      // Para banners, usa a implementação existente
      if (adType == AdUnitType.banner) {
        final ad = _loadedAds[adType];
        if (ad == null) {
          // Tenta pré-carregar e exibir
          await _preloadAd(adType);

          // Verifica novamente após pré-carregamento
          final newAd = _loadedAds[adType];
          if (newAd == null) {
            callbacks.callOnFallback();
            return false;
          }
        }

        _setAdStatus(adType, AdStatus.showing);
        return true;
      }

      // Para outros tipos de anúncio, o método não é usado
      // Em vez disso, os métodos específicos (showInterstitial, showRewardedInterstitial) são chamados diretamente
      _logger.warning(
        '_showAd called with unsupported ad type: ${adType.identifier}',
      );
      callbacks.callOnFallback();
      return false;
    } catch (e, stackTrace) {
      _logger.logException(
        '_showAd(${adType.identifier})',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
      callbacks.callOnAdFailedToLoad(
        AdError.fromException(
          e is Exception ? e as Exception : Exception(e.toString()),
        ),
      );
      return false;
    }
  }

  /// Define o status de um anúncio
  void _setAdStatus(AdUnitType adType, AdStatus status) {
    final oldStatus = _adStatus[adType];
    _adStatus[adType] = status;

    // Notifica mudança via stream
    final controller = _statusControllers[adType];
    if (controller != null && !controller.isClosed) {
      controller.add(status);
    }

    if (oldStatus != status) {
      _logger.debug(
        'Ad status changed: ${adType.identifier} ${oldStatus?.description} -> ${status.description}',
      );
    }
  }

  /// Obtém o status de um anúncio
  AdStatus _getAdStatus(AdUnitType adType) {
    return _adStatus[adType] ?? AdStatus.uninitialized;
  }

  /// Reseta todos os status de anúncios
  void _resetAllAdStatus() {
    for (final adType in _adStatus.keys) {
      _setAdStatus(adType, AdStatus.uninitialized);
    }
  }

  /// Obtém estatísticas do AdManager
  Map<String, dynamic> getStats() {
    return {
      'initialized': _isInitialized,
      'config': _config?.description,
      'adStatus': _adStatus.map(
        (k, v) => MapEntry(k.identifier, v.description),
      ),
      'loadedAds': _loadedAds.keys.map((type) => type.identifier).toList(),
      'cacheStats': _cache.getCacheStats(),
      'frequencyStats': _frequencyController.getStats(),
      'frequencyLimiterStats': _frequencyLimiter.getStats(),
      'interstitialServiceStats': _interstitialService.getStats(),
      'rewardedServiceStats': _rewardedService.getStats(),
      'loggerStats': _logger.getStats(),
    };
  }
}
