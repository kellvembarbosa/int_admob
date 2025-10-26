import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;
import '../core/ad_config.dart';
import '../core/ad_logger.dart';
import '../enums/ad_status.dart';
import '../models/ad_callback.dart';
import '../models/ad_error.dart';
import '../models/ad_response.dart';

/// Serviço para gerenciamento de App Open Ads
class OpenAdService {
  static OpenAdService? _instance;
  static OpenAdService get instance => _instance ??= OpenAdService._internal();

  OpenAdService._internal();

  final AdLogger _logger = AdLogger.instance;

  /// Anúncio App Open carregado
  gma.AppOpenAd? _appOpenAd;

  /// Callbacks registrados
  AdCallback? _callback;

  /// Indica se o anúncio está sendo exibido
  bool _isShowing = false;

  /// Indica se o anúncio está disponível para uso
  bool _isAvailable = false;

  /// Timestamp da última exibição
  DateTime? _lastShowTime;

  /// Tempo mínimo entre exibições
  final Duration _minIntervalBetweenShows = const Duration(hours: 4);

  /// Carrega um App Open Ad
  Future<AdResponse<gma.AppOpenAd>> loadOpenAd({
    required String adUnitId,
    AdCallback? callback,
  }) async {
    try {
      _logger.logAdEvent('open_ad', 'load_start', {'adUnitId': adUnitId});

      // Se já existe um anúncio carregado e disponível, retorna-o
      if (_appOpenAd != null && _isAvailable) {
        _logger.logAdEvent('open_ad', 'loaded_from_cache');
        callback?.callOnAdLoaded();
        return AdResponse.success(_appOpenAd!);
      }

      // Se existe um anúncio mas não está disponível, descarta-o
      if (_appOpenAd != null) {
        _appOpenAd?.dispose();
        _appOpenAd = null;
        _isAvailable = false;
      }

      // Registra callback
      _callback = callback;

      // Carrega o App Open Ad
      final completer = Completer<AdResponse<gma.AppOpenAd>>();

      await gma.AppOpenAd.load(
        adUnitId: adUnitId,
        request: const gma.AdRequest(),
        adLoadCallback: gma.AppOpenAdLoadCallback(
          onAdLoaded: (gma.AppOpenAd ad) {
            _logger.logAdEvent('open_ad', 'loaded');
            _appOpenAd = ad;
            _isAvailable = true;
            _callback?.callOnAdLoaded();
            completer.complete(AdResponse.success(ad));
          },
          onAdFailedToLoad: (gma.LoadAdError error) {
            _logger.logAdEvent('open_ad', 'failed_to_load', {
              'error': error.toString(),
            });

            final adError = AdError.fromLoadAdError(
              error,
              adType: AdType.openAd,
            );
            _callback?.callOnAdFailedToLoad(adError);
            _callback = null;
            _isAvailable = false;
            completer.complete(AdResponse.failure(adError));
          },
        ),
      );

      return await completer.future;
    } catch (e, stackTrace) {
      _logger.logException(
        'OpenAdService.loadOpenAd',
        e as Exception,
        stackTrace,
      );

      final adError = AdError.fromException(
        e as Exception,
        adType: AdType.openAd,
        stackTrace: stackTrace,
      );

      _callback?.callOnAdFailedToLoad(adError);
      _callback = null;
      _isAvailable = false;

      return AdResponse.failure(adError);
    }
  }

  /// Exibe o App Open Ad
  Future<bool> showOpenAd({
    AdCallback? callback,
    bool forceShow = false,
  }) async {
    try {
      if (_appOpenAd == null || !_isAvailable) {
        _logger.warning('No open ad available');
        callback?.callOnFallback();
        return false;
      }

      if (_isShowing) {
        _logger.warning('Open ad is already showing');
        callback?.callOnFallback();
        return false;
      }

      // Verifica intervalo mínimo entre exibições
      if (!forceShow && _lastShowTime != null) {
        final timeSinceLastShow = DateTime.now().difference(_lastShowTime!);
        if (timeSinceLastShow < _minIntervalBetweenShows) {
          _logger.warning('Open ad shown too recently');
          callback?.callOnFallback();
          return false;
        }
      }

      // Atualiza callback se fornecido
      if (callback != null) {
        _callback = callback;
      }

      _logger.logAdEvent('open_ad', 'show_start');

      await _appOpenAd!.show();
      _lastShowTime = DateTime.now();

      return true;
    } catch (e, stackTrace) {
      _logger.logException(
        'OpenAdService.showOpenAd',
        e as Exception,
        stackTrace,
      );

      final adError = AdError.fromException(
        e as Exception,
        adType: AdType.openAd,
        stackTrace: stackTrace,
      );

      _callback?.callOnAdFailedToLoad(adError);
      _callback = null;

      return false;
    }
  }

  /// Configura os callbacks de tela cheia para o anúncio
  void _setFullScreenContentCallback() {
    if (_appOpenAd == null) return;

    _appOpenAd!.fullScreenContentCallback = gma.FullScreenContentCallback(
      onAdShowedFullScreenContent: (gma.AppOpenAd ad) {
        _logger.logAdEvent('open_ad', 'opened');
        _isShowing = true;
        _callback?.callOnAdOpened();
      },
      onAdDismissedFullScreenContent: (gma.AppOpenAd ad) {
        _logger.logAdEvent('open_ad', 'closed');
        _isShowing = false;
        _isAvailable = false;
        _callback?.callOnAdClosed();
        _callback?.callOnAdDismissed();
        _callback = null;

        // Descarta o anúncio após fechamento
        ad.dispose();
        _appOpenAd = null;

        // Pré-carrega próximo anúncio
        _preloadNextAd();
      },
      onAdImpression: (gma.AppOpenAd ad) {
        _logger.logAdEvent('open_ad', 'impression');
        _callback?.callOnAdImpression();
      },
    );
  }

  /// Pré-carrega o próximo anúncio automaticamente
  void _preloadNextAd() {
    // Implementação para pré-carregar próximo anúncio
    // Isso será integrado com o AdManager principal
    _logger.debug('Preloading next open ad');
  }

  /// Verifica se há um App Open Ad carregado e pronto para exibição
  bool get isReady {
    if (_appOpenAd == null || !_isAvailable) return false;
    _setFullScreenContentCallback();
    return true;
  }

  /// Verifica se um anúncio está sendo exibido
  bool get isShowing => _isShowing;

  /// Verifica se o anúncio está disponível
  bool get isAvailable => _isAvailable;

  /// Verifica se pode exibir o anúncio (baseado no intervalo mínimo)
  bool get canShow {
    if (_lastShowTime == null) return true;

    final timeSinceLastShow = DateTime.now().difference(_lastShowTime!);
    return timeSinceLastShow >= _minIntervalBetweenShows;
  }

  /// Obtém o tempo restante até poder exibir novamente
  Duration get timeUntilNextShow {
    if (_lastShowTime == null) return Duration.zero;

    final timeSinceLastShow = DateTime.now().difference(_lastShowTime!);
    final remainingTime = _minIntervalBetweenShows - timeSinceLastShow;

    return remainingTime.isNegative ? Duration.zero : remainingTime;
  }

  /// Define o intervalo mínimo entre exibições
  void setMinIntervalBetweenShows(Duration duration) {
    _logger.info('Open ad min interval set to ${duration.inHours} hours');
  }

  /// Descarta o App Open Ad
  void dispose() {
    if (_appOpenAd != null) {
      _appOpenAd!.dispose();
      _appOpenAd = null;
      _logger.logAdEvent('open_ad', 'disposed');
    }
    _callback = null;
    _isShowing = false;
    _isAvailable = false;
    _lastShowTime = null;
    _logger.debug('OpenAdService disposed');
  }

  /// Obtém estatísticas do serviço
  Map<String, dynamic> getStats() {
    return {
      'isReady': isReady,
      'isShowing': isShowing,
      'isAvailable': _isAvailable,
      'canShow': canShow,
      'hasAd': _appOpenAd != null,
      'hasCallback': _callback != null,
      'lastShowTime': _lastShowTime?.toIso8601String(),
      'timeUntilNextShow': timeUntilNextShow.inMinutes,
      'minIntervalHours': _minIntervalBetweenShows.inHours,
    };
  }

  /// Força o descarte do anúncio atual
  void forceDispose() {
    if (_appOpenAd != null) {
      _appOpenAd!.dispose();
      _appOpenAd = null;
      _logger.logAdEvent('open_ad', 'force_disposed');
    }
    _isShowing = false;
    _isAvailable = false;
    _callback = null;
  }

  /// Limpa callbacks sem descartar o anúncio
  void clearCallbacks() {
    _callback = null;
    _logger.debug('Open ad callbacks cleared');
  }

  /// Reseta o estado de disponibilidade do anúncio
  void resetAvailability() {
    _isAvailable = false;
    _logger.debug('Open ad availability reset');
  }

  /// Marca o anúncio como indisponível (usado após exibição)
  void markAsUnavailable() {
    _isAvailable = false;
    _logger.debug('Open ad marked as unavailable');
  }
}
