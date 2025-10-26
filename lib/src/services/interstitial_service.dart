import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;
import '../core/ad_config.dart';
import '../core/ad_logger.dart';
import '../enums/ad_status.dart';
import '../models/ad_callback.dart';
import '../models/ad_error.dart';
import '../models/ad_response.dart';

/// Serviço para gerenciamento de anúncios interstitial
class InterstitialService {
  static InterstitialService? _instance;
  static InterstitialService get instance =>
      _instance ??= InterstitialService._internal();

  InterstitialService._internal();

  final AdLogger _logger = AdLogger.instance;

  /// Anúncio interstitial carregado
  gma.InterstitialAd? _interstitialAd;

  /// Callbacks registrados
  AdCallback? _callback;

  /// Indica se o anúncio está sendo exibido
  bool _isShowing = false;

  /// Carrega um anúncio interstitial
  Future<AdResponse<gma.InterstitialAd>> loadInterstitial({
    required String adUnitId,
    AdCallback? callback,
  }) async {
    try {
      _logger.logAdEvent('interstitial', 'load_start', {'adUnitId': adUnitId});

      // Se já existe um anúncio carregado, descarta-o
      if (_interstitialAd != null) {
        _interstitialAd?.dispose();
        _interstitialAd = null;
      }

      // Registra callback
      _callback = callback;

      // Carrega o anúncio interstitial
      final completer = Completer<AdResponse<gma.InterstitialAd>>();

      await gma.InterstitialAd.load(
        adUnitId: adUnitId,
        request: const gma.AdRequest(),
        adLoadCallback: gma.InterstitialAdLoadCallback(
          onAdLoaded: (gma.InterstitialAd ad) {
            _logger.logAdEvent('interstitial', 'loaded');
            _interstitialAd = ad;
            _callback?.callOnAdLoaded();
            completer.complete(AdResponse.success(ad));
          },
          onAdFailedToLoad: (gma.LoadAdError error) {
            _logger.logAdEvent('interstitial', 'failed_to_load', {
              'error': error.toString(),
            });

            final adError = AdError.fromLoadAdError(
              error,
              adType: AdType.interstitial,
            );
            _callback?.callOnAdFailedToLoad(adError);
            _callback = null;
            completer.complete(AdResponse.failure(adError));
          },
        ),
      );

      return await completer.future;
    } catch (e, stackTrace) {
      _logger.logException(
        'InterstitialService.loadInterstitial',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );

      final adError = AdError.fromException(
        e is Exception ? e as Exception : Exception(e.toString()),
        adType: AdType.interstitial,
        stackTrace: stackTrace,
      );

      _callback?.callOnAdFailedToLoad(adError);
      _callback = null;

      return AdResponse.failure(adError);
    }
  }

  /// Exibe o anúncio interstitial
  Future<bool> showInterstitial({AdCallback? callback}) async {
    try {
      if (_interstitialAd == null) {
        _logger.warning('No interstitial ad loaded');
        callback?.callOnFallback();
        return false;
      }

      if (_isShowing) {
        _logger.warning('Interstitial ad is already showing');
        callback?.callOnFallback();
        return false;
      }

      // Atualiza callback se fornecido
      if (callback != null) {
        _callback = callback;
      }

      _logger.logAdEvent('interstitial', 'show_start');

      await _interstitialAd!.show();

      return true;
    } catch (e, stackTrace) {
      _logger.logException(
        'InterstitialService.showInterstitial',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );

      final adError = AdError.fromException(
        e is Exception ? e as Exception : Exception(e.toString()),
        adType: AdType.interstitial,
        stackTrace: stackTrace,
      );

      _callback?.callOnAdFailedToLoad(adError);
      _callback = null;

      return false;
    }
  }

  /// Configura os callbacks de tela cheia para o anúncio
  void _setFullScreenContentCallback() {
    if (_interstitialAd == null) return;

    _interstitialAd!.fullScreenContentCallback = gma.FullScreenContentCallback(
      onAdShowedFullScreenContent: (gma.InterstitialAd ad) {
        _logger.logAdEvent('interstitial', 'opened');
        _isShowing = true;
        _callback?.callOnAdOpened();
      },
      onAdDismissedFullScreenContent: (gma.InterstitialAd ad) {
        _logger.logAdEvent('interstitial', 'closed');
        _isShowing = false;
        _callback?.callOnAdClosed();
        _callback?.callOnAdDismissed();
        _callback = null;

        // Descarta o anúncio após fechamento
        ad.dispose();
        _interstitialAd = null;
      },
      onAdImpression: (gma.InterstitialAd ad) {
        _logger.logAdEvent('interstitial', 'impression');
        _callback?.callOnAdImpression();
      },
    );
  }

  /// Verifica se há um anúncio interstitial carregado e pronto para exibição
  bool get isReady {
    if (_interstitialAd == null) return false;
    _setFullScreenContentCallback();
    return true;
  }

  /// Verifica se um anúncio está sendo exibido
  bool get isShowing => _isShowing;

  /// Descarta o anúncio interstitial
  void dispose() {
    if (_interstitialAd != null) {
      _interstitialAd!.dispose();
      _interstitialAd = null;
      _logger.logAdEvent('interstitial', 'disposed');
    }
    _callback = null;
    _isShowing = false;
    _logger.debug('InterstitialService disposed');
  }

  /// Obtém estatísticas do serviço
  Map<String, dynamic> getStats() {
    return {
      'isReady': isReady,
      'isShowing': isShowing,
      'hasAd': _interstitialAd != null,
      'hasCallback': _callback != null,
    };
  }

  /// Força o descarte do anúncio atual
  void forceDispose() {
    if (_interstitialAd != null) {
      _interstitialAd!.dispose();
      _interstitialAd = null;
      _logger.logAdEvent('interstitial', 'force_disposed');
    }
    _isShowing = false;
    _callback = null;
  }

  /// Limpa callbacks sem descartar o anúncio
  void clearCallbacks() {
    _callback = null;
    _logger.debug('Interstitial callbacks cleared');
  }

  /// Recarrega o anúncio atual (se existir)
  Future<AdResponse<gma.InterstitialAd>?> reload({
    String? adUnitId,
    AdCallback? callback,
  }) async {
    if (_interstitialAd != null && adUnitId != null) {
      final currentAdUnitId = adUnitId;
      dispose();
      return await loadInterstitial(
        adUnitId: currentAdUnitId,
        callback: callback,
      );
    }
    return null;
  }
}
